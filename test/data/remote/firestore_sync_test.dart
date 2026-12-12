import 'package:flutter_test/flutter_test.dart';
import 'package:proffer/data/app_repositories.dart';
import 'package:proffer/data/in_memory_repository.dart';
import 'package:proffer/data/mappers.dart';
import 'package:proffer/data/remote/firestore_sync_service.dart';
import 'package:proffer/data/remote/sync_service.dart';
import 'package:proffer/data/remote/sync_store.dart';
import 'package:proffer/data/seed_data.dart';
import 'package:proffer/domain/models.dart';

void main() {
  group('Firestore entity mapping', () {
    test('round-trips each repository entity through shared mappers', () {
      for (final contact in SeedData.contacts) {
        expect(contactFromMap(contactToMap(contact)), _sameContact(contact));
      }
      for (final followUp in SeedData.followUps) {
        expect(
          followUpFromMap(followUpToMap(followUp)),
          _sameFollowUp(followUp),
        );
      }
      for (final project in SeedData.projects) {
        expect(projectFromMap(projectToMap(project)), _sameProject(project));
      }
      for (final quote in SeedData.quotes) {
        expect(quoteFromMap(quoteToMap(quote)), _sameQuote(quote));
      }
      for (final payment in SeedData.payments) {
        expect(paymentFromMap(paymentToMap(payment)), _samePayment(payment));
      }
    });
  });

  group('Firestore synchronization', () {
    test(
      'a newer remote contact wins and local-only records are pushed',
      () async {
        final older = SeedData.contacts.first.copyWith(
          name: 'Local name',
          updatedAt: DateTime(2026, 6, 24),
        );
        final newerRemote = contactToMap(
          older.copyWith(name: 'Remote name', updatedAt: DateTime(2026, 6, 25)),
        )..['updatedAt'] = DateTime(2026, 6, 25).toIso8601String();
        final localOnly = SeedData.contacts[1];
        final repositories = _repositories(contacts: [older, localOnly]);
        final store = _FakeSyncStore()
          ..documents['contacts'] = {older.id: newerRemote};
        final service = FirestoreSyncService(
          repositories: repositories,
          store: store,
          readLastUid: () async => 'user-1',
        );

        await service.start('user-1');

        expect(
          (await repositories.contacts.getById(older.id))?.name,
          'Remote name',
        );
        expect(store.documents['contacts']!.keys, contains(localOnly.id));
        expect(store.users['user-1'], isNotNull);
        final status = await service.status.first;
        expect(status.state, SyncState.idle);
        expect(status.lastSynced, isNotNull);
        await service.stop();
      },
    );

    test(
      'deleting a previously synced item removes its remote document',
      () async {
        final contact = SeedData.contacts.first;
        final repositories = _repositories();
        final store = _FakeSyncStore()
          ..documents['contacts'] = {contact.id: contactToMap(contact)};
        final service = FirestoreSyncService(
          repositories: repositories,
          store: store,
        );

        await service.start('user-1');
        expect(await repositories.contacts.getById(contact.id), isNotNull);

        await repositories.contacts.delete(contact.id);
        await service.syncNow();

        expect(store.documents['contacts'], isNot(contains(contact.id)));
        await service.stop();
      },
    );

    test('an offline store reports offline after syncing local data', () async {
      final repositories = _repositories();
      final store = _FakeSyncStore()..offline = true;
      final service = FirestoreSyncService(
        repositories: repositories,
        store: store,
      );

      await service.start('user-1');

      expect((await repositories.contacts.getAll()), isEmpty);
      expect((await service.status.first).state, SyncState.offline);
      await service.stop();
    });

    test('a first sign-in clears legacy data with unknown ownership', () async {
      final localContact = SeedData.contacts.first;
      final repositories = _repositories(contacts: [localContact]);
      final store = _FakeSyncStore();
      String? savedUid;
      final service = FirestoreSyncService(
        repositories: repositories,
        store: store,
        readLastUid: () async => null,
        writeLastUid: (uid) async => savedUid = uid,
      );

      await service.start('user-1');

      expect(await repositories.contacts.getAll(), isEmpty);
      expect(store.documents['contacts'], isNull);
      expect(savedUid, 'user-1');
      await service.stop();
    });
  });
}

AppRepositories _repositories({
  Iterable<Contact> contacts = const [],
  Iterable<FollowUp> followUps = const [],
  Iterable<Project> projects = const [],
  Iterable<Quote> quotes = const [],
  Iterable<Payment> payments = const [],
}) => AppRepositories(
  contacts: InMemoryRepository<Contact>(contacts),
  followUps: InMemoryRepository<FollowUp>(followUps),
  projects: InMemoryRepository<Project>(projects),
  quotes: InMemoryRepository<Quote>(quotes),
  payments: InMemoryRepository<Payment>(payments),
);

class _FakeSyncStore implements SyncStore {
  bool offline = false;
  final users = <String, Map<String, Object?>>{};
  final documents = <String, Map<String, Map<String, Object?>>>{};

  @override
  bool get isOffline => offline;

  @override
  void beginSync() {}

  @override
  Future<Map<String, Object?>?> getUser(String uid) async => users[uid];

  @override
  Future<void> saveUser(String uid, Map<String, Object?> data) async {
    users[uid] = {...?users[uid], ...data};
  }

  @override
  Future<List<Map<String, Object?>>> getDocuments(
    String uid,
    String collection,
  ) async => [
    for (final document
        in documents[collection]?.values ?? const <Map<String, Object?>>[])
      Map<String, Object?>.of(document),
  ];

  @override
  Future<void> saveDocument(
    String uid,
    String collection,
    String id,
    Map<String, Object?> data,
  ) async {
    documents.putIfAbsent(collection, () => {})[id] = {
      ...data,
      'id': id,
      'updatedAt': DateTime.now().toIso8601String(),
    };
  }

  @override
  Future<void> deleteDocument(String uid, String collection, String id) async {
    documents[collection]?.remove(id);
  }
}

Matcher _sameContact(Contact expected) => isA<Contact>()
    .having((actual) => actual.id, 'id', expected.id)
    .having((actual) => actual.type, 'type', expected.type)
    .having((actual) => actual.name, 'name', expected.name)
    .having((actual) => actual.updatedAt, 'updatedAt', expected.updatedAt);

Matcher _sameFollowUp(FollowUp expected) => isA<FollowUp>()
    .having((actual) => actual.id, 'id', expected.id)
    .having((actual) => actual.contactId, 'contactId', expected.contactId)
    .having((actual) => actual.dueDate, 'dueDate', expected.dueDate);

Matcher _sameProject(Project expected) => isA<Project>()
    .having((actual) => actual.id, 'id', expected.id)
    .having((actual) => actual.contactId, 'contactId', expected.contactId)
    .having(
      (actual) => actual.agreedPriceCents,
      'amount',
      expected.agreedPriceCents,
    );

Matcher _sameQuote(Quote expected) => isA<Quote>()
    .having((actual) => actual.id, 'id', expected.id)
    .having((actual) => actual.contactId, 'contactId', expected.contactId)
    .having((actual) => actual.totalCents, 'totalCents', expected.totalCents)
    .having((actual) => actual.items.length, 'items', expected.items.length);

Matcher _samePayment(Payment expected) => isA<Payment>()
    .having((actual) => actual.id, 'id', expected.id)
    .having((actual) => actual.projectId, 'projectId', expected.projectId)
    .having(
      (actual) => actual.amountCents,
      'amountCents',
      expected.amountCents,
    );
