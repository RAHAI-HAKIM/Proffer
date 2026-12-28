import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:proffer/app/theme/app_theme.dart';
import 'package:proffer/data/remote/intake_link_service.dart';
import 'package:proffer/data/remote/sync_service.dart';
import 'package:proffer/domain/models.dart';
import 'package:proffer/domain/repository.dart';
import 'package:proffer/features/auth/auth_service.dart';
import 'package:proffer/features/auth/cubit/auth_cubit.dart';
import 'package:proffer/features/intake/screens/incoming_leads_screen.dart';
import 'package:proffer/l10n/app_localizations.dart';

class _OrderedSyncService implements SyncService {
  var synced = false;

  @override
  Stream<SyncStatus> get status =>
      Stream.value(const SyncStatus(state: SyncState.idle));

  @override
  Future<void> start(String uid) async {}

  @override
  Future<void> stop() async {}

  @override
  Future<void> syncNow() async {
    synced = true;
  }
}

class _ContactsRepository implements Repository<Contact> {
  _ContactsRepository(this.sync);

  final _OrderedSyncService sync;

  @override
  Stream<void> get changes => const Stream.empty();

  @override
  Future<void> delete(String id) async {}

  @override
  Future<Contact?> getById(String id) async => null;

  @override
  Future<List<Contact>> getAll() async {
    expect(sync.synced, isTrue);
    return [
      Contact(
        id: 'lead',
        type: ContactType.lead,
        name: 'Intake Lead',
        createdAt: DateTime(2026),
        updatedAt: DateTime(2026),
      ),
      Contact(
        id: 'client',
        type: ContactType.client,
        name: 'Existing Client',
        createdAt: DateTime(2026),
        updatedAt: DateTime(2026),
      ),
    ];
  }

  @override
  Future<void> save(Contact item) async {}
}

void main() {
  testWidgets('syncs before listing leads and excludes clients', (
    tester,
  ) async {
    final auth = FakeAuthService();
    await auth.signIn(email: 'test@example.com', password: 'password1');
    final authCubit = AuthCubit(auth);
    addTearDown(authCubit.close);
    final sync = _OrderedSyncService();
    final contacts = _ContactsRepository(sync);

    await tester.pumpWidget(
      MultiRepositoryProvider(
        providers: [
          RepositoryProvider<SyncService>.value(value: sync),
          RepositoryProvider<IntakeLinkService>.value(
            value: FakeIntakeLinkService(),
          ),
          RepositoryProvider<Repository<Contact>>.value(value: contacts),
        ],
        child: BlocProvider.value(
          value: authCubit,
          child: MaterialApp(
            theme: buildAppTheme(Brightness.light),
            localizationsDelegates: [
              AppLocalizations.delegate,
              ...GlobalMaterialLocalizations.delegates,
            ],
            supportedLocales: AppLocalizations.supportedLocales,
            home: const Scaffold(body: IncomingLeadsScreen()),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Intake Lead'), findsOneWidget);
    expect(find.text('Existing Client'), findsNothing);
    expect(find.text('Copy link'), findsOneWidget);
    expect(sync.synced, isTrue);
    expect(tester.takeException(), isNull);
  });
}
