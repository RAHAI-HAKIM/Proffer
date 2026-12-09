import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:proffer/app/settings_store.dart';
import 'package:proffer/app/theme_cubit.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('selected language is restored from shared preferences', () async {
    SharedPreferences.setMockInitialValues({});
    final settings = await SharedPreferencesSettingsStore.load();

    expect(settings.language, AppLanguage.system);
    await settings.setLanguage(AppLanguage.french);

    final restored = await SharedPreferencesSettingsStore.load();
    expect(restored.language, AppLanguage.french);
  });

  test('selected theme is restored from shared preferences', () async {
    SharedPreferences.setMockInitialValues({});
    final settings = await SharedPreferencesSettingsStore.load();

    expect(settings.themeMode, ThemeMode.system);
    await settings.setThemeMode(ThemeMode.light);

    final restored = await SharedPreferencesSettingsStore.load();
    expect(restored.themeMode, ThemeMode.light);
    expect(ThemeCubit(restored).state, ThemeMode.light);
  });
}
