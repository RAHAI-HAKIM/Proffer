import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:proffer/data/app_database.dart';
import 'package:proffer/data/app_repositories.dart';
import 'package:proffer/data/remote/rest_api_client.dart';
import 'package:proffer/data/remote/rest_sync_service.dart';
import 'package:proffer/data/remote/sync_service.dart';
import 'package:proffer/data/seed_data.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

class _FixedTokenProvider implements IdTokenProvider {
  @override
  Future<String?> getIdToken() async => 'test-token';
}

void main() {
  late AppDatabase database;
  late AppRepositories repositories;
  late RestApiClient api;
  late RestSyncService service;

  Future<void> openService(
    Future<http.Response> Function(http.Request request) respond, {
    Duration retryInterval = const Duration(seconds: 20),
  }) async {
    sqfliteFfiInit();
    database = await AppDatabase.open(
      factory: databaseFactoryFfi,
      path: inMemoryDatabasePath,
    );
    repositories = AppRepositories.sqlite(database);
    api = RestApiClient(
      baseUri: Uri.parse('https://example.test/api/'),
      tokens: _FixedTokenProvider(),
      client: MockClient(respond),
    );
    service = RestSyncService(
      repositories: repositories,
      outbox: repositories.syncOutbox!,
      api: api,
      readLastUid: () async => 'user-a',
      retryInterval: retryInterval,
    );
  }

  tearDown(() async {
    await service.stop();
    api.close();
    await repositories.close();
  });

  test(
    'pushes queued local changes and removes only acknowledged mutations',
    () async {
      final requests = <http.Request>[];
      await openService((request) async {
        requests.add(request);
        expect(request.headers['Authorization'], 'Bearer test-token');
        if (request.url.path.endsWith('/sync')) {
          return http.Response(
            jsonEncode({
              'changes': [],
              'serverRevision':
                  requests.any((sent) => sent.url.path.endsWith('/sync/push'))
                  ? 1
                  : 0,
              'hasMore': false,
            }),
            200,
          );
        }
        final body = jsonDecode(request.body) as Map<String, Object?>;
        final mutations = body['mutations']! as List<Object?>;
        final ids = [
          for (final mutation in mutations)
            (mutation! as Map<String, Object?>)['mutationId']! as String,
        ];
        return http.Response(
          jsonEncode({
            'acceptedMutationIds': ids,
            'serverRevision': 1,
            'updatedAt': '2026-06-24T09:00:00.000Z',
            'entityRevisions': {'contacts:${SeedData.contacts.first.id}': 1},
          }),
          200,
        );
      });

      await repositories.contacts.save(SeedData.contacts.first);
      await service.start('user-a');

      expect(requests.length, 3);
      expect(requests[1].url.path, '/api/v1/sync/push');
      expect(await repositories.syncOutbox!.getPending(), isEmpty);
      expect(
        await repositories.syncOutbox!.entityRevision(
          'user-a',
          'contacts',
          SeedData.contacts.first.id,
        ),
        1,
      );
      expect(await repositories.syncOutbox!.remoteRevision('user-a'), 1);
      expect((await service.status.first).state, SyncState.idle);
    },
  );

  test(
    'pulls remote changes without enqueueing them back to the server',
    () async {
      final remoteContact = SeedData.contacts.first;
      var pushes = 0;
      await openService((request) async {
        if (request.url.path.endsWith('/sync/push')) {
          pushes++;
        }
        return http.Response(
          jsonEncode({
            'changes': [
              {
                'entityType': 'contacts',
                'entityId': remoteContact.id,
                'operation': 'upsert',
                'payload': {
                  'id': remoteContact.id,
                  'type': remoteContact.type.name,
                  'name': 'Remote name',
                  'created_at': remoteContact.createdAt.toIso8601String(),
                  'updated_at': remoteContact.updatedAt.toIso8601String(),
                },
                'revision': 4,
                'updatedAt': '2026-06-24T09:00:00.000Z',
              },
            ],
            'serverRevision': 4,
            'hasMore': false,
          }),
          200,
        );
      });

      await service.start('user-a');

      expect(
        (await repositories.contacts.getById(remoteContact.id))?.name,
        'Remote name',
      );
      expect(pushes, 0);
      expect(await repositories.syncOutbox!.getPending(), isEmpty);
      expect(await repositories.syncOutbox!.remoteRevision('user-a'), 4);
    },
  );

  test(
    'keeps a pending local mutation when the server has a newer copy',
    () async {
      final contact = SeedData.contacts.first;
      var pushedPayloadName = '';
      await openService((request) async {
        if (request.url.path.endsWith('/sync/push')) {
          final body = jsonDecode(request.body) as Map<String, Object?>;
          final mutations = body['mutations']! as List<Object?>;
          final mutation = mutations.first! as Map<String, Object?>;
          pushedPayloadName =
              (mutation['payload']! as Map<String, Object?>)['name']! as String;
          return http.Response(
            jsonEncode({
              'acceptedMutationIds': [mutation['mutationId']],
              'serverRevision': 6,
              'updatedAt': '2026-06-25T09:00:00.000Z',
              'entityRevisions': {'contacts:${contact.id}': 6},
            }),
            200,
          );
        }
        return http.Response(
          jsonEncode({
            'changes': [
              {
                'entityType': 'contacts',
                'entityId': contact.id,
                'operation': 'upsert',
                'payload': {
                  'id': contact.id,
                  'type': contact.type.name,
                  'name': 'Newer remote name',
                  'created_at': contact.createdAt.toIso8601String(),
                  'updated_at': contact.updatedAt.toIso8601String(),
                },
                'revision': 5,
                'updatedAt': '2026-06-25T09:00:00.000Z',
              },
            ],
            'serverRevision': 5,
            'hasMore': false,
          }),
          200,
        );
      });
      final local = contact.copyWith(name: 'Pending local name');
      await repositories.contacts.save(local);

      await service.start('user-a');

      expect(pushedPayloadName, 'Pending local name');
      expect(
        (await repositories.contacts.getById(contact.id))?.name,
        'Pending local name',
      );
    },
  );

  test(
    'retries queued writes automatically after a connection failure',
    () async {
      var failedFirstPull = false;
      var pushCount = 0;
      await openService((request) async {
        if (request.url.path.endsWith('/sync/push')) {
          pushCount++;
          final body = jsonDecode(request.body) as Map<String, Object?>;
          final mutations = body['mutations']! as List<Object?>;
          final mutation = mutations.first! as Map<String, Object?>;
          final id = mutation['entityId']! as String;
          return http.Response(
            jsonEncode({
              'acceptedMutationIds': [mutation['mutationId']],
              'serverRevision': 1,
              'updatedAt': '2026-06-24T09:00:00.000Z',
              'entityRevisions': {'contacts:$id': 1},
            }),
            200,
          );
        }
        if (!failedFirstPull) {
          failedFirstPull = true;
          throw http.ClientException('offline');
        }
        return http.Response(
          jsonEncode({'changes': [], 'serverRevision': 0, 'hasMore': false}),
          200,
        );
      }, retryInterval: const Duration(milliseconds: 10));
      await repositories.contacts.save(SeedData.contacts.first);

      await service.start('user-a');
      await Future<void>.delayed(const Duration(milliseconds: 50));

      expect(pushCount, 1);
      expect(await repositories.syncOutbox!.getPending(), isEmpty);
    },
  );

  test(
    'replays the same mutation ID when the server response is lost',
    () async {
      final pushIds = <String>[];
      Map<String, Object?>? storedMutation;
      var applyCount = 0;
      await openService((request) async {
        if (request.url.path.endsWith('/sync/push')) {
          final body = jsonDecode(request.body) as Map<String, Object?>;
          final mutation =
              (body['mutations']! as List<Object?>).first!
                  as Map<String, Object?>;
          final id = mutation['mutationId']! as String;
          pushIds.add(id);
          storedMutation ??= mutation;
          if (applyCount == 0) {
            applyCount++;
            throw http.ClientException('response lost after commit');
          }
          final entityId = mutation['entityId']! as String;
          return http.Response(
            jsonEncode({
              'acceptedMutationIds': [id],
              'serverRevision': 1,
              'updatedAt': '2026-06-24T09:00:00.000Z',
              'entityRevisions': {'contacts:$entityId': 1},
            }),
            200,
          );
        }
        final mutation = storedMutation;
        if (mutation == null) {
          return http.Response(
            jsonEncode({'changes': [], 'serverRevision': 0, 'hasMore': false}),
            200,
          );
        }
        final payload = mutation['payload']! as Map<String, Object?>;
        final entityId = mutation['entityId']! as String;
        return http.Response(
          jsonEncode({
            'changes': [
              {
                'entityType': 'contacts',
                'entityId': entityId,
                'operation': 'upsert',
                'payload': payload,
                'revision': 1,
                'updatedAt': '2026-06-24T09:00:00.000Z',
              },
            ],
            'serverRevision': 1,
            'hasMore': false,
          }),
          200,
        );
      }, retryInterval: const Duration(milliseconds: 10));
      await repositories.contacts.save(SeedData.contacts.first);

      await service.start('user-a');
      await Future<void>.delayed(const Duration(milliseconds: 60));

      expect(pushIds.length, 2);
      expect(pushIds[0], pushIds[1]);
      expect(applyCount, 1);
      expect(await repositories.syncOutbox!.getPending(), isEmpty);
    },
  );
}
