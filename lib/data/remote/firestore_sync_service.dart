import 'dart:async';
import 'dart:convert';

import '../../data/app_repositories.dart';
import '../../data/mappers.dart';
import '../../data/seed_data.dart';
import '../../domain/entity.dart';
import '../../domain/models.dart';
import '../../domain/repository.dart';
import 'sync_service.dart';
import 'sync_store.dart';

class FirestoreSyncService implements SyncService {
  FirestoreSyncService({
    required this.repositories,
    required this.store,
    this.readLastUid,
    this.writeLastUid,
  })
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
  final Future<String?> Function()? readLastUid;
  final Future<void> Function(String? uid)? writeLastUid;
  final List<_EntityCollection<Entity>> _collections;
  final _statusController = StreamController<SyncStatus>.broadcast();
  final Map<String, Set<String>> _managedIds = {};
  final Map<String, Map<String, String>> _uploadedHashes = {};
  final List<StreamSubscription<void>> _subscriptions = [];
  final List<StreamSubscription<List<Map<String, Object?>>>> _remoteSubscriptions =
      [];
  bool _applyingRemote = false;
  Timer? _retryTimer;
  String? _lastUid;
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
    final storedUid = await readLastUid?.call();
    final previousUid = _lastUid ?? storedUid;
    if (previousUid != null && previousUid != uid) {
      await repositories.clearAll();
      _uploadedHashes.clear();
    }
    _lastUid = uid;
    await writeLastUid?.call(uid);
    _uid = uid;
    _setStatus(SyncState.syncing);
    try {
      await _syncWithRemote(uid);
      _startRemoteListeners(uid);
      _startRetryTimer();
    } on Object catch (_) {
      _reportError();
      _startRetryTimer();
    }
    for (final collection in _collections) {
      _subscriptions.add(
        collection.repository.changes.listen((_) {
          if (_applyingRemote) return;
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

  Future<void> _syncWithRemote(String uid) async {
    store.beginSync();
    await store.saveUser(uid, const {});

    for (final collection in _collections) {
      final localDocuments = await collection.toMaps();
      final localById = {
        for (final document in localDocuments)
          document['id']! as String: document,
      };
      final remoteDocuments = await store.getDocuments(uid, collection.name);
      _managedIds[collection.name] = {
        for (final document in remoteDocuments)
          _requiredId(document, collection.name),
      };

      for (final remote in remoteDocuments) {
        final id = _requiredId(remote, collection.name);
        if (remote['deleted'] == true) {
          _applyingRemote = true;
          try {
            await collection.repository.delete(id);
          } finally {
            _applyingRemote = false;
          }
          continue;
        }
        final local = localById[id];
        if (local == null || _version(remote).compareTo(_version(local)) >= 0) {
          _applyingRemote = true;
          try {
            await collection.saveMap(remote);
          } finally {
            _applyingRemote = false;
          }
        }
      }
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
      final uploadedHashes =
          _uploadedHashes.putIfAbsent(collection.name, () => {});
      final changed = <String, Map<String, Object?>>{};

      for (final removedId in managedIds.difference(currentIds)) {
        if (store is! BatchSyncStore) {
          await store.deleteDocument(uid, collection.name, removedId);
        }
      }
      for (final document in documents) {
        final id = document['id']! as String;
        final hash = _documentHash(document);
        if (uploadedHashes[id] == hash) continue;
        changed[id] = document;
      }
      final removedIds = managedIds.difference(currentIds);
      if (store is BatchSyncStore) {
        final batchStore = store as BatchSyncStore;
        await batchStore.saveDocumentsBatch(uid, collection.name, changed);
        await batchStore.deleteDocumentsBatch(
          uid,
          collection.name,
          removedIds,
        );
      } else {
        for (final entry in changed.entries) {
          await store.saveDocument(
            uid,
            collection.name,
            entry.key,
            entry.value,
          );
        }
        for (final removedId in removedIds) {
          uploadedHashes.remove(removedId);
        }
      }
      for (final entry in changed.entries) {
        uploadedHashes[entry.key] = _documentHash(entry.value);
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

  Future<void> loadDemoData() async {
    final uid = _uid;
    if (uid == null) throw StateError('Cannot load demo data before sign-in');
    for (final collection in _collections) {
      if ((await collection.toMaps()).isNotEmpty) {
        throw StateError('Demo data can only be loaded for an empty account');
      }
    }
    await seedDemoData(repositories);
    await _enqueueSync();
  }

  void _startRemoteListeners(String uid) {
    if (store is! LiveSyncStore) return;
    final liveStore = store as LiveSyncStore;
    for (final collection in _collections) {
      _remoteSubscriptions.add(
        liveStore.watchDocuments(uid, collection.name).listen(
          (documents) => unawaited(_applyRemoteSnapshot(collection, documents)),
          onError: (_) => _reportError(),
        ),
      );
    }
  }

  Future<void> _applyRemoteSnapshot(
    _EntityCollection<Entity> collection,
    List<Map<String, Object?>> documents,
  ) async {
    if (_uid == null) return;
    _applyingRemote = true;
    try {
      final localDocuments = await collection.toMaps();
      final localById = {
        for (final document in localDocuments)
          document['id']! as String: document,
      };
      for (final remote in documents) {
        final id = _requiredId(remote, collection.name);
        if (remote['deleted'] == true) {
          await collection.repository.delete(id);
          continue;
        }
        final local = localById[id];
        if (local == null ||
            _version(remote).compareTo(_version(local)) >= 0) {
          await collection.saveMap(remote);
        }
      }
      final remoteIds = {
        for (final remote in documents)
          if (remote['deleted'] != true) _requiredId(remote, collection.name),
      };
      for (final id in localById.keys.where((id) => !remoteIds.contains(id))) {
        await collection.repository.delete(id);
      }
    } finally {
      _applyingRemote = false;
    }
  }

  void _startRetryTimer() {
    _retryTimer?.cancel();
    _retryTimer = Timer.periodic(const Duration(seconds: 20), (_) {
      if (_uid != null && (_status.state == SyncState.offline ||
          _status.state == SyncState.error)) {
        unawaited(syncNow());
      }
    });
  }

  String _documentHash(Map<String, Object?> document) =>
      base64Url.encode(utf8.encode(jsonEncode(document)));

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
    for (final subscription in _remoteSubscriptions) {
      await subscription.cancel();
    }
    _remoteSubscriptions.clear();
    _retryTimer?.cancel();
    _retryTimer = null;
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
