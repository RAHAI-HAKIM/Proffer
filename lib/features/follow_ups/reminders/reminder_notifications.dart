import 'dart:ui' show VoidCallback;

import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;

/// What the reminders need from the phone; faked in tests.
abstract interface class ReminderNotifications {
  /// Calls [onTap] when a reminder is tapped, also the one that launched
  /// the app.
  Future<void> initialize(VoidCallback onTap);

  /// Whether the phone lets the app show notifications.
  Future<bool> allowed();

  /// Asks for it (Android 13 and later); true when allowed.
  Future<bool> requestPermission();

  /// Reminders not shown yet, with the time each was planned for.
  Future<Map<int, DateTime?>> pending();

  /// Ids on the phone's notification panel now.
  Future<Set<int>> shown();

  /// Replaces the reminder with the same [id], if any.
  Future<void> schedule({
    required int id,
    required DateTime at,
    required String title,
    required String body,
    required String channelName,
  });

  /// Removes the reminder, waiting or shown.
  Future<void> cancel(int id);
}

class LocalReminderNotifications implements ReminderNotifications {
  static const _channel = 'follow_up_reminders';
  final _plugin = FlutterLocalNotificationsPlugin();

  /// The launch notification is reported once, not after every sign-in.
  static bool _launchHandled = false;

  AndroidFlutterLocalNotificationsPlugin? get _android => _plugin
      .resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin
      >();

  @override
  Future<void> initialize(VoidCallback onTap) async {
    await _plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      ),
      onDidReceiveNotificationResponse: (_) => onTap(),
    );
    if (_launchHandled) return;
    _launchHandled = true;
    final launch = await _plugin.getNotificationAppLaunchDetails();
    if (launch?.didNotificationLaunchApp ?? false) onTap();
  }

  @override
  Future<bool> allowed() async =>
      await _android?.areNotificationsEnabled() ?? false;

  @override
  Future<bool> requestPermission() async =>
      await _android?.requestNotificationsPermission() ?? false;

  @override
  Future<Map<int, DateTime?>> pending() async => {
    for (final request in await _plugin.pendingNotificationRequests())
      request.id: DateTime.tryParse(request.payload ?? ''),
  };

  /// Push messages share the panel, so only this channel's are ours.
  @override
  Future<Set<int>> shown() async => {
    for (final n in await _plugin.getActiveNotifications())
      if (n.channelId == _channel) ?n.id,
  };

  @override
  Future<void> schedule({
    required int id,
    required DateTime at,
    required String title,
    required String body,
    required String channelName,
  }) => _plugin.zonedSchedule(
    id: id,
    title: title,
    body: body,
    payload: at.toUtc().toIso8601String(),
    // The exact moment, so no time zone database is needed.
    scheduledDate: tz.TZDateTime.from(at, tz.UTC),
    // Needs no alarm permission; Android may show it a few minutes late.
    androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
    notificationDetails: NotificationDetails(
      android: AndroidNotificationDetails(
        _channel,
        channelName,
        importance: Importance.high,
        priority: Priority.high,
      ),
    ),
  );

  @override
  Future<void> cancel(int id) => _plugin.cancel(id: id);
}
