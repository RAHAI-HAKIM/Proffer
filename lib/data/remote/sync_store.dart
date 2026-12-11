abstract interface class SyncStore {
  bool get isOffline;
  void beginSync();
  Future<Map<String, Object?>?> getUser(String uid);
  Future<void> saveUser(String uid, Map<String, Object?> data);
  Future<List<Map<String, Object?>>> getDocuments(
    String uid,
    String collection,
  );
  Future<void> saveDocument(
    String uid,
    String collection,
    String id,
    Map<String, Object?> data,
  );
  Future<void> deleteDocument(String uid, String collection, String id);
}

abstract interface class LiveSyncStore implements SyncStore {
  Stream<List<Map<String, Object?>>> watchDocuments(
    String uid,
    String collection,
  );
}

abstract interface class BatchSyncStore implements SyncStore {
  Future<void> saveDocumentsBatch(
    String uid,
    String collection,
    Map<String, Map<String, Object?>> documents,
  );
  Future<void> deleteDocumentsBatch(
    String uid,
    String collection,
    Iterable<String> ids,
  );
}
