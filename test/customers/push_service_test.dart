import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:proffer/features/notifications/push_message_listener.dart';
import 'package:proffer/features/notifications/push_service.dart';
import 'package:proffer/features/settings/widgets/push_debug_tile.dart';
import 'package:proffer/l10n/app_localizations.dart';
import 'package:proffer/shared/widgets/widgets.dart';

import '../support/test_support.dart';

class FakeMessaging implements MessagingSource {
  String? token = 'token-1';
  PushMessage? initial;
  bool fail = false;
  final calls = <String>[];
  final refresh = StreamController<String>.broadcast();
  final messages = StreamController<PushMessage>.broadcast();
  final opened = StreamController<PushMessage>.broadcast();

  Future<T> _call<T>(String name, T value) async {
    calls.add(name);
    if (fail) throw Exception('no Play services');
    return value;
  }

  @override
  Future<void> requestPermission() => _call('permission', null);

  @override
  Future<String?> getToken() => _call('getToken', token);

  @override
  Future<void> deleteToken() => _call('deleteToken', null);

  @override
  Future<void> subscribeToTopic(String topic) =>
      _call('subscribe $topic', null);

  @override
  Future<void> unsubscribeFromTopic(String topic) =>
      _call('unsubscribe $topic', null);

  @override
  Future<PushMessage?> getInitialMessage() => _call('initial', initial);

  @override
  Stream<String> get onTokenRefresh => refresh.stream;

  @override
  Stream<PushMessage> get onMessage => messages.stream;

  @override
  Stream<PushMessage> get onMessageOpenedApp => opened.stream;
}

/// Stands in for the authenticated device-token API.
class FakeTokenStore implements TokenStore {
  final tokens = <String, Set<String>>{};

  @override
  Future<void> addToken(String uid, String token) async =>
      (tokens[uid] ??= {}).add(token);

  @override
  Future<void> removeToken(String uid, String token) async =>
      tokens[uid]?.remove(token);
}

Widget _app(PushService push, Widget child) => RepositoryProvider.value(
  value: push,
  child: MaterialApp(
    localizationsDelegates: [
      AppLocalizations.delegate,
      ...GlobalMaterialLocalizations.delegates,
    ],
    supportedLocales: AppLocalizations.supportedLocales,
    theme: buildAppTheme(Brightness.light),
    home: Scaffold(body: PushMessageListener(child: child)),
  ),
);

void main() {
  late FakeMessaging messaging;
  late FakeTokenStore store;
  late FcmPushService push;

  setUp(() {
    messaging = FakeMessaging();
    store = FakeTokenStore();
    push = FcmPushService(messaging: messaging, tokens: store);
  });

  group('FcmPushService', () {
    test(
      'start asks permission, saves the token and joins the topic',
      () async {
        await push.start('uid-1');
        expect(messaging.calls, containsAllInOrder(['permission', 'getToken']));
        expect(messaging.calls, contains('subscribe proffer-all'));
        expect(store.tokens['uid-1'], {'token-1'});
        expect(push.token, 'token-1');
      },
    );

    test('a refreshed token replaces the old one', () async {
      await push.start('uid-1');
      messaging.refresh.add('token-2');
      await pumpEventQueue();
      expect(store.tokens['uid-1'], {'token-2'});
      expect(push.token, 'token-2');
    });

    test('stop removes the token and leaves the topic', () async {
      await push.start('uid-1');
      await push.stop();
      expect(store.tokens['uid-1'], isEmpty);
      expect(messaging.calls, contains('unsubscribe proffer-all'));
      expect(messaging.calls, contains('deleteToken'));
      expect(push.token, isNull);

      // No longer listening after stop.
      messaging.refresh.add('token-3');
      await pumpEventQueue();
      expect(store.tokens['uid-1'], isEmpty);
    });

    test('nothing throws without Play services', () async {
      messaging.fail = true;
      await push.start('uid-1');
      expect(push.token, isNull);
      await push.stop();
    });

    test('the launching notification opens its route once listened', () async {
      messaging.initial = const PushMessage(title: 'Hi');
      await push.start('uid-1');
      // The shell listens only after sign-in finishes.
      final routes = <String>[];
      push.openRoute.listen(routes.add);
      await pumpEventQueue();
      expect(routes, [defaultPushRoute]);
    });

    test('a tapped notification opens data.route', () async {
      await push.start('uid-1');
      final routes = <String>[];
      push.openRoute.listen(routes.add);
      messaging.opened.add(const PushMessage(route: '/contact'));
      messaging.opened.add(const PushMessage());
      await pumpEventQueue();
      expect(routes, ['/contact', '/follow-ups']);
    });
  });

  group('in the app', () {
    setUpAll(loadFonts);

    testWidgets('a foreground message shows a snackbar with View', (
      tester,
    ) async {
      await push.start('uid-1');
      final routes = <String>[];
      push.openRoute.listen(routes.add);
      await tester.pumpWidget(_app(push, const SizedBox()));

      messaging.messages.add(
        const PushMessage(
          title: 'Follow-up due',
          body: 'Maya Chen',
          route: '/follow-ups',
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Follow-up due — Maya Chen'), findsOneWidget);
      await tester.tap(find.text('View'));
      await tester.pumpAndSettle();
      expect(routes, ['/follow-ups']);

      // Without a route there is nothing to view.
      messaging.messages.add(const PushMessage(title: 'Hello'));
      await tester.pumpAndSettle();
      expect(find.text('Hello'), findsOneWidget);
      expect(find.text('View'), findsNothing);
    });

    testWidgets('the settings tile shows and copies the token', (tester) async {
      String? copied;
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          if (call.method == 'Clipboard.setData') {
            copied = (call.arguments as Map)['text'] as String;
          }
          return null;
        },
      );
      addTearDown(
        () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          SystemChannels.platform,
          null,
        ),
      );
      await push.start('uid-1');
      await tester.pumpWidget(_app(push, const PushDebugTile()));
      expect(find.text('token-1'), findsOneWidget);
      await tester.tap(find.text('Copy'));
      await tester.pumpAndSettle();
      expect(copied, 'token-1');
      expect(find.text('Token copied'), findsOneWidget);
    });

    testWidgets('without a token the tile says why', (tester) async {
      await tester.pumpWidget(_app(NoopPushService(), const PushDebugTile()));
      expect(find.textContaining('No token yet'), findsOneWidget);
      expect(find.text('Copy'), findsNothing);
    });
  });
}
