import '../../../domain/models.dart';

/// One notification to show at [at], in the phone's time.
class Reminder {
  const Reminder({
    required this.id,
    required this.at,
    required this.name,
    this.note,
  });

  final int id;
  final DateTime at;

  /// Who to follow up with.
  final String name;
  final String? note;
}

/// Android refuses more than 500 alarms per app; the later ones get their
/// turn as the first ones pass.
const maxReminders = 100;

/// A notification id that is the same after every restart, unlike
/// `hashCode`, so an old notification can be found again (FNV-1a, 31 bits).
int reminderId(String followUpId) {
  var hash = 0x811c9dc5;
  for (final unit in followUpId.codeUnits) {
    hash = ((hash ^ unit) * 0x01000193) & 0xffffffff;
  }
  return hash & 0x7fffffff;
}

/// When [followUp] rings: its due date at [timeMinutes] after midnight.
DateTime reminderTime(FollowUp followUp, int timeMinutes) => DateTime(
  followUp.dueDate.year,
  followUp.dueDate.month,
  followUp.dueDate.day,
  timeMinutes ~/ 60,
  timeMinutes % 60,
);

/// The reminders still to come, soonest first: one for every open follow-up
/// whose time has not passed. Overdue ones stay visible in the app.
List<Reminder> planReminders({
  required Iterable<FollowUp> followUps,
  required Iterable<Contact> contacts,
  required bool enabled,
  required int timeMinutes,
  required DateTime now,
}) {
  if (!enabled) return const [];
  final byId = {for (final c in contacts) c.id: c};
  final plan = [
    for (final f in followUps)
      if (byId[f.contactId] case final contact?)
        if (!f.isDone && reminderTime(f, timeMinutes).isAfter(now))
          Reminder(
            id: reminderId(f.id),
            at: reminderTime(f, timeMinutes),
            name: contact.name,
            note: f.note,
          ),
  ]..sort((a, b) => a.at.compareTo(b.at));
  return plan.take(maxReminders).toList();
}

/// Notifications already on the phone's screen that still make sense: the
/// follow-up is open and its time has come.
Set<int> remindersStillDue({
  required Iterable<FollowUp> followUps,
  required bool enabled,
  required int timeMinutes,
  required DateTime now,
}) => {
  if (enabled)
    for (final f in followUps)
      if (!f.isDone && !reminderTime(f, timeMinutes).isAfter(now))
        reminderId(f.id),
};
