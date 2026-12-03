import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../data/in_memory_repository.dart';
import '../data/seed_data.dart';
import '../domain/models.dart';
import '../domain/repository.dart';
import '../features/auth/cubit/auth_cubit.dart';
import '../features/auth/screens/auth_gate.dart';
import 'app_shell.dart';
import 'shell_cubit.dart';
import 'theme/app_theme.dart';
import 'theme_cubit.dart';

class ProfferApp extends StatelessWidget {
  const ProfferApp({super.key, this.signedInAs});

  /// Starts already signed in as this phone number (used by tests). Null shows
  /// the sign-in screen first.
  final String? signedInAs;

  @override
  Widget build(BuildContext context) => MultiRepositoryProvider(
    // Releases swap these implementations only.
    providers: [
      RepositoryProvider<Repository<Contact>>(
        create: (_) => InMemoryRepository(SeedData.contacts),
      ),
      RepositoryProvider<Repository<FollowUp>>(
        create: (_) => InMemoryRepository(SeedData.followUps),
      ),
      RepositoryProvider<Repository<Project>>(
        create: (_) => InMemoryRepository(SeedData.projects),
      ),
      RepositoryProvider<Repository<Quote>>(
        create: (_) => InMemoryRepository(SeedData.quotes),
      ),
      RepositoryProvider<Repository<Payment>>(
        create: (_) => InMemoryRepository(SeedData.payments),
      ),
    ],
    child: MultiBlocProvider(
      providers: [
        BlocProvider(create: (_) => ShellCubit()),
        BlocProvider(create: (_) => ThemeCubit()),
        BlocProvider(create: (_) => AuthCubit(signedInAs: signedInAs)),
      ],
      child: BlocBuilder<ThemeCubit, ThemeMode>(
        builder: (context, themeMode) => MaterialApp(
          title: 'Proffer',
          debugShowCheckedModeBanner: false,
          theme: buildAppTheme(Brightness.light),
          darkTheme: buildAppTheme(Brightness.dark),
          themeMode: themeMode,
          home: const AuthGate(signedIn: AppShell()),
        ),
      ),
    ),
  );
}
