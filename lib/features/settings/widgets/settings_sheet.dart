import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/language_cubit.dart';
import '../../../app/app_routes.dart';
import '../../../app/settings_store.dart';
import '../../../app/shell_cubit.dart';
import '../../../app/theme_cubit.dart';
import '../../../l10n/l10n.dart';
import '../../../shared/widgets/widgets.dart';
import '../../auth/cubit/auth_cubit.dart';
import '../../notifications/push_service.dart';
import 'push_debug_tile.dart';
import 'sync_status_tile.dart';

/// What the sheet asks for when it closes. The change is applied after the
/// sheet is gone, because a sheet keeps the colours it opened with.
sealed class _SettingsAction {
  const _SettingsAction();
}

class _SetTheme extends _SettingsAction {
  const _SetTheme(this.mode);

  final ThemeMode mode;
}

class _SignOut extends _SettingsAction {
  const _SignOut();
}

class _SetLanguage extends _SettingsAction {
  const _SetLanguage(this.language);

  final AppLanguage language;
}

class _OpenProjects extends _SettingsAction {
  const _OpenProjects();
}

/// The settings sheet: the theme, and the account when somebody is signed in.
/// Open it with the context of a navigator, such as a tab's, so the header
/// and the bottom bar stay visible.
Future<void> showSettingsSheet(BuildContext context) async {
  final theme = context.read<ThemeCubit>();
  final auth = context.read<AuthCubit>();
  final shell = context.read<ShellCubit>();
  final languageCubit = context.read<LanguageCubit>();

  final action = await showAppSheet<_SettingsAction>(
    context,
    title: context.l10n.settingsTitle,
    subtitle: context.l10n.settingsSubtitle,
    builder: (_) => _SettingsSheet(
      mode: theme.state,
      email: auth.state.user?.email,
      language: languageCubit.state,
    ),
  );

  if (!context.mounted) return;
  switch (action) {
    case _SetTheme(:final mode):
      await theme.setMode(mode);
    case _SetLanguage(:final language):
      await languageCubit.setLanguage(language);
    case _OpenProjects():
      await Navigator.of(context).pushNamed(AppRoutes.projects);
    case _SignOut():
      shell.go(AppTab.overview);
      await context.read<PushService>().stop();
      await auth.signOut();
    case null:
      break;
  }
}

class _SettingsSheet extends StatelessWidget {
  const _SettingsSheet({
    required this.mode,
    required this.email,
    required this.language,
  });

  final ThemeMode mode;
  final String? email;
  final AppLanguage language;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
    final l10n = context.l10n;
    final options = [
      (
        ThemeMode.system,
        AppIcons.smartphone,
        l10n.settingsSystemTheme,
        l10n.settingsFollowsPhone,
      ),
      (
        ThemeMode.light,
        AppIcons.sun,
        l10n.settingsLightTheme,
        l10n.settingsLightHint,
      ),
      (
        ThemeMode.dark,
        AppIcons.moon,
        l10n.settingsDarkTheme,
        l10n.settingsDarkHint,
      ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        FieldLabel(l10n.settingsAppearance),
        for (final (option, icon, title, hint) in options)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: AppCard(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              onTap: () => Navigator.of(context).pop(_SetTheme(option)),
              child: Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: option == mode
                          ? colors.accent
                          : colors.surfaceSoft,
                      borderRadius: BorderRadius.circular(AppRadius.button),
                    ),
                    child: AppIcon(
                      icon,
                      size: 20,
                      color: option == mode ? colors.onAccent : colors.text,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(title, style: textTheme.titleSmall),
                        Text(hint, style: textTheme.bodySmall),
                      ],
                    ),
                  ),
                  if (option == mode)
                    AppIcon(AppIcons.check, color: colors.success),
                ],
              ),
            ),
          ),
        const SizedBox(height: 8),
        AppCard(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          onTap: () => Navigator.of(context).pop(const _OpenProjects()),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: colors.surfaceSoft,
                  borderRadius: BorderRadius.circular(AppRadius.button),
                ),
                child: AppIcon(AppIcons.card, size: 20, color: colors.text),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(l10n.settingsProjects, style: textTheme.titleSmall),
                    Text(
                      l10n.settingsProjectsSubtitle,
                      style: textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              AppIcon(AppIcons.arrowRight, size: 20, color: colors.textMuted),
            ],
          ),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(child: FieldLabel(l10n.settingsLanguage)),
            DropdownButton<AppLanguage>(
              value: language,
              underline: const SizedBox.shrink(),
              items: [
                DropdownMenuItem(
                  value: AppLanguage.system,
                  child: Text(l10n.settingsSystemLanguage),
                ),
                DropdownMenuItem(
                  value: AppLanguage.english,
                  child: Text(l10n.settingsEnglish),
                ),
                DropdownMenuItem(
                  value: AppLanguage.french,
                  child: Text(l10n.settingsFrench),
                ),
              ],
              onChanged: (value) {
                if (value != null) {
                  Navigator.of(context).pop(_SetLanguage(value));
                }
              },
            ),
          ],
        ),
        if (email case final email?) ...[
          const SizedBox(height: 8),
          FieldLabel(l10n.settingsAccount),
          AppCard(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: colors.surfaceSoft,
                    borderRadius: BorderRadius.circular(AppRadius.button),
                  ),
                  child: AppIcon(AppIcons.users, size: 20, color: colors.text),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(l10n.settingsSignedIn, style: textTheme.bodySmall),
                      Text(
                        email,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.titleSmall,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: SecondaryButton(
              label: l10n.settingsSignOut,
              icon: AppIcons.logout,
              onPressed: () => Navigator.of(context).pop(const _SignOut()),
            ),
          ),
        ],
        if (email != null) ...[
          const SizedBox(height: 8),
          const SyncStatusTile(),
          const SizedBox(height: 8),
          const PushDebugTile(),
        ],
      ],
    );
  }
}
