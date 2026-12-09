import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';

abstract interface class PushService {
  Future<void> start(String uid);
  Future<void> stop();
  Stream<String> get openRoute;
  String? get token;
}

class NoopPushService implements PushService {
  @override
  Stream<String> get openRoute => const Stream<String>.empty();

  @override
  String? get token => null;

  @override
  Future<void> start(String uid) async {}

  @override
  Future<void> stop() async {}
}

@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {}

/// The route a tapped notification opens when its data names none.
const defaultPushRoute = '/follow-ups';

/// Every signed-in device listens to this topic, so a test message from the
/// Firebase console reaches all of them.
const pushTopic = 'proffer-all';

/// A notification with the screen it points to (`data.route`).
class PushMessage {
  const PushMessage({this.title, this.body, this.route});

  factory PushMessage.fromRemote(RemoteMessage message) => PushMessage(
    title: message.notification?.title,
    body: message.notification?.body,
    route: switch (message.data['route']) {
      final String route when route.isNotEmpty => route,
      _ => null,
    },
  );

  final String? title, body;
  final String? route;
}

/// What [FcmPushService] needs from Firebase Messaging; faked in tests.
abstract interface class MessagingSource {
  Future<void> requestPermission();
  Future<String?> getToken();
  Stream<String> get onTokenRefresh;
  Future<void> deleteToken();
  Future<void> subscribeToTopic(String topic);
  Future<void> unsubscribeFromTopic(String topic);

  /// Messages that arrive while the app is open.
  Stream<PushMessage> get onMessage;

  /// Notifications tapped while the app was in the background.
  Stream<PushMessage> get onMessageOpenedApp;

  /// The notification that launched the app, if any.
  Future<PushMessage?> getInitialMessage();
}

/// Where a user's device tokens are kept: `users/{uid}.fcmTokens`.
abstract interface class TokenStore {
  Future<void> addToken(String uid, String token);
  Future<void> removeToken(String uid, String token);
}

/// Shows foreground messages; [FcmPushService] has them, the no-op does not.
abstract interface class ForegroundPush {
  Stream<PushMessage> get foreground;

  /// Sends [route] down [PushService.openRoute], e.g. from a "View" button.
  void open(String route);
}

/// Push notifications with Firebase Cloud Messaging.
///
/// [start] asks for permission, saves the device token on the user's
/// document, follows token refreshes and joins [pushTopic]. [stop] undoes
/// that. Nothing here throws: a phone without Google Play services, or no
/// network, only means no notifications.
class FcmPushService implements PushService, ForegroundPush {
  FcmPushService({required this.messaging, required this.tokens});

  /// The real Firebase services. Call after `Firebase.initializeApp`.
  factory FcmPushService.firebase() => FcmPushService(
    messaging: FirebaseMessagingSource(),
    tokens: FirestoreTokenStore(),
  );

  final MessagingSource messaging;
  final TokenStore tokens;

  late final _routes = StreamController<String>.broadcast(
    onListen: _flushPending,
  );
  final _foreground = StreamController<PushMessage>.broadcast();
  final _subs = <StreamSubscription<Object?>>[];

  String? _uid;
  String? _token;

  /// A route that came before anyone listened, e.g. from the notification
  /// that launched the app.
  String? _pending;

  @override
  String? get token => _token;

  @override
  Stream<String> get openRoute => _routes.stream;

  @override
  Stream<PushMessage> get foreground => _foreground.stream;

  @override
  void open(String route) {
    if (_routes.hasListener) {
      _routes.add(route);
    } else {
      _pending = route;
    }
  }

  void _flushPending() {
    final route = _pending;
    if (route == null) return;
    _pending = null;
    // After the listener is attached.
    scheduleMicrotask(() => _routes.add(route));
  }

  void _opened(PushMessage message) => open(message.route ?? defaultPushRoute);

  @override
  Future<void> start(String uid) async {
    if (_uid == uid) return;
    if (_uid != null) await stop();
    _uid = uid;

    // Listen first: these do not depend on permission or the token.
    _subs
      ..add(messaging.onMessage.listen(_foreground.add, onError: _log))
      ..add(messaging.onMessageOpenedApp.listen(_opened, onError: _log))
      ..add(
        messaging.onTokenRefresh.listen((token) async {
          final old = _token;
          _token = token;
          await _try(() => tokens.addToken(uid, token));
          if (old != null && old != token) {
            await _try(() => tokens.removeToken(uid, old));
          }
        }, onError: _log),
      );

    await _try(messaging.requestPermission);
    _token = await _try<String?>(messaging.getToken);
    if (_token case final token?) {
      await _try(() => tokens.addToken(uid, token));
    }
    await _try(() => messaging.subscribeToTopic(pushTopic));

    if (await _try(messaging.getInitialMessage) case final message?) {
      _opened(message);
    }
  }

  @override
  Future<void> stop() async {
    final uid = _uid;
    _uid = null;
    for (final sub in _subs) {
      await sub.cancel();
    }
    _subs.clear();
    _pending = null;
    if (uid == null) return;
    if (_token case final token?) {
      await _try(() => tokens.removeToken(uid, token));
    }
    await _try(() => messaging.unsubscribeFromTopic(pushTopic));
    await _try(messaging.deleteToken);
    _token = null;
  }

  static Future<T?> _try<T>(Future<T> Function() action) async {
    try {
      return await action();
    } on Object catch (error) {
      _log(error);
      return null;
    }
  }

  static void _log(Object error) => debugPrint('Push: $error');
}

/// Uses the registration-token calls on purpose: the console's "Send test
/// message" and topic sends target this token. Their replacement,
/// `register()`, hands out an installation id for direct sends instead.
// ignore_for_file: deprecated_member_use
class FirebaseMessagingSource implements MessagingSource {
  FirebaseMessaging get _m => FirebaseMessaging.instance;

  @override
  Future<void> requestPermission() => _m.requestPermission();

  @override
  Future<String?> getToken() => _m.getToken();

  @override
  Stream<String> get onTokenRefresh => _m.onTokenRefresh;

  @override
  Future<void> deleteToken() => _m.deleteToken();

  @override
  Future<void> subscribeToTopic(String topic) => _m.subscribeToTopic(topic);

  @override
  Future<void> unsubscribeFromTopic(String topic) =>
      _m.unsubscribeFromTopic(topic);

  @override
  Stream<PushMessage> get onMessage =>
      FirebaseMessaging.onMessage.map(PushMessage.fromRemote);

  @override
  Stream<PushMessage> get onMessageOpenedApp =>
      FirebaseMessaging.onMessageOpenedApp.map(PushMessage.fromRemote);

  @override
  Future<PushMessage?> getInitialMessage() async {
    final message = await _m.getInitialMessage();
    return message == null ? null : PushMessage.fromRemote(message);
  }
}

class FirestoreTokenStore implements TokenStore {
  DocumentReference<Map<String, dynamic>> _user(String uid) =>
      FirebaseFirestore.instance.collection('users').doc(uid);

  @override
  Future<void> addToken(String uid, String token) => _user(uid).set({
    'fcmTokens': FieldValue.arrayUnion([token]),
  }, SetOptions(merge: true));

  @override
  Future<void> removeToken(String uid, String token) => _user(uid).set({
    'fcmTokens': FieldValue.arrayRemove([token]),
  }, SetOptions(merge: true));
}
