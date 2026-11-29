import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../data/in_memory_repository.dart';
import '../data/seed_data.dart';
import '../domain/models.dart';
import '../domain/repository.dart';
import 'app_shell.dart';
import 'shell_cubit.dart';
import 'theme/app_theme.dart';

class ProfferApp extends StatelessWidget {
  const ProfferApp({super.key});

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
    child: BlocProvider(
      create: (_) => ShellCubit(),
      child: MaterialApp(
        title: 'Proffer',
        debugShowCheckedModeBanner: false,
        theme: buildAppTheme(Brightness.light),
        darkTheme: buildAppTheme(Brightness.dark),
        themeMode: ThemeMode.system,
        home: const AppShell(),
      ),
    ),
  );
}
