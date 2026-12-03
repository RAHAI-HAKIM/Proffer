import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/shell_cubit.dart';
import '../../../app/theme_cubit.dart';
import '../../../shared/widgets/widgets.dart';
import '../../auth/cubit/auth_cubit.dart';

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

/// The settings sheet: the theme, and the account when somebody is signed in.
/// Open it with the context of a navigator, such as a tab's, so the header
/// and the bottom bar stay visible.
Future<void> showSettingsSheet(BuildContext context) async {
  final theme = context.read<ThemeCubit>();
  final auth = context.read<AuthCubit>();
  final shell = context.read<ShellCubit>();

  final action = await showAppSheet<_SettingsAction>(
    context,
    title: 'Settings',
    subtitle: 'Appearance and account',
    builder: (_) => _SettingsSheet(mode: theme.state, phone: auth.state.phone),
  );

  switch (action) {
    case _SetTheme(:final mode):
      theme.setMode(mode);
    case _SignOut():
      shell.go(AppTab.overview);
      auth.signOut();
    case null:
      break;
  }
}

class _SettingsSheet extends StatelessWidget {
  const _SettingsSheet({required this.mode, required this.phone});

  final ThemeMode mode;
  final String? phone;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
    const options = [
      (
        ThemeMode.system,
        AppIcons.smartphone,
        'System default',
        'Follows your phone',
      ),
      (ThemeMode.light, AppIcons.sun, 'Light', 'Bright and clean'),
      (ThemeMode.dark, AppIcons.moon, 'Dark', 'Easy on the eyes at night'),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const FieldLabel('Appearance'),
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
        if (phone case final phone?) ...[
          const SizedBox(height: 8),
          const FieldLabel('Account'),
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
                  child: AppIcon(AppIcons.phone, size: 20, color: colors.text),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Signed in', style: textTheme.bodySmall),
                      Text(
                        phone,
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
              label: 'Sign out',
              icon: AppIcons.logout,
              onPressed: () => Navigator.of(context).pop(const _SignOut()),
            ),
          ),
        ],
      ],
    );
  }
}
