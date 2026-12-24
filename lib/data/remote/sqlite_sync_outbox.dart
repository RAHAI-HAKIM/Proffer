import 'dart:convert';
import 'dart:math';

import 'package:sqflite/sqflite.dart';

import '../app_database.dart';

class SyncMutation {
  const SyncMutation({
    required this.mutationId,
    required this.entityType,
    required this.entityId,
    required this.operation,
    required this.payload,
    required this.baseRevision,
    required this.clientUpdatedAt,
    required this.sourceDeviceId,
  });

  final String mutationId;
  final String entityType;
  final String entityId;
  final String operation;
  final Map<String, Object?> payload;
  final int baseRevision;
  final String clientUpdatedAt;
  final String sourceDeviceId;

  factory SyncMutation.fromRow(Map<String, Object?> row) => SyncMutation(
    mutationId: row['mutation_id']! as String,
    entityType: row['entity_type']! as String,
    entityId: row['entity_id']! as String,
    operation: row['operation']! as String,
    payload: Map<String, Object?>.from(
      jsonDecode(row['payload']! as String) as Map,
    ),
    baseRevision: row['base_revision']! as int,
    clientUpdatedAt: row['client_updated_at']! as String,
    sourceDeviceId: row['source_device_id']! as String,
  );

  Map<String, Object?> toJson() => {
    'mutationId': mutationId,
    'entityType': entityType,
    'entityId': entityId,
    'operation': operation,
    'payload': payload,
    'baseRevision': baseRevision,
    'clientUpdatedAt': clientUpdatedAt,
    'sourceDeviceId': sourceDeviceId,
  };
}

class InitialSyncRecord {
  const InitialSyncRecord({
    required this.entityType,
    required this.entityId,
    required this.payload,
  });

  final String entityType;
  final String entityId;
  final Map<String, Object?> payload;
}

class SqliteSyncOutbox {
  SqliteSyncOutbox(this.database);

  final AppDatabase database;
  final Map<String, int> _suppressedEntities = {};
  String? _activeUid;

  Future<String> get deviceId async => database.database.transaction(_deviceId);

  Future<void> activate(String uid) async {
    if (uid.isEmpty) throw ArgumentError.value(uid, 'uid', 'Must not be empty');
    _activeUid = uid;
    await database.database.update('sync_outbox', {
      'uid': uid,
    }, where: 'uid IS NULL');
  }

  Future<void> enqueue(
    DatabaseExecutor executor, {
    required String entityType,
    required String entityId,
    required String operation,
    required Map<String, Object?> payload,
  }) async {
    if (_suppressedEntities.containsKey(_entityKey(entityType, entityId))) {
      return;
    }
    final deviceId = await _deviceId(executor);
    final rows = _activeUid == null
        ? const <Map<String, Object?>>[]
        : await executor.query(
            'sync_revisions',
            columns: ['revision'],
            where: 'uid = ? AND entity_type = ? AND entity_id = ?',
            whereArgs: [_activeUid, entityType, entityId],
            limit: 1,
          );
    await executor.insert('sync_outbox', {
      'mutation_id': '${deviceId}_${_newRandomId()}',
      'uid': _activeUid,
      'entity_type': entityType,
      'entity_id': entityId,
      'operation': operation,
      'payload': jsonEncode(payload),
      'base_revision': rows.isEmpty ? 0 : rows.single['revision']! as int,
      'client_updated_at': DateTime.now().toUtc().toIso8601String(),
      'source_device_id': deviceId,
      'attempt_count': 0,
      'last_error': null,
      'created_at': DateTime.now().toUtc().toIso8601String(),
    });
  }

  Future<void> initializeWithLocalData(
    String uid,
    Iterable<InitialSyncRecord> localOnlyRecords,
  ) async {
    if (_activeUid != uid) {
      throw StateError('Cannot initialize sync data for an inactive account');
    }
    await database.database.transaction((transaction) async {
      final key = _initializedKey(uid);
      final initialized = await _readState(transaction, key);
      if (initialized == 'true') return;
      for (final record in localOnlyRecords) {
        await enqueue(
          transaction,
          entityType: record.entityType,
          entityId: record.entityId,
          operation: 'upsert',
          payload: record.payload,
        );
      }
      await _writeState(transaction, key, 'true');
    });
  }

  Future<bool> isInitialized(String uid) async =>
      await _readState(database.database, _initializedKey(uid)) == 'true';

  Future<List<SyncMutation>> getPending({String? uid}) async {
    final selectedUid = uid ?? _activeUid;
    final rows = await database.database.query(
      'sync_outbox',
      where: selectedUid == null ? 'uid IS NULL' : 'uid = ?',
      whereArgs: selectedUid == null ? null : [selectedUid],
      orderBy: 'rowid',
    );
    return rows.map(SyncMutation.fromRow).toList(growable: false);
  }

  Future<Set<String>> pendingEntityKeys({String? uid}) async {
    final selectedUid = uid ?? _activeUid;
    final rows = await database.database.query(
      'sync_outbox',
      columns: ['entity_type', 'entity_id'],
      where: selectedUid == null ? 'uid IS NULL' : 'uid = ?',
      whereArgs: selectedUid == null ? null : [selectedUid],
    );
    return {
      for (final row in rows) '${row['entity_type']}:${row['entity_id']}',
    };
  }

  Future<int> remoteRevision(String uid) async =>
      int.tryParse(
        await _readState(database.database, _remoteRevisionKey(uid)) ?? '',
      ) ??
      0;

  Future<int> entityRevision(
    String uid,
    String entityType,
    String entityId,
  ) async {
    final rows = await database.database.query(
      'sync_revisions',
      columns: ['revision'],
      where: 'uid = ? AND entity_type = ? AND entity_id = ?',
      whereArgs: [uid, entityType, entityId],
      limit: 1,
    );
    return rows.isEmpty ? 0 : rows.single['revision']! as int;
  }

  Future<void> acknowledge({
    required String uid,
    required Iterable<String> mutationIds,
    required Map<String, int> entityRevisions,
  }) async {
    final ids = mutationIds.toList(growable: false);
    await database.database.transaction((transaction) async {
      if (ids.isNotEmpty) {
        final placeholders = List.filled(ids.length, '?').join(',');
        await transaction.delete(
          'sync_outbox',
          where: 'uid = ? AND mutation_id IN ($placeholders)',
          whereArgs: [uid, ...ids],
        );
      }
      for (final entry in entityRevisions.entries) {
        final separator = entry.key.indexOf(':');
        if (separator <= 0) {
          throw FormatException('Invalid entity revision key: ${entry.key}');
        }
        await transaction.insert('sync_revisions', {
          'uid': uid,
          'entity_type': entry.key.substring(0, separator),
          'entity_id': entry.key.substring(separator + 1),
          'revision': entry.value,
        }, conflictAlgorithm: ConflictAlgorithm.replace);
      }
    });
  }

  Future<void> storeRemoteRevision(String uid, int revision) async =>
      _writeState(database.database, _remoteRevisionKey(uid), '$revision');

  Future<void> saveEntityRevision(
    String uid,
    String entityType,
    String entityId,
    int revision,
  ) async {
    await database.database.insert('sync_revisions', {
      'uid': uid,
      'entity_type': entityType,
      'entity_id': entityId,
      'revision': revision,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<void> recordFailure(
    String uid,
    Iterable<String> mutationIds,
    Object error,
  ) async {
    final ids = mutationIds.toList(growable: false);
    if (ids.isEmpty) return;
    final placeholders = List.filled(ids.length, '?').join(',');
    await database.database.rawUpdate(
      'UPDATE sync_outbox SET attempt_count = attempt_count + 1, last_error = ? '
      'WHERE uid = ? AND mutation_id IN ($placeholders)',
      [error.toString(), uid, ...ids],
    );
  }

  Future<void> resetUserProgress(String uid) async {
    await database.database.transaction((transaction) async {
      await transaction.delete(
        'sync_revisions',
        where: 'uid = ?',
        whereArgs: [uid],
      );
      await transaction.delete(
        'sync_state',
        where: 'key IN (?, ?)',
        whereArgs: [_initializedKey(uid), _remoteRevisionKey(uid)],
      );
    });
  }

  Future<T> withoutEnqueue<T>(
    String entityType,
    String entityId,
    Future<T> Function() action,
  ) async {
    final key = _entityKey(entityType, entityId);
    _suppressedEntities.update(key, (count) => count + 1, ifAbsent: () => 1);
    try {
      return await action();
    } finally {
      final count = _suppressedEntities[key]!;
      if (count == 1) {
        _suppressedEntities.remove(key);
      } else {
        _suppressedEntities[key] = count - 1;
      }
    }
  }

  Future<String> _deviceId(DatabaseExecutor executor) async {
    final rows = await executor.query(
      'device_identity',
      columns: ['device_id'],
      where: 'id = 1',
      limit: 1,
    );
    if (rows.isNotEmpty) return rows.single['device_id']! as String;
    final id = _newRandomId();
    await executor.insert('device_identity', {
      'id': 1,
      'device_id': id,
    }, conflictAlgorithm: ConflictAlgorithm.ignore);
    final stored = await executor.query(
      'device_identity',
      columns: ['device_id'],
      where: 'id = 1',
      limit: 1,
    );
    return stored.single['device_id']! as String;
  }

  static String _initializedKey(String uid) => 'initialized:$uid';
  static String _remoteRevisionKey(String uid) => 'remote_revision:$uid';

  static Future<String?> _readState(
    DatabaseExecutor executor,
    String key,
  ) async {
    final rows = await executor.query(
      'sync_state',
      columns: ['value'],
      where: 'key = ?',
      whereArgs: [key],
      limit: 1,
    );
    return rows.isEmpty ? null : rows.single['value']! as String;
  }

  static Future<void> _writeState(
    DatabaseExecutor executor,
    String key,
    String value,
  ) async {
    await executor.insert('sync_state', {
      'key': key,
      'value': value,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  static String _newRandomId() {
    final random = Random.secure();
    final bytes = List<int>.generate(24, (_) => random.nextInt(256));
    return base64Url.encode(bytes).replaceAll('=', '');
  }

  static String _entityKey(String entityType, String entityId) =>
      '$entityType:$entityId';
}
