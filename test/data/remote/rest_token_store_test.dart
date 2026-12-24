import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:proffer/data/remote/rest_api_client.dart';
import 'package:proffer/data/remote/rest_token_store.dart';

class _TokenProvider implements IdTokenProvider {
  @override
  Future<String?> getIdToken() async => 'firebase-token';
}

void main() {
  test(
    'registers and removes FCM tokens through authenticated REST calls',
    () async {
      final requests = <http.Request>[];
      final api = RestApiClient(
        baseUri: Uri.parse('https://example.test/api/'),
        tokens: _TokenProvider(),
        client: MockClient((request) async {
          requests.add(request);
          return http.Response('', 204);
        }),
      );
      final store = RestTokenStore(
        api: api,
        deviceId: () async => 'device-123',
      );

      await store.addToken('uid-not-sent-to-server', 'fcm:token');
      await store.removeToken('uid-not-sent-to-server', 'fcm:token');
      api.close();

      expect(requests.map((request) => request.method), ['POST', 'DELETE']);
      expect(requests.first.url.path, '/api/v1/device-tokens');
      expect(requests.first.headers['Authorization'], 'Bearer firebase-token');
      expect(jsonDecode(requests.first.body), {
        'token': 'fcm:token',
        'deviceId': 'device-123',
      });
      expect(requests.last.url.path, '/api/v1/device-tokens/fcm%3Atoken');
    },
  );
}
