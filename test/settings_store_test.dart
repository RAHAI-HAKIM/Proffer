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

  test('reminder settings have safe defaults and persist', () async {
    SharedPreferences.setMockInitialValues({});
    final settings = await SharedPreferencesSettingsStore.load();

    expect(settings.reminderNotificationsEnabled, isTrue);
    expect(settings.reminderTimeMinutes, 9 * 60);

    await settings.setReminderNotificationsEnabled(false);
    await settings.setReminderTimeMinutes(18 * 60 + 30);

    final restored = await SharedPreferencesSettingsStore.load();
    expect(restored.reminderNotificationsEnabled, isFalse);
    expect(restored.reminderTimeMinutes, 18 * 60 + 30);
  });

  test('reminder time rejects values outside one day', () async {
    final settings = MemorySettingsStore();
    await expectLater(settings.setReminderTimeMinutes(-1), throwsArgumentError);
    await expectLater(
      settings.setReminderTimeMinutes(24 * 60),
      throwsArgumentError,
    );
    expect(settings.reminderTimeMinutes, 9 * 60);
  });

  test('invalid stored reminder time fails fast', () async {
    SharedPreferences.setMockInitialValues({'reminderTimeMinutes': 24 * 60});
    await expectLater(
      SharedPreferencesSettingsStore.load(),
      throwsArgumentError,
    );
  });
}
