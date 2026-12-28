import 'package:firebase_auth/firebase_auth.dart';

import '../data/app_database.dart';
import '../data/app_repositories.dart';
import '../data/in_memory_repository.dart';
import '../data/remote/intake_link_service.dart';
import '../data/remote/rest_api_client.dart';
import '../data/remote/rest_sync_service.dart';
import '../data/remote/rest_token_store.dart';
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
    required this.intakeLinks,
    required this.settings,
  });

  final AppRepositories repositories;
  final AuthService auth;
  final SyncService sync;
  final PushService push;
  final IntakeLinkService intakeLinks;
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
      intakeLinks: FakeIntakeLinkService(),
      settings: MemorySettingsStore(),
    );
  }

  static Future<AppServices> production() async {
    final database = await AppDatabase.open();
    final repositories = AppRepositories.sqlite(database);
    final outbox = repositories.syncOutbox!;
    final settings = await SharedPreferencesSettingsStore.load();
    final api = RestApiClient(
      baseUri: defaultProfferApiUri,
      tokens: FirebaseIdTokenProvider(FirebaseAuth.instance),
    );
    return AppServices(
      repositories: repositories,
      auth: FirebaseAuthService(FirebaseAuth.instance),
      sync: RestSyncService(
        repositories: repositories,
        outbox: outbox,
        api: api,
        readLastUid: () async => settings.lastSignedInUid,
        writeLastUid: settings.setLastSignedInUid,
      ),
      push: FcmPushService.firebase(
        tokens: RestTokenStore(api: api, deviceId: () => outbox.deviceId),
      ),
      intakeLinks: RestIntakeLinkService(
        api: api,
        tokens: SqliteIntakeLinkTokenStore(database),
      ),
      settings: settings,
    );
  }

  Future<void> clearLocalData() async {
    await repositories.clearEntities();
    final uid = settings.lastSignedInUid;
    if (uid != null) await repositories.syncOutbox?.resetUserProgress(uid);
  }
}
