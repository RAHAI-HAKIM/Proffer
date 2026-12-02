import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/clock.dart';
import '../../../domain/calculations.dart';
import '../../../domain/models.dart';
import '../../../domain/repository.dart';

/// How the customers list is ordered.
enum CustomerSort {
  /// Last updated first (default).
  recent,

  /// Last created first.
  newest,

  /// Alphabetical by name.
  name,
}

/// What the third line of a lead card says, by priority.
enum LeadHighlight { dueToday, overdue, budget, added }

/// A lead as the list shows it.
class LeadRow {
  const LeadRow({required this.contact, this.followUp});

  final Contact contact;

  /// The earliest open follow-up of this lead, if any.
  final FollowUp? followUp;

  LeadHighlight highlight(DateTime today) {
    final f = followUp;
    if (f != null && f.isDueToday(today)) return LeadHighlight.dueToday;
    if (f != null && f.isOverdue(today)) return LeadHighlight.overdue;
    if (contact.budgetCents != null) return LeadHighlight.budget;
    return LeadHighlight.added;
  }
}

/// A client as the list shows it.
class ClientRow {
  const ClientRow({
    required this.contact,
    required this.outstandingCents,
    this.latestProject,
  });

  final Contact contact;
  final Project? latestProject;

  /// What the client still owes over all their projects.
  final int outstandingCents;
}

class CustomersState {
  const CustomersState({
    this.loaded = false,
    this.segment = ContactType.lead,
    this.query = '',
    this.sort = CustomerSort.recent,
    this.leads = const [],
    this.clients = const [],
  });

  final bool loaded;
  final ContactType segment;
  final String query;
  final CustomerSort sort;

  /// Every lead and client, unfiltered and unsorted.
  final List<LeadRow> leads;
  final List<ClientRow> clients;

  int get leadCount => leads.length;
  int get clientCount => clients.length;

  /// Number of leads in each stage, for the pipeline card.
  Map<LeadStage, int> get stageCounts => {
    for (final stage in LeadStage.values)
      stage: leads.where((l) => l.contact.stage == stage).length,
  };

  List<LeadRow> get visibleLeads =>
      _sorted(leads.where((l) => _matches(l.contact)), (l) => l.contact);

  List<ClientRow> get visibleClients =>
      _sorted(clients.where((c) => _matches(c.contact)), (c) => c.contact);

  bool _matches(Contact c) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return true;
    return [
      c.name,
      c.company,
      c.service,
    ].any((field) => field != null && field.toLowerCase().contains(q));
  }

  List<T> _sorted<T>(Iterable<T> rows, Contact Function(T) contactOf) {
    final list = rows.toList();
    int compare(T a, T b) {
      final ca = contactOf(a), cb = contactOf(b);
      return switch (sort) {
        CustomerSort.recent => cb.updatedAt.compareTo(ca.updatedAt),
        CustomerSort.newest => cb.createdAt.compareTo(ca.createdAt),
        CustomerSort.name => ca.name.toLowerCase().compareTo(
          cb.name.toLowerCase(),
        ),
      };
    }

    // Stable: equal rows keep their repository order.
    final indexed = list.asMap().entries.toList()
      ..sort((a, b) {
        final c = compare(a.value, b.value);
        return c != 0 ? c : a.key.compareTo(b.key);
      });
    return [for (final e in indexed) e.value];
  }

  CustomersState copyWith({
    bool? loaded,
    ContactType? segment,
    String? query,
    CustomerSort? sort,
    List<LeadRow>? leads,
    List<ClientRow>? clients,
  }) => CustomersState(
    loaded: loaded ?? this.loaded,
    segment: segment ?? this.segment,
    query: query ?? this.query,
    sort: sort ?? this.sort,
    leads: leads ?? this.leads,
    clients: clients ?? this.clients,
  );
}

/// Leads and clients with their segment, search and sort.
class CustomersCubit extends Cubit<CustomersState> {
  CustomersCubit({
    required this.contacts,
    required this.followUps,
    required this.projects,
    required this.payments,
  }) : super(const CustomersState()) {
    _subs = [
      for (final s in [
        contacts.changes,
        followUps.changes,
        projects.changes,
        payments.changes,
      ])
        s.listen((_) => load()),
    ];
    load();
  }

  final Repository<Contact> contacts;
  final Repository<FollowUp> followUps;
  final Repository<Project> projects;
  final Repository<Payment> payments;
  late final List<StreamSubscription<void>> _subs;

  Future<void> load() async {
    final contacts = await this.contacts.getAll();
    final followUps = await this.followUps.getAll();
    final projects = await this.projects.getAll();
    final payments = await this.payments.getAll();
    if (isClosed) return;

    final nextFollowUp = <String, FollowUp>{};
    for (final f in followUps.where((f) => !f.isDone)) {
      final current = nextFollowUp[f.contactId];
      if (current == null || f.dueDate.isBefore(current.dueDate)) {
        nextFollowUp[f.contactId] = f;
      }
    }

    final invoices = buildInvoices(projects, contacts, payments);
    final latestProject = <String, Project>{};
    for (final p in projects) {
      final current = latestProject[p.contactId];
      // Later in the repository wins a tie, so the newest saved one shows.
      if (current == null || !p.createdAt.isBefore(current.createdAt)) {
        latestProject[p.contactId] = p;
      }
    }

    emit(
      state.copyWith(
        loaded: true,
        leads: [
          for (final c in contacts)
            if (c.type == ContactType.lead)
              LeadRow(contact: c, followUp: nextFollowUp[c.id]),
        ],
        clients: [
          for (final c in contacts)
            if (c.type == ContactType.client)
              ClientRow(
                contact: c,
                latestProject: latestProject[c.id],
                outstandingCents: invoices
                    .where((i) => i.contact.id == c.id)
                    .fold(0, (sum, i) => sum + i.remainingCents),
              ),
        ],
      ),
    );
  }

  void setSegment(ContactType segment) =>
      emit(state.copyWith(segment: segment));

  void search(String query) => emit(state.copyWith(query: query));

  void setSort(CustomerSort sort) => emit(state.copyWith(sort: sort));

  @override
  Future<void> close() async {
    for (final sub in _subs) {
      await sub.cancel();
    }
    return super.close();
  }
}

/// "Added 2h ago", "Added 3d ago" or "Added just now".
String addedAgo(DateTime createdAt, [DateTime? now]) {
  final diff = (now ?? AppClock.now()).difference(createdAt);
  if (diff.inDays >= 1) return 'Added ${diff.inDays}d ago';
  if (diff.inHours >= 1) return 'Added ${diff.inHours}h ago';
  if (diff.inMinutes >= 1) return 'Added ${diff.inMinutes}m ago';
  return 'Added just now';
}
