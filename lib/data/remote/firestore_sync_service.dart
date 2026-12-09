import 'dart:async';

import '../../data/app_repositories.dart';
import '../../data/mappers.dart';
import '../../data/seed_data.dart';
import '../../domain/entity.dart';
import '../../domain/models.dart';
import '../../domain/repository.dart';
import 'sync_service.dart';
import 'sync_store.dart';

class FirestoreSyncService implements SyncService {
  FirestoreSyncService({required this.repositories, required this.store})
    : _collections = [
        _EntityCollection<Contact>(
          name: 'contacts',
          repository: repositories.contacts,
          toMap: contactToMap,
          fromMap: contactFromMap,
        ),
        _EntityCollection<FollowUp>(
          name: 'followUps',
          repository: repositories.followUps,
          toMap: followUpToMap,
          fromMap: followUpFromMap,
        ),
        _EntityCollection<Project>(
          name: 'projects',
          repository: repositories.projects,
          toMap: projectToMap,
          fromMap: projectFromMap,
        ),
        _EntityCollection<Quote>(
          name: 'quotes',
          repository: repositories.quotes,
          toMap: quoteToMap,
          fromMap: quoteFromMap,
        ),
        _EntityCollection<Payment>(
          name: 'payments',
          repository: repositories.payments,
          toMap: paymentToMap,
          fromMap: paymentFromMap,
        ),
      ];

  final AppRepositories repositories;
  final SyncStore store;
  final List<_EntityCollection<Entity>> _collections;
  final _statusController = StreamController<SyncStatus>.broadcast();
  final Map<String, Set<String>> _managedIds = {};
  final List<StreamSubscription<void>> _subscriptions = [];
  SyncStatus _status = const SyncStatus(state: SyncState.idle);
  String? _uid;
  Future<void> _pendingSync = Future<void>.value();

  @override
  Stream<SyncStatus> get status async* {
    yield _status;
    yield* _statusController.stream;
  }

  @override
  Future<void> start(String uid) async {
    if (uid.isEmpty) throw ArgumentError.value(uid, 'uid', 'Must not be empty');
    await stop();
    _uid = uid;
    _setStatus(SyncState.syncing);
    try {
      await _syncWithRemote(uid, seedIfEmpty: true);
    } on Object catch (_) {
      _reportError();
    }
    for (final collection in _collections) {
      _subscriptions.add(
        collection.repository.changes.listen((_) {
          unawaited(_enqueueSync());
        }),
      );
    }
  }

  Future<void> _enqueueSync() {
    final uid = _uid;
    if (uid == null) return Future<void>.value();
    _setStatus(SyncState.syncing);
    _pendingSync = _pendingSync
        .then((_) {
          store.beginSync();
          return _pushLocalChanges(uid);
        })
        .catchError((Object _) => _reportError());
    return _pendingSync;
  }

  Future<void> _syncWithRemote(String uid, {bool seedIfEmpty = false}) async {
    store.beginSync();
    await store.saveUser(uid, const {});
    var localCount = 0;
    var remoteCount = 0;

    for (final collection in _collections) {
      final localDocuments = await collection.toMaps();
      final localById = {
        for (final document in localDocuments)
          document['id']! as String: document,
      };
      final remoteDocuments = await store.getDocuments(uid, collection.name);
      remoteCount += remoteDocuments.length;
      localCount += localDocuments.length;
      _managedIds[collection.name] = {
        for (final document in remoteDocuments)
          _requiredId(document, collection.name),
      };

      for (final remote in remoteDocuments) {
        final id = _requiredId(remote, collection.name);
        final local = localById[id];
        if (local == null || _version(remote).compareTo(_version(local)) >= 0) {
          await collection.saveMap(remote);
        }
      }
    }

    if (seedIfEmpty && localCount == 0 && remoteCount == 0) {
      await seedDemoData(repositories);
    }
    await _pushLocalChanges(uid);
  }

  String _requiredId(Map<String, Object?> document, String collection) {
    final id = document['id'];
    if (id is String && id.isNotEmpty) return id;
    throw FormatException('Missing id in Firestore $collection document');
  }

  DateTime _version(Map<String, Object?> document) {
    for (final key in [
      'updatedAt',
      'updated_at',
      'completed_at',
      'created_at',
      'issue_date',
      'date',
      'due_date',
      'deadline',
    ]) {
      final value = document[key];
      if (value is DateTime) return value;
      if (value is String) {
        final parsed = DateTime.tryParse(value);
        if (parsed != null) return parsed;
      }
    }
    return DateTime.fromMillisecondsSinceEpoch(0);
  }

  Future<void> _pushLocalChanges(String uid) async {
    if (_uid != uid) return;
    for (final collection in _collections) {
      final documents = await collection.toMaps();
      final localIds = documents.map((document) => document['id']! as String);
      final currentIds = localIds.toSet();
      final managedIds = _managedIds.putIfAbsent(collection.name, () => {});

      for (final removedId in managedIds.difference(currentIds)) {
        await store.deleteDocument(uid, collection.name, removedId);
      }
      for (final document in documents) {
        final id = document['id']! as String;
        await store.saveDocument(uid, collection.name, id, document);
      }
      managedIds
        ..clear()
        ..addAll(currentIds);
    }
    if (_uid == uid) {
      _setStatus(
        store.isOffline ? SyncState.offline : SyncState.idle,
        lastSynced: DateTime.now(),
      );
    }
  }

  @override
  Future<void> syncNow() {
    if (_uid == null) throw StateError('Cannot sync before a user signs in');
    final uid = _uid!;
    _setStatus(SyncState.syncing);
    _pendingSync = _pendingSync
        .then((_) => _syncWithRemote(uid))
        .catchError((Object _) => _reportError());
    return _pendingSync;
  }

  void _reportError() {
    _setStatus(store.isOffline ? SyncState.offline : SyncState.error);
  }

  void _setStatus(SyncState state, {DateTime? lastSynced}) {
    _status = SyncStatus(
      state: state,
      lastSynced: lastSynced ?? _status.lastSynced,
    );
    if (!_statusController.isClosed) _statusController.add(_status);
  }

  @override
  Future<void> stop() async {
    for (final subscription in _subscriptions) {
      await subscription.cancel();
    }
    _subscriptions.clear();
    _uid = null;
    _managedIds.clear();
    _setStatus(SyncState.idle);
    await _pendingSync;
  }
}

class _EntityCollection<T extends Entity> {
  const _EntityCollection({
    required this.name,
    required this.repository,
    required this.toMap,
    required this.fromMap,
  });

  final String name;
  final Repository<T> repository;
  final Map<String, Object?> Function(T) toMap;
  final T Function(Map<String, Object?>) fromMap;

  Future<List<Map<String, Object?>>> toMaps() async =>
      (await repository.getAll()).map(toMap).toList();

  Future<void> saveMap(Map<String, Object?> map) =>
      repository.save(fromMap(map));
}
