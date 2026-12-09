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
