import 'package:flutter_test/flutter_test.dart';
import 'package:proffer/data/app_database.dart';
import 'package:proffer/data/app_repositories.dart';
import 'package:proffer/data/remote/sqlite_sync_outbox.dart';
import 'package:proffer/data/seed_data.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  late AppDatabase database;
  late AppRepositories repositories;
  late SqliteSyncOutbox outbox;

  setUp(() async {
    sqfliteFfiInit();
    database = await AppDatabase.open(
      factory: databaseFactoryFfi,
      path: inMemoryDatabasePath,
    );
    repositories = AppRepositories.sqlite(database);
    outbox = repositories.syncOutbox!;
  });

  tearDown(() async => repositories.close());

  test('entity writes and deletes enter the durable queue in order', () async {
    await outbox.activate('user-a');
    final contact = SeedData.contacts.first;
    final followUp = SeedData.followUps.first;
    await repositories.contacts.save(contact);
    await repositories.followUps.save(followUp);
    await repositories.followUps.delete(followUp.id);

    final queued = await outbox.getPending();
    expect(queued.map((mutation) => mutation.entityType), [
      'contacts',
      'followUps',
      'followUps',
    ]);
    expect(queued.map((mutation) => mutation.operation), [
      'upsert',
      'upsert',
      'delete',
    ]);
    expect(queued.last.payload, {'id': followUp.id});
    expect(
      queued.every((mutation) => mutation.sourceDeviceId.isNotEmpty),
      isTrue,
    );
    expect((await outbox.deviceId), queued.first.sourceDeviceId);
  });

  test(
    'acknowledgement persists revisions and removes only accepted entries',
    () async {
      await outbox.activate('user-a');
      final contact = SeedData.contacts.first;
      await repositories.contacts.save(contact);
      final first = (await outbox.getPending()).single;
      await outbox.storeRemoteRevision('user-a', 5);

      await outbox.acknowledge(
        uid: 'user-a',
        mutationIds: [first.mutationId],
        entityRevisions: {'contacts:${contact.id}': 12},
      );
      await repositories.contacts.save(
        contact.copyWith(name: 'Updated locally'),
      );

      final pending = (await outbox.getPending()).single;
      expect(pending.baseRevision, 12);
      expect(await outbox.entityRevision('user-a', 'contacts', contact.id), 12);
      expect(await outbox.remoteRevision('user-a'), 5);

      await outbox.recordFailure('user-a', [
        pending.mutationId,
      ], StateError('offline'));
      final row = (await database.database.query('sync_outbox')).single;
      expect(row['attempt_count'], 1);
      expect(row['last_error'], contains('offline'));
    },
  );

  test(
    'initial bootstrap is idempotent and keeps queued data account-scoped',
    () async {
      await outbox.activate('user-a');
      final contact = SeedData.contacts.first;
      final record = InitialSyncRecord(
        entityType: 'contacts',
        entityId: contact.id,
        payload: {
          'id': contact.id,
          'type': contact.type.name,
          'name': contact.name,
        },
      );

      await outbox.initializeWithLocalData('user-a', [record]);
      await outbox.initializeWithLocalData('user-a', [
        InitialSyncRecord(
          entityType: 'contacts',
          entityId: 'ignored',
          payload: {'id': 'ignored'},
        ),
      ]);

      expect(await outbox.isInitialized('user-a'), isTrue);
      expect(await outbox.isInitialized('user-b'), isFalse);
      expect((await outbox.getPending()).map((mutation) => mutation.entityId), [
        contact.id,
      ]);
      expect((await outbox.getPending()).single.payload, record.payload);
    },
  );

  test('sign-out clearing retains only the owning account outbox', () async {
    await outbox.activate('user-a');
    final contact = SeedData.contacts.first;
    await repositories.contacts.save(contact);

    await repositories.clearEntities();
    await outbox.resetUserProgress('user-a');

    expect(await repositories.contacts.getById(contact.id), isNull);
    expect(
      (await outbox.getPending(uid: 'user-a')).single.entityId,
      contact.id,
    );
    await outbox.activate('user-b');
    expect(await outbox.getPending(uid: 'user-b'), isEmpty);
    expect(
      (await outbox.getPending(uid: 'user-a')).single.entityId,
      contact.id,
    );
  });
}
