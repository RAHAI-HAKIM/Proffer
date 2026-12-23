import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../../data/app_repositories.dart';
import '../../data/mappers.dart';
import '../../domain/entity.dart';
import '../../domain/models.dart';
import '../../domain/repository.dart';
import 'rest_api_client.dart';
import 'sqlite_sync_outbox.dart';
import 'sync_service.dart';

class RestSyncService implements SyncService {
  RestSyncService({
    required this.repositories,
    required this.outbox,
    required this.api,
    this.readLastUid,
    this.writeLastUid,
    this.retryInterval = const Duration(seconds: 20),
  }) : _collections = [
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
  final SqliteSyncOutbox outbox;
  final RestApiClient api;
  final Future<String?> Function()? readLastUid;
  final Future<void> Function(String? uid)? writeLastUid;
  final Duration retryInterval;
  final List<_EntityCollection> _collections;
  final _statusController = StreamController<SyncStatus>.broadcast();
  final List<StreamSubscription<void>> _subscriptions = [];
  SyncStatus _status = const SyncStatus(state: SyncState.idle);
  String? _uid;
  Timer? _retryTimer;
  Future<void> _pendingSync = Future<void>.value();

  @override
  Stream<SyncStatus> get status async* {
    yield _status;
    yield* _statusController.stream;
  }

  @override
  Future<void> start(String uid) async {
    if (uid.isEmpty) throw ArgumentError.value(uid, 'uid', 'Must not be empty');
    await outbox.activate(uid);
    await stop();
    final previousUid = await readLastUid?.call();
    if (previousUid != null && previousUid != uid) {
      await repositories.clearEntities();
    }
    if (previousUid != uid) await outbox.resetUserProgress(uid);
    await writeLastUid?.call(uid);
    _uid = uid;
    for (final collection in _collections) {
      _subscriptions.add(
        collection.repository.changes.listen((_) {
          if (_uid != null) unawaited(_enqueueSync());
        }),
      );
    }
    _setStatus(SyncState.syncing);
    try {
      await _enqueueSync();
    } catch (error) {
      _reportError(error);
    }
    _startRetryTimer();
  }

  Future<void> _enqueueSync() {
    final uid = _uid;
    if (uid == null) return Future<void>.value();
    _setStatus(SyncState.syncing);
    _pendingSync = _pendingSync.then((_) => _syncOnce(uid)).catchError((
      Object error,
    ) {
      _reportError(error);
    });
    return _pendingSync;
  }

  Future<void> _syncOnce(String uid) async {
    if (_uid != uid) return;
    final isInitialized = await outbox.isInitialized(uid);
    final remoteIds = await _pullChanges(uid, since: isInitialized ? null : 0);
    if (!isInitialized) {
      final pendingKeys = await outbox.pendingEntityKeys(uid: uid);
      final localOnlyRecords = <InitialSyncRecord>[];
      for (final collection in _collections) {
        for (final entity in await collection.getEntities()) {
          final map = collection.toEntityMap(entity);
          final id = map['id'];
          if (id is! String) {
            throw FormatException('Missing entity id in ${collection.name}');
          }
          final key = _entityKey(collection.name, id);
          if (!remoteIds.contains(key) && !pendingKeys.contains(key)) {
            localOnlyRecords.add(
              InitialSyncRecord(
                entityType: collection.name,
                entityId: id,
                payload: map,
              ),
            );
          }
        }
      }
      await outbox.initializeWithLocalData(uid, localOnlyRecords);
    }
    await _pushPending(uid);
    await _pullChanges(uid);
    if (_uid == uid) {
      _setStatus(SyncState.idle, lastSynced: DateTime.now());
    }
  }

  Future<Set<String>> _pullChanges(String uid, {int? since}) async {
    var cursor = since ?? await outbox.remoteRevision(uid);
    final observedRemoteIds = <String>{};
    var hasMore = true;
    while (hasMore) {
      final response = await api.get(
        'sync',
        queryParameters: {'since': '$cursor'},
      );
      final serverRevision = _requiredInt(response, 'serverRevision');
      final changes = response['changes'];
      final more = response['hasMore'];
      if (more is! bool) {
        throw const FormatException('Sync response hasMore must be a boolean');
      }
      hasMore = more;
      if (changes is! List) {
        throw const FormatException('Sync response changes must be a list');
      }
      final pendingKeys = await outbox.pendingEntityKeys(uid: uid);
      for (final value in changes) {
        final change = _parseChange(value);
        final key = _entityKey(change.entityType, change.entityId);
        observedRemoteIds.add(key);
        if (pendingKeys.contains(key)) continue;
        final localRevision = await outbox.entityRevision(
          uid,
          change.entityType,
          change.entityId,
        );
        if (change.revision <= localRevision) continue;
        final collection = _collectionFor(change.entityType);
        await outbox.withoutEnqueue(
          change.entityType,
          change.entityId,
          () async {
            if (change.operation == 'delete') {
              await collection.repository.delete(change.entityId);
            } else {
              await collection.saveMap(change.payload);
            }
          },
        );
        await outbox.saveEntityRevision(
          uid,
          change.entityType,
          change.entityId,
          change.revision,
        );
      }
      final pageRevision = changes.isEmpty
          ? serverRevision
          : _parseChange(changes.last).revision;
      if ((hasMore && changes.isEmpty) ||
          pageRevision < cursor ||
          serverRevision < pageRevision) {
        throw const FormatException('Sync server revision moved backwards');
      }
      cursor = hasMore ? pageRevision : serverRevision;
      await outbox.storeRemoteRevision(uid, cursor);
    }
    return observedRemoteIds;
  }

  Future<void> _pushPending(String uid) async {
    if (_uid != uid) return;
    while (_uid == uid) {
      final pending = await outbox.getPending(uid: uid);
      if (pending.isEmpty) return;
      final mutations = pending.take(100).toList(growable: false);
      try {
        final response = await api.post('sync/push', {
          'mutations': mutations.map((mutation) => mutation.toJson()).toList(),
        });
        final acknowledged = response['acceptedMutationIds'];
        _requiredInt(response, 'serverRevision');
        final entityRevisions = response['entityRevisions'];
        if (acknowledged is! List || entityRevisions is! Map) {
          throw const FormatException('Sync push response is incomplete');
        }
        if (acknowledged.any((id) => id is! String)) {
          throw const FormatException('Sync acknowledgements must be strings');
        }
        final acknowledgedIds = List<String>.from(acknowledged);
        if (acknowledgedIds.toSet().length != acknowledgedIds.length) {
          throw const FormatException(
            'Sync response contains duplicate acknowledgements',
          );
        }
        final requestedIds = mutations
            .map((mutation) => mutation.mutationId)
            .toSet();
        if (acknowledgedIds.any((id) => !requestedIds.contains(id))) {
          throw const FormatException(
            'Sync push acknowledged a mutation that was not sent',
          );
        }
        final revisions = <String, int>{};
        for (final entry in entityRevisions.entries) {
          if (entry.key is! String || entry.value is! int) {
            throw const FormatException('Sync entity revisions are malformed');
          }
          revisions[entry.key as String] = entry.value as int;
        }
        for (final mutation in mutations) {
          if (!revisions.containsKey(
            '${mutation.entityType}:${mutation.entityId}',
          )) {
            throw const FormatException(
              'Sync response omitted a revision for an acknowledged entity',
            );
          }
        }
        if (acknowledgedIds.length != mutations.length) {
          throw const FormatException(
            'Sync server did not acknowledge every mutation',
          );
        }
        await outbox.acknowledge(
          uid: uid,
          mutationIds: acknowledgedIds,
          entityRevisions: revisions,
        );
      } catch (error) {
        await outbox.recordFailure(
          uid,
          mutations.map((mutation) => mutation.mutationId),
          error,
        );
        rethrow;
      }
    }
  }

  _RemoteChange _parseChange(Object? value) {
    if (value is! Map) {
      throw const FormatException('Sync change must be an object');
    }
    final map = Map<String, Object?>.from(value);
    final type = map['entityType'];
    final id = map['entityId'];
    final operation = map['operation'];
    final payload = map['payload'];
    final revision = map['revision'];
    if (type is! String ||
        id is! String ||
        operation is! String ||
        payload is! Map ||
        revision is! int ||
        revision < 1) {
      throw const FormatException('Sync change has invalid fields');
    }
    _collectionFor(type);
    if (operation != 'upsert' && operation != 'delete') {
      throw FormatException('Unsupported sync operation: $operation');
    }
    return _RemoteChange(
      entityType: type,
      entityId: id,
      operation: operation,
      payload: Map<String, Object?>.from(payload),
      revision: revision,
    );
  }

  int _requiredInt(Map<String, Object?> map, String field) {
    final value = map[field];
    if (value is! int || value < 0) {
      throw FormatException(
        'Sync response $field must be a non-negative integer',
      );
    }
    return value;
  }

  _EntityCollection _collectionFor(String entityType) {
    for (final collection in _collections) {
      if (collection.name == entityType) return collection;
    }
    throw FormatException('Unknown sync entity type: $entityType');
  }

  String _entityKey(String entityType, String entityId) =>
      '$entityType:$entityId';

  void _startRetryTimer() {
    _retryTimer?.cancel();
    _retryTimer = Timer.periodic(retryInterval, (_) {
      if (_uid != null &&
          (_status.state == SyncState.offline ||
              _status.state == SyncState.error)) {
        unawaited(_enqueueSync());
      }
    });
  }

  void _reportError(Object error) {
    final isOffline =
        error is SocketException ||
        error is HttpException ||
        error is http.ClientException ||
        error is TimeoutException ||
        error is RestApiException &&
            (error.statusCode == 408 ||
                error.statusCode == 429 ||
                error.statusCode >= 500);
    debugPrint('REST sync failed: $error');
    _setStatus(isOffline ? SyncState.offline : SyncState.error);
  }

  void _setStatus(SyncState state, {DateTime? lastSynced}) {
    _status = SyncStatus(
      state: state,
      lastSynced: lastSynced ?? _status.lastSynced,
    );
    if (!_statusController.isClosed) _statusController.add(_status);
  }

  @override
  Future<void> syncNow() {
    if (_uid == null) throw StateError('Cannot sync before a user signs in');
    return _enqueueSync();
  }

  @override
  Future<void> stop() async {
    for (final subscription in _subscriptions) {
      await subscription.cancel();
    }
    _subscriptions.clear();
    _retryTimer?.cancel();
    _retryTimer = null;
    _uid = null;
    await _pendingSync;
    _setStatus(SyncState.idle);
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

  Future<List<Entity>> getEntities() async =>
      (await repository.getAll()).cast<Entity>();

  Map<String, Object?> toEntityMap(Entity entity) => toMap(entity as T);

  Future<void> saveMap(Map<String, Object?> map) =>
      repository.save(fromMap(map));
}

class _RemoteChange {
  const _RemoteChange({
    required this.entityType,
    required this.entityId,
    required this.operation,
    required this.payload,
    required this.revision,
  });

  final String entityType;
  final String entityId;
  final String operation;
  final Map<String, Object?> payload;
  final int revision;
}
