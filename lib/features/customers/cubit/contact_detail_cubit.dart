import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/clock.dart';
import '../../../core/dates.dart';
import '../../../data/app_repositories.dart';
import '../../../data/contact_rules.dart';
import '../../../core/ids.dart';
import '../../../domain/client_records.dart';
import '../../../domain/models.dart';
import '../../follow_ups/cubit/follow_ups_cubit.dart';

class ContactDetailState {
  const ContactDetailState({
    this.loaded = false,
    this.contact,
    this.followUps = const [],
    this.quotes = const [],
    this.projects = const [],
  });

  final bool loaded;

  /// Null once loaded means the contact does not exist (any more).
  final Contact? contact;

  /// All of the contact's follow-ups: open ones by due date, then done ones,
  /// most recently completed first.
  final List<FollowUp> followUps;
  final List<Quote> quotes;
  final List<Project> projects;

  int get openFollowUps => followUps.where((f) => !f.isDone).length;
}

enum DeleteResult { deleted, inUse }

/// The first project typed in the "Convert to client" sheet.
typedef FirstProject = ({
  String? title,
  int? priceCents,
  ProjectStatus status,
  DateTime? deadline,
});

/// One contact with everything attached to it. Edit, delete and convert go
/// through here.
class ContactDetailCubit extends Cubit<ContactDetailState> {
  ContactDetailCubit({required this.contactId, required this.repositories})
    : super(const ContactDetailState()) {
    _subs = [
      for (final s in [
        repositories.contacts.changes,
        repositories.followUps.changes,
        repositories.quotes.changes,
        repositories.projects.changes,
      ])
        s.listen((_) => load()),
    ];
    load();
  }

  final String contactId;
  final AppRepositories repositories;
  late final List<StreamSubscription<void>> _subs;

  Future<void> load() async {
    final contact = await repositories.contacts.getById(contactId);
    final followUps = (await repositories.followUps.getAll())
        .where((f) => f.contactId == contactId)
        .toList();
    final quotes = (await repositories.quotes.getAll())
        .where((q) => q.contactId == contactId)
        .toList();
    final projects = (await repositories.projects.getAll())
        .where((p) => p.contactId == contactId)
        .toList();
    if (isClosed) return;
    emit(
      ContactDetailState(
        loaded: true,
        contact: contact,
        followUps: sortFollowUps(followUps),
        quotes: quotes,
        projects: projects,
      ),
    );
  }

  /// Refused while quotes or projects point to the contact. Removes the
  /// contact's follow-ups first (SQLite would cascade; memory does not).
  Future<DeleteResult> delete() async {
    final quotes = await repositories.quotes.getAll();
    final projects = await repositories.projects.getAll();
    if (quotes.any((q) => q.contactId == contactId) ||
        projects.any((p) => p.contactId == contactId)) {
      return DeleteResult.inUse;
    }
    try {
      for (final f in await repositories.followUps.getAll()) {
        if (f.contactId == contactId) await repositories.followUps.delete(f.id);
      }
      await repositories.deleteContact(contactId);
    } on ContactInUseException {
      return DeleteResult.inUse;
    }
    return DeleteResult.deleted;
  }

  /// Adds an open follow-up for this contact.
  Future<FollowUp> addFollowUp(DateTime dueDate, String? note) async {
    final followUp = newFollowUp(contactId, dueDate, note);
    await repositories.followUps.save(followUp);
    return followUp;
  }

  Future<void> rescheduleFollowUp(FollowUp followUp, DateTime dueDate) =>
      repositories.followUps.save(
        followUp.copyWith(dueDate: dateOnly(dueDate)),
      );

  Future<void> markFollowUpDone(FollowUp followUp) => repositories.followUps
      .save(followUp.copyWith(completedAt: AppClock.now()));

  /// A lead becomes a client, as "Add client" would make it: with [project]
  /// as its first project. No project is added when the contact already has
  /// one, for example from an accepted quote.
  Future<void> convertToClient({FirstProject? project}) async {
    final contact = state.contact;
    if (contact == null || contact.type == ContactType.client) return;
    final now = AppClock.now();
    final hasProject = (await repositories.projects.getAll()).any(
      (p) => p.contactId == contactId,
    );
    final first = project == null || hasProject
        ? null
        : clientProject(
            id: newId(),
            contactId: contactId,
            title: project.title,
            agreedPriceCents: project.priceCents,
            status: project.status,
            createdAt: now,
            deadline: project.deadline,
          );
    if (first != null) await repositories.projects.save(first);
    await repositories.contacts.save(promoteToClient(contact, now));
  }

  @override
  Future<void> close() async {
    for (final sub in _subs) {
      await sub.cancel();
    }
    return super.close();
  }
}

/// Open follow-ups by due date, then done ones, most recently completed first.
List<FollowUp> sortFollowUps(Iterable<FollowUp> followUps) {
  final open = followUps.where((f) => !f.isDone).toList()
    ..sort((a, b) => a.dueDate.compareTo(b.dueDate));
  final done = followUps.where((f) => f.isDone).toList()
    ..sort((a, b) => b.completedAt!.compareTo(a.completedAt!));
  return [...open, ...done];
}
