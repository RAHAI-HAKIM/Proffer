import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/clock.dart';
import '../../../domain/models.dart';
import '../../../domain/repository.dart';

/// A follow-up with its contact.
class FollowUpRow {
  const FollowUpRow({required this.followUp, required this.contact});

  final FollowUp followUp;
  final Contact contact;
}

class FollowUpsState {
  const FollowUpsState({
    this.loaded = false,
    this.overdue = const [],
    this.today = const [],
    this.upcoming = const [],
  });

  final bool loaded;

  /// Open follow-ups, oldest due date first in each group.
  final List<FollowUpRow> overdue, today, upcoming;

  int get openCount => overdue.length + today.length + upcoming.length;
}

/// Open follow-ups grouped by overdue, today and upcoming.
class FollowUpsCubit extends Cubit<FollowUpsState> {
  FollowUpsCubit({required this.followUps, required this.contacts})
    : super(const FollowUpsState()) {
    _subs = [
      for (final s in [followUps.changes, contacts.changes])
        s.listen((_) => load()),
    ];
    load();
  }

  final Repository<FollowUp> followUps;
  final Repository<Contact> contacts;
  late final List<StreamSubscription<void>> _subs;

  Future<void> load() async {
    final all = await followUps.getAll();
    final byId = {for (final c in await contacts.getAll()) c.id: c};
    if (isClosed) return;

    final today = AppClock.today;
    final rows = [
      for (final f in all)
        if (byId[f.contactId] case final c?)
          FollowUpRow(followUp: f, contact: c),
    ];
    final open = rows.where((r) => !r.followUp.isDone).toList()
      ..sort((a, b) => a.followUp.dueDate.compareTo(b.followUp.dueDate));

    emit(
      FollowUpsState(
        loaded: true,
        overdue: [
          for (final r in open)
            if (r.followUp.isOverdue(today)) r,
        ],
        today: [
          for (final r in open)
            if (r.followUp.isDueToday(today)) r,
        ],
        upcoming: [
          for (final r in open)
            if (r.followUp.dueDate.isAfter(today)) r,
        ],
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
