import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../data/app_repositories.dart';
import '../../../domain/models.dart';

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

/// One contact with everything attached to it.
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
