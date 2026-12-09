import 'package:flutter_test/flutter_test.dart';
import 'package:proffer/app/settings_store.dart';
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
}
