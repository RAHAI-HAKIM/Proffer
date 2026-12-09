enum SyncState { idle, syncing, offline, error }

class SyncStatus {
  const SyncStatus({required this.state, this.lastSynced});

  final SyncState state;
  final DateTime? lastSynced;
}

abstract interface class SyncService {
  Future<void> start(String uid);
  Future<void> stop();
  Stream<SyncStatus> get status;
  Future<void> syncNow();
}

class NoopSyncService implements SyncService {
  @override
  Stream<SyncStatus> get status =>
      Stream<SyncStatus>.value(const SyncStatus(state: SyncState.idle));

  @override
  Future<void> start(String uid) async {}

  @override
  Future<void> stop() async {}

  @override
  Future<void> syncNow() async {}
}
