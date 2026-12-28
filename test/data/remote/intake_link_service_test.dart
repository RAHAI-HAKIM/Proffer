import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:proffer/data/app_database.dart';
import 'package:proffer/data/remote/intake_link_service.dart';
import 'package:proffer/data/remote/rest_api_client.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

class _TokenProvider implements IdTokenProvider {
  @override
  Future<String?> getIdToken() async => 'firebase-token';
}

String _token(String character) => List.filled(43, character).join();

void main() {
  late AppDatabase database;
  late RestApiClient api;

  tearDown(() async {
    api.close();
    await database.close();
  });

  test(
    'caches links per user and updates local state on rotate and revoke',
    () async {
      sqfliteFfiInit();
      database = await AppDatabase.open(
        factory: databaseFactoryFfi,
        path: inMemoryDatabasePath,
      );
      final requests = <http.Request>[];
      var issueCount = 0;
      api = RestApiClient(
        baseUri: Uri.parse('https://example.test/api/'),
        tokens: _TokenProvider(),
        client: MockClient((request) async {
          requests.add(request);
          if (request.method == 'DELETE') return http.Response('', 204);
          issueCount++;
          return http.Response(
            jsonEncode({
              'shareToken': _token(String.fromCharCode(65 + issueCount)),
            }),
            201,
          );
        }),
      );
      final service = RestIntakeLinkService(
        api: api,
        tokens: SqliteIntakeLinkTokenStore(database),
      );

      final first = await service.getOrCreateShareLink('user-a');
      expect(await service.getOrCreateShareLink('user-a'), first);
      expect(first.path, '/api/v1/intake-form');
      expect(first.fragment, _token('B'));
      expect(first.query, isEmpty);

      final replacement = await service.createShareLink('user-a');
      expect(replacement.fragment, _token('C'));
      await service.revokeShareLink('user-a');
      expect(await service.getOrCreateShareLink('user-a'), isNot(replacement));

      expect(
        requests.map((request) => '${request.method} ${request.url.path}'),
        [
          'POST /api/v1/intake-links',
          'POST /api/v1/intake-links',
          'DELETE /api/v1/intake-links',
          'POST /api/v1/intake-links',
        ],
      );
      expect(
        requests.every(
          (request) =>
              request.headers['Authorization'] == 'Bearer firebase-token',
        ),
        isTrue,
      );
      expect(
        requests.every((request) => !request.body.contains('user-a')),
        isTrue,
      );
    },
  );

  test('discards a malformed cached token and requests a fresh link', () async {
    sqfliteFfiInit();
    database = await AppDatabase.open(
      factory: databaseFactoryFfi,
      path: inMemoryDatabasePath,
    );
    var requestCount = 0;
    api = RestApiClient(
      baseUri: Uri.parse('https://example.test/api/'),
      tokens: _TokenProvider(),
      client: MockClient((request) async {
        requestCount++;
        return http.Response(jsonEncode({'shareToken': _token('Z')}), 201);
      }),
    );
    final tokens = SqliteIntakeLinkTokenStore(database);
    await tokens.write('user-a', 'malformed');
    final service = RestIntakeLinkService(api: api, tokens: tokens);

    final link = await service.getOrCreateShareLink('user-a');

    expect(link.fragment, _token('Z'));
    expect(requestCount, 1);
  });
}
