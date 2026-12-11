import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../data/app_database.dart';
import '../data/app_repositories.dart';
import '../data/in_memory_repository.dart';
import '../data/remote/firestore_sync_service.dart';
import '../data/remote/firestore_sync_store.dart';
import '../data/seed_data.dart';
import '../domain/models.dart';
import '../features/auth/auth_service.dart';
import '../features/notifications/push_service.dart';
import '../data/remote/sync_service.dart';
import 'settings_store.dart';

class AppServices {
  const AppServices({
    required this.repositories,
    required this.auth,
    required this.sync,
    required this.push,
    required this.settings,
  });

  final AppRepositories repositories;
  final AuthService auth;
  final SyncService sync;
  final PushService push;
  final SettingsStore settings;

  factory AppServices.fake() {
    final repositories = AppRepositories(
      contacts: InMemoryRepository<Contact>(SeedData.contacts),
      followUps: InMemoryRepository<FollowUp>(SeedData.followUps),
      projects: InMemoryRepository<Project>(SeedData.projects),
      quotes: InMemoryRepository<Quote>(SeedData.quotes),
      payments: InMemoryRepository<Payment>(SeedData.payments),
    );
    return AppServices(
      repositories: repositories,
      auth: FakeAuthService(),
      sync: NoopSyncService(),
      push: NoopPushService(),
      settings: MemorySettingsStore(),
    );
  }

  static Future<AppServices> production() async {
    final database = await AppDatabase.open();
    final repositories = AppRepositories.sqlite(database);
    final settings = await SharedPreferencesSettingsStore.load();
    return AppServices(
      repositories: repositories,
      auth: FirebaseAuthService(FirebaseAuth.instance),
      sync: FirestoreSyncService(
        repositories: repositories,
        store: FirestoreSyncStore(
          firestore: FirebaseFirestore.instance,
          auth: FirebaseAuth.instance,
        ),
        readLastUid: () async => settings.lastSignedInUid,
        writeLastUid: settings.setLastSignedInUid,
      ),
      push: FcmPushService.firebase(),
      settings: settings,
    );
  }

  Future<void> clearLocalData() => repositories.clearAll();
}
