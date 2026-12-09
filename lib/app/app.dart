import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../domain/models.dart';
import '../domain/repository.dart';
import '../features/auth/auth_service.dart';
import '../features/auth/cubit/auth_cubit.dart';
import '../features/auth/screens/auth_gate.dart';
import '../features/notifications/push_service.dart';
import '../data/remote/sync_service.dart';
import '../data/app_repositories.dart';
import '../l10n/app_localizations.dart';
import 'app_services.dart';
import 'app_shell.dart';
import 'language_cubit.dart';
import 'settings_store.dart';
import 'shell_cubit.dart';
import 'theme/app_theme.dart';
import 'theme_cubit.dart';

class ProfferApp extends StatelessWidget {
  const ProfferApp({super.key, this.services, this.signedInAs});

  final AppServices? services;

  /// Starts already signed in as this phone number (used by tests). Null shows
  /// the sign-in screen first.
  final String? signedInAs;

  @override
  Widget build(BuildContext context) {
    final appServices = services ?? AppServices.fake();
    return MultiRepositoryProvider(
      providers: [
        RepositoryProvider<AppServices>.value(value: appServices),
        RepositoryProvider<AppRepositories>.value(
          value: appServices.repositories,
        ),
        RepositoryProvider<AuthService>.value(value: appServices.auth),
        RepositoryProvider<SyncService>.value(value: appServices.sync),
        RepositoryProvider<PushService>.value(value: appServices.push),
        RepositoryProvider<SettingsStore>.value(value: appServices.settings),
        RepositoryProvider<Repository<Contact>>.value(
          value: appServices.repositories.contacts,
        ),
        RepositoryProvider<Repository<FollowUp>>.value(
          value: appServices.repositories.followUps,
        ),
        RepositoryProvider<Repository<Project>>.value(
          value: appServices.repositories.projects,
        ),
        RepositoryProvider<Repository<Quote>>.value(
          value: appServices.repositories.quotes,
        ),
        RepositoryProvider<Repository<Payment>>.value(
          value: appServices.repositories.payments,
        ),
      ],
      child: MultiBlocProvider(
        providers: [
          BlocProvider(create: (_) => ShellCubit()),
          BlocProvider(create: (_) => ThemeCubit(appServices.settings)),
          BlocProvider(create: (_) => LanguageCubit(appServices.settings)),
          BlocProvider(create: (_) => AuthCubit(signedInAs: signedInAs)),
        ],
        child: BlocBuilder<ThemeCubit, ThemeMode>(
          builder: (context, themeMode) =>
              BlocBuilder<LanguageCubit, AppLanguage>(
                builder: (context, _) => MaterialApp(
                  title: 'Proffer',
                  debugShowCheckedModeBanner: false,
                  locale: context.read<LanguageCubit>().locale,
                  localizationsDelegates: [
                    AppLocalizations.delegate,
                    ...GlobalMaterialLocalizations.delegates,
                  ],
                  supportedLocales: AppLocalizations.supportedLocales,
                  theme: buildAppTheme(Brightness.light),
                  darkTheme: buildAppTheme(Brightness.dark),
                  themeMode: themeMode,
                  home: const AuthGate(signedIn: AppShell()),
                ),
              ),
        ),
      ),
    );
  }
}
