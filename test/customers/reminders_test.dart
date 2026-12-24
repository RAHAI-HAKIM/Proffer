// The phone's reminders always equal the open follow-ups.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:proffer/app/app.dart';
import 'package:proffer/app/settings_store.dart';
import 'package:proffer/core/clock.dart';
import 'package:proffer/data/in_memory_repository.dart';
import 'package:proffer/domain/models.dart';
import 'package:proffer/features/follow_ups/reminders/reminder_notifications.dart';
import 'package:proffer/features/follow_ups/reminders/reminder_plan.dart';
import 'package:proffer/features/follow_ups/reminders/reminder_service.dart';
import 'package:proffer/features/follow_ups/screens/follow_ups_screen.dart';
import 'package:proffer/l10n/app_localizations.dart';

import '../support/test_support.dart';

class FakeNotifications implements ReminderNotifications {
  FakeNotifications({this.isAllowed = true, this.grants = false});

  bool isAllowed, grants;
  bool fail = false;
  int asked = 0;
  VoidCallback? tap;
  final waiting = <int, ({DateTime at, String title, String body})>{};
  final onScreen = <int>{};

  @override
  Future<void> initialize(VoidCallback onTap) async => tap = onTap;

  @override
  Future<bool> allowed() async => isAllowed;

  @override
  Future<bool> requestPermission() async {
    asked++;
    return isAllowed = grants;
  }

  @override
  Future<Map<int, DateTime?>> pending() async {
    if (fail) throw Exception('no notifications here');
    return {for (final e in waiting.entries) e.key: e.value.at};
  }

  @override
  Future<Set<int>> shown() async => {...onScreen};

  @override
  Future<void> schedule({
    required int id,
    required DateTime at,
    required String title,
    required String body,
    required String channelName,
  }) async => waiting[id] = (at: at, title: title, body: body);

  @override
  Future<void> cancel(int id) async {
    waiting.remove(id);
    onScreen.remove(id);
  }
}

final _ana = Contact(
  id: 'ana',
  type: ContactType.lead,
  name: 'Ana',
  createdAt: DateTime(2026, 6, 1),
  updatedAt: DateTime(2026, 6, 1),
);

FollowUp _followUp(int day, {String id = 'f', String? note}) => FollowUp(
  id: id,
  contactId: 'ana',
  dueDate: DateTime(2026, 6, day),
  note: note,
);

void main() {
  late InMemoryRepository<FollowUp> followUps;
  late InMemoryRepository<Contact> contacts;
  late MemorySettingsStore settings;
  late FakeNotifications phone;
  late ReminderService service;
  final id = reminderId('f');

  // The fixed clock says 24 June 2026, 09:00.
  Future<void> start({String language = 'en'}) => service.start(
    followUps: followUps,
    contacts: contacts,
    settings: settings,
    l10n: lookupAppLocalizations(Locale(language)),
    onTap: () {},
  );

  /// Lets the change event reach the service, then waits for its run.
  Future<void> settle() async {
    await pumpEventQueue();
    await service.refresh();
  }

  setUp(() {
    followUps = InMemoryRepository();
    contacts = InMemoryRepository([_ana]);
    settings = MemorySettingsStore();
    phone = FakeNotifications();
    service = ReminderService(phone);
  });
  tearDown(() {
    useFixedClock();
    return service.stop();
  });

  test('an open follow-up rings at 09:00 by default', () async {
    await followUps.save(_followUp(26, note: 'Send the logo'));
    await start();
    expect(phone.waiting, {
      id: (
        at: DateTime(2026, 6, 26, 9),
        title: 'Follow up with Ana',
        body: 'Send the logo',
      ),
    });
    expect(service.blocked.value, isFalse);
    expect(phone.asked, 0);
  });

  test('without a note the text is in the app language', () async {
    await followUps.save(_followUp(26));
    await start(language: 'fr');
    expect(phone.waiting[id]!.title, 'Relancer Ana');
    expect(phone.waiting[id]!.body, 'Prévu aujourd’hui');
  });

  test('the time and the switch in settings are used', () async {
    await followUps.save(_followUp(26));
    await settings.setReminderTimeMinutes(18 * 60 + 30);
    await start();
    expect(phone.waiting[id]!.at, DateTime(2026, 6, 26, 18, 30));

    await settings.setReminderNotificationsEnabled(false);
    await service.refresh();
    expect(phone.waiting, isEmpty);
    expect(service.blocked.value, isFalse);
  });

  test('rescheduling moves the reminder and clears the shown one', () async {
    await followUps.save(_followUp(26));
    await start();
    phone.onScreen.add(id);
    await followUps.save(_followUp(29));
    await settle();
    expect(phone.waiting.keys, [id]);
    expect(phone.waiting[id]!.at, DateTime(2026, 6, 29, 9));
    expect(phone.onScreen, isEmpty);
  });

  test('completing or deleting cancels it, waiting or shown', () async {
    await followUps.save(_followUp(26));
    await followUps.save(_followUp(27, id: 'g'));
    await start();
    expect(phone.waiting, hasLength(2));
    phone.onScreen.add(id);
    await followUps.save(
      _followUp(26).copyWith(completedAt: DateTime(2026, 6, 24)),
    );
    await followUps.delete('g');
    await settle();
    expect(phone.waiting, isEmpty);
    expect(phone.onScreen, isEmpty);
  });

  test('a late reminder is not cancelled before it shows', () async {
    await followUps.save(_followUp(24));
    AppClock.now = () => DateTime(2026, 6, 24, 8);
    await start();
    expect(phone.waiting.keys, [id]);

    AppClock.now = () => DateTime(2026, 6, 24, 9, 2);
    await service.refresh();
    expect(phone.waiting.keys, [id], reason: 'still on its way');

    phone.waiting.clear();
    phone.onScreen.add(id);
    await service.refresh();
    expect(phone.onScreen, {id}, reason: 'open and due, so it stays');
  });

  test('moved to today after the time, the old reminder goes', () async {
    await followUps.save(_followUp(26));
    await start();
    await followUps.save(_followUp(24));
    await settle();
    expect(phone.waiting, isEmpty);
  });

  test('without permission it asks once and reports it', () async {
    phone.isAllowed = false;
    await followUps.save(_followUp(26));
    await start();
    await service.refresh();
    expect(phone.asked, 1);
    expect(service.blocked.value, isTrue);

    phone.isAllowed = true; // turned on in the phone's settings
    await service.refresh();
    expect(service.blocked.value, isFalse);
    expect(phone.waiting.keys, [id]);
  });

  test('signing out removes every reminder', () async {
    await followUps.save(_followUp(26));
    await start();
    phone.onScreen.add(id);
    await service.stop();
    expect(phone.waiting, isEmpty);
    expect(phone.onScreen, isEmpty);
    await followUps.save(_followUp(27));
    await settle();
    expect(phone.waiting, isEmpty);
  });

  test('a phone without notifications does not break anything', () async {
    phone.fail = true;
    await followUps.save(_followUp(26));
    await start();
    await settle();
  });

  test('ids are stable and only the soonest are planned', () {
    expect(reminderId('f'), reminderId('f'));
    expect(reminderId('f'), isNot(reminderId('g')));
    final plan = planReminders(
      followUps: [
        for (var i = maxReminders + 20; i > 0; i--) _followUp(24 + i, id: '$i'),
      ],
      contacts: [_ana],
      enabled: true,
      timeMinutes: 540,
      now: AppClock.now(),
    );
    expect(plan, hasLength(maxReminders));
    expect(plan.first.at, DateTime(2026, 6, 25, 9));
    expect({for (final r in plan) r.id}, hasLength(maxReminders));
  });

  group('in the app', () {
    setUpAll(loadFonts);
    late ReminderService previous;
    setUp(() {
      previous = ReminderService.instance;
      ReminderService.instance = service;
    });
    tearDown(() => ReminderService.instance = previous);

    testWidgets('a tap opens Follow-ups, which says when they are off', (
      tester,
    ) async {
      phone.isAllowed = false;
      usePhone(tester, small: true);
      await tester.pumpWidget(
        ProfferApp(services: await signedInTestServices()),
      );
      await tester.pumpAndSettle();
      expect(phone.waiting, isNotEmpty);

      await tester.tap(find.text('Customers').last);
      await tester.pumpAndSettle();
      phone.tap!();
      await tester.pumpAndSettle();
      expect(find.byType(FollowUpsScreen), findsOneWidget);
      expect(find.textContaining('Notifications are off'), findsOneWidget);

      phone.isAllowed = true;
      await service.refresh();
      await tester.pumpAndSettle();
      expect(find.textContaining('Notifications are off'), findsNothing);
      expect(tester.takeException(), isNull);
    });
  });
}
