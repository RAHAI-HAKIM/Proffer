import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../app/settings_store.dart';
import '../../../core/clock.dart';
import '../../../domain/models.dart';
import '../../../domain/repository.dart';
import '../../../l10n/app_localizations.dart';
import 'reminder_notifications.dart';
import 'reminder_plan.dart';

/// Keeps the phone's reminders equal to the open follow-ups.
///
/// After any change it plans every reminder again and cancels the rest, so
/// rescheduling, completing or deleting a follow-up needs nothing special.
/// Nothing here throws: without notifications the app works the same.
class ReminderService {
  ReminderService(this.notifications);

  /// The app's own. After changing a reminder setting, call
  /// `ReminderService.instance.refresh()`.
  static ReminderService instance = ReminderService(
    LocalReminderNotifications(),
  );

  final ReminderNotifications notifications;

  /// True when reminders are wanted but the phone does not allow them.
  ValueListenable<bool> get blocked => _blocked;
  final _blocked = ValueNotifier(false);

  Repository<FollowUp>? _followUps;
  Repository<Contact>? _contacts;
  SettingsStore? _settings;
  AppLocalizations? _l10n;
  List<StreamSubscription<void>> _subs = const [];
  Future<void>? _running;
  bool _again = false;
  bool _asked = false;

  Future<void> start({
    required Repository<FollowUp> followUps,
    required Repository<Contact> contacts,
    required SettingsStore settings,
    required AppLocalizations l10n,
    required VoidCallback onTap,
  }) async {
    for (final sub in _subs) {
      unawaited(sub.cancel());
    }
    _followUps = followUps;
    _contacts = contacts;
    _settings = settings;
    _l10n = l10n;
    _asked = false;
    _subs = [
      for (final changes in [followUps.changes, contacts.changes])
        changes.listen((_) => refresh()),
    ];
    try {
      await notifications.initialize(onTap);
    } on Object catch (error) {
      _log(error);
    }
    await refresh();
  }

  /// The texts follow the app's language.
  void setLanguage(AppLocalizations l10n) {
    if (_l10n == null || _l10n!.localeName == l10n.localeName) return;
    _l10n = l10n;
    unawaited(refresh());
  }

  /// Plans again. Calls during a run are answered by one more run.
  Future<void> refresh() {
    if (_running case final running?) {
      _again = true;
      return running;
    }
    return _running = _loop().whenComplete(() => _running = null);
  }

  Future<void> _loop() async {
    do {
      _again = false;
      try {
        await _sync();
      } on Object catch (error) {
        _log(error);
      }
    } while (_again);
  }

  Future<void> _sync() async {
    final followUps = await _followUps?.getAll() ?? const <FollowUp>[];
    final contacts = await _contacts?.getAll() ?? const <Contact>[];
    final settings = _settings;
    final l10n = _l10n;
    final enabled = settings?.reminderNotificationsEnabled ?? false;
    final timeMinutes = settings?.reminderTimeMinutes ?? 0;
    final now = AppClock.now();

    final plan = planReminders(
      followUps: followUps,
      contacts: contacts,
      enabled: enabled,
      timeMinutes: timeMinutes,
      now: now,
    );
    final keep = {for (final reminder in plan) reminder.id};
    final stillDue = remindersStillDue(
      followUps: followUps,
      enabled: enabled,
      timeMinutes: timeMinutes,
      now: now,
    );
    final stale = {
      for (final MapEntry(key: id, value: at)
          in (await notifications.pending()).entries)
        // Android may show a reminder a little late: one whose time has just
        // come is left alone.
        if (!keep.contains(id) &&
            !(stillDue.contains(id) && at != null && !at.isAfter(now)))
          id,
      ...(await notifications.shown()).difference(stillDue),
    };
    for (final id in stale) {
      await notifications.cancel(id);
    }

    if (plan.isEmpty || l10n == null) {
      _blocked.value = enabled && !await notifications.allowed();
      return;
    }
    var allowed = await notifications.allowed();
    if (!allowed && !_asked) {
      _asked = true;
      allowed = await notifications.requestPermission();
    }
    _blocked.value = !allowed;
    // Scheduled even when not allowed: they show if it is allowed later.
    for (final reminder in plan) {
      final note = reminder.note?.trim() ?? '';
      await notifications.schedule(
        id: reminder.id,
        at: reminder.at,
        title: l10n.remindersTitle(reminder.name),
        body: note.isEmpty ? l10n.remindersBody : note,
        channelName: l10n.remindersChannel,
      );
    }
  }

  /// Signed out: no reminder of this account may show any more.
  Future<void> stop() {
    for (final sub in _subs) {
      unawaited(sub.cancel());
    }
    _subs = const [];
    _followUps = null;
    _contacts = null;
    _settings = null;
    _l10n = null;
    return refresh();
  }

  static void _log(Object error) => debugPrint('Reminders: $error');
}
