import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'sync_store.dart';

class FirestoreSyncStore implements LiveSyncStore, BatchSyncStore {
  FirestoreSyncStore({required this.firestore, required this.auth});

  final FirebaseFirestore firestore;
  final FirebaseAuth auth;
  bool _isOffline = false;

  @override
  bool get isOffline => _isOffline;

  @override
  void beginSync() => _isOffline = false;

  DocumentReference<Map<String, dynamic>> _userDocument(String uid) =>
      firestore.collection('users').doc(uid);

  CollectionReference<Map<String, dynamic>> _collection(
    String uid,
    String collection,
  ) => _userDocument(uid).collection(collection);

  @override
  Future<Map<String, Object?>?> getUser(String uid) async {
    return _run(() async {
      final snapshot = await _userDocument(uid).get();
      _isOffline = _isOffline || snapshot.metadata.isFromCache;
      return snapshot.data();
    });
  }

  @override
  Future<void> saveUser(String uid, Map<String, Object?> data) async {
    final user = auth.currentUser;
    if (user == null || user.uid != uid) {
      throw StateError(
        'Cannot sync a user without a matching Firebase session',
      );
    }
    await _run(() async {
      final existing = await _userDocument(uid).get();
      _isOffline = _isOffline || existing.metadata.isFromCache;
      await _userDocument(uid).set({
        'email': user.email,
        'name': user.displayName,
        if (existing.data()?['createdAt'] == null)
          'createdAt': FieldValue.serverTimestamp(),
        ...data,
      }, SetOptions(merge: true));
    });
  }

  @override
  Future<List<Map<String, Object?>>> getDocuments(
    String uid,
    String collection,
  ) async {
    return _run(() async {
      final snapshot = await _collection(uid, collection).get(
        const GetOptions(source: Source.server),
      );
      _isOffline = _isOffline || snapshot.metadata.isFromCache;
      return [
        for (final document in snapshot.docs)
          _document(document.id, document.data()),
      ];
    });
  }

  @override
  Stream<List<Map<String, Object?>>> watchDocuments(
    String uid,
    String collection,
  ) => _collection(uid, collection).snapshots().map(
    (snapshot) => [
      for (final document in snapshot.docs)
        _document(document.id, document.data()),
    ],
  );

  Map<String, Object?> _document(
    String id,
    Map<String, dynamic> data,
  ) => {
    ...data,
    'id': id,
    if (data['updatedAt'] is Timestamp)
      'updatedAt':
          (data['updatedAt']! as Timestamp).toDate().toIso8601String(),
  };

  @override
  Future<void> saveDocument(
    String uid,
    String collection,
    String id,
    Map<String, Object?> data,
  ) => _run(
    () => _collection(uid, collection).doc(id).set({
      ...data,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true)),
  );

  @override
  Future<void> deleteDocument(String uid, String collection, String id) =>
      _run(
        () => _collection(uid, collection).doc(id).set({
          'id': id,
          'deleted': true,
          'deletedAt': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true)),
      );

  @override
  Future<void> saveDocumentsBatch(
    String uid,
    String collection,
    Map<String, Map<String, Object?>> documents,
  ) async {
    for (var start = 0; start < documents.length; start += 500) {
      final batch = firestore.batch();
      for (final entry
          in documents.entries.skip(start).take(500)) {
        batch.set(
          _collection(uid, collection).doc(entry.key),
          {...entry.value, 'updatedAt': FieldValue.serverTimestamp()},
          SetOptions(merge: true),
        );
      }
      await _run(batch.commit);
    }
  }

  @override
  Future<void> deleteDocumentsBatch(
    String uid,
    String collection,
    Iterable<String> ids,
  ) async {
    final list = ids.toList(growable: false);
    for (var start = 0; start < list.length; start += 500) {
      final batch = firestore.batch();
      for (final id in list.skip(start).take(500)) {
        batch.set(
          _collection(uid, collection).doc(id),
          {
            'id': id,
            'deleted': true,
            'deletedAt': FieldValue.serverTimestamp(),
            'updatedAt': FieldValue.serverTimestamp(),
          },
          SetOptions(merge: true),
        );
      }
      await _run(batch.commit);
    }
  }

  Future<T> _run<T>(Future<T> Function() action) async {
    try {
      return await action();
    } on FirebaseException catch (error) {
      if (error.code == 'unavailable' ||
          error.code == 'network-request-failed' ||
          error.code == 'deadline-exceeded') {
        _isOffline = true;
      }
      rethrow;
    }
  }
}
