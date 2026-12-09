import 'package:firebase_messaging/firebase_messaging.dart';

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
