import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/clock.dart';
import '../../../domain/calculations.dart';
import '../../../domain/models.dart';
import '../../../domain/repository.dart';
import 'dashboard_trend.dart';

/// A follow-up with its contact, for "Today's focus".
class FocusItem {
  const FocusItem({required this.followUp, required this.contact});

  final FollowUp followUp;
  final Contact contact;
}

enum ActivityKind { payment, newLead }

/// One line of "Recent activity".
class ActivityItem {
  const ActivityItem({
    required this.kind,
    required this.date,
    required this.name,
    required this.subtitle,
    this.amountCents,
  });

  final ActivityKind kind;
  final DateTime date;

  /// Who paid or the new lead; null for a payment whose client is gone.
  /// The screen builds the translated title from it.
  final String? name;
  final String subtitle;
  final int? amountCents;
}

/// Every figure the dashboard shows, derived from the repositories.
class DashboardData {
  const DashboardData({
    this.collectedCents = 0,
    this.outstandingCents = 0,
    this.trend = 0,
    this.hotLeads = const [],
    this.activeLeads = 0,
    this.newLeadsThisWeek = 0,
    this.openQuotes = 0,
    this.openQuotesCents = 0,
    this.openFollowUps = 0,
    this.overdueFollowUps = 0,
    this.paidInvoices = 0,
    this.focus = const [],
    this.activity = const [],
  });

  factory DashboardData.from({
    required List<Contact> contacts,
    required List<FollowUp> followUps,
    required List<Project> projects,
    required List<Quote> quotes,
    required List<Payment> payments,
    required DateTime now,
  }) {
    final today = DateTime(now.year, now.month, now.day);
    final byId = {for (final c in contacts) c.id: c};
    final leads = contacts.where((c) => c.type == ContactType.lead).toList();
    final newestLeads = [...leads]
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

    final invoices = buildInvoices(projects, contacts, payments);
    final lastPayment = <String, DateTime>{};
    for (final p in payments) {
      final d = lastPayment[p.projectId];
      if (d == null || p.date.isAfter(d)) lastPayment[p.projectId] = p.date;
    }
    bool inThisMonth(DateTime? d) =>
        d != null && d.year == today.year && d.month == today.month;

    final sent = quotes.where((q) => q.status == QuoteStatus.sent);
    final open = followUps.where((f) => !f.isDone).toList();
    final focus = [
      for (final f in open)
        if ((f.isOverdue(today) || f.isDueToday(today)) &&
            byId[f.contactId] != null)
          FocusItem(followUp: f, contact: byId[f.contactId]!),
    ]..sort((a, b) => a.followUp.dueDate.compareTo(b.followUp.dueDate));

    final projectsById = {for (final p in projects) p.id: p};
    final activity = <ActivityItem>[
      for (final p in payments)
        if (projectsById[p.projectId] case final project?)
          ActivityItem(
            kind: ActivityKind.payment,
            date: p.date,
            name: byId[project.contactId]?.displayCompany,
            subtitle: project.title,
            amountCents: p.amountCents,
          ),
      for (final l in leads)
        ActivityItem(
          kind: ActivityKind.newLead,
          date: l.createdAt,
          name: l.name,
          subtitle: [l.company, l.service].whereType<String>().join(' · '),
        ),
    ]..sort((a, b) => b.date.compareTo(a.date));

    return DashboardData(
      collectedCents: collectedInMonth(payments, today),
      outstandingCents: invoices.fold(0, (sum, i) => sum + i.remainingCents),
      trend: collectedTrend(payments, today),
      hotLeads: newestLeads.take(2).toList(),
      activeLeads: leads.length,
      newLeadsThisWeek: leads
          .where((l) => now.difference(l.createdAt) < const Duration(days: 7))
          .length,
      openQuotes: sent.length,
      openQuotesCents: sent.fold(0, (sum, q) => sum + q.totalCents),
      openFollowUps: open.length,
      overdueFollowUps: open.where((f) => f.isOverdue(today)).length,
      paidInvoices: invoices
          .where(
            (i) =>
                i.remainingCents == 0 && inThisMonth(lastPayment[i.project.id]),
          )
          .length,
      focus: focus,
      activity: activity.take(5).toList(),
    );
  }

  final int collectedCents, outstandingCents;
  int get expectedCents => collectedCents + outstandingCents;

  /// See [collectedTrend].
  final int? trend;

  /// The two newest leads.
  final List<Contact> hotLeads;
  final int activeLeads, newLeadsThisWeek;
  final int openQuotes, openQuotesCents;
  final int openFollowUps, overdueFollowUps;

  /// Fully paid projects whose last payment is this month.
  final int paidInvoices;

  /// Open follow-ups that are overdue or due today, oldest first.
  final List<FocusItem> focus;

  /// The five latest payments and new leads.
  final List<ActivityItem> activity;
}

/// Keeps [DashboardData] in sync with every repository.
class DashboardCubit extends Cubit<DashboardData> {
  DashboardCubit({
    required this.contacts,
    required this.followUps,
    required this.projects,
    required this.quotes,
    required this.payments,
  }) : super(const DashboardData()) {
    _subs = [
      for (final s in [
        contacts.changes,
        followUps.changes,
        projects.changes,
        quotes.changes,
        payments.changes,
      ])
        s.listen((_) => load()),
    ];
    load();
  }

  final Repository<Contact> contacts;
  final Repository<FollowUp> followUps;
  final Repository<Project> projects;
  final Repository<Quote> quotes;
  final Repository<Payment> payments;
  late final List<StreamSubscription<void>> _subs;

  Future<void> load() async {
    final data = DashboardData.from(
      contacts: await contacts.getAll(),
      followUps: await followUps.getAll(),
      projects: await projects.getAll(),
      quotes: await quotes.getAll(),
      payments: await payments.getAll(),
      now: AppClock.now(),
    );
    if (isClosed) return;
    emit(data);
  }

  @override
  Future<void> close() async {
    for (final sub in _subs) {
      await sub.cancel();
    }
    return super.close();
  }
}
