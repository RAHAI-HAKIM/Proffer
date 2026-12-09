import 'package:shared_preferences/shared_preferences.dart';

enum AppLanguage {
  system,
  english,
  french;

  String? get localeCode => switch (this) {
    system => null,
    english => 'en',
    french => 'fr',
  };
}

abstract interface class SettingsStore {
  AppLanguage get language;
  Future<void> setLanguage(AppLanguage language);
}

class MemorySettingsStore implements SettingsStore {
  MemorySettingsStore() : _language = AppLanguage.system;

  AppLanguage _language;

  @override
  AppLanguage get language => _language;

  @override
  Future<void> setLanguage(AppLanguage language) async {
    _language = language;
  }
}

class SharedPreferencesSettingsStore implements SettingsStore {
  SharedPreferencesSettingsStore(this._preferences, this._language);

  static const _languageKey = 'language';
  final SharedPreferences _preferences;
  AppLanguage _language;

  static Future<SharedPreferencesSettingsStore> load() async {
    final preferences = await SharedPreferences.getInstance();
    final storedLanguage = preferences.getString(_languageKey);
    final language = storedLanguage == null
        ? AppLanguage.system
        : AppLanguage.values.byName(storedLanguage);
    return SharedPreferencesSettingsStore(preferences, language);
  }

  @override
  AppLanguage get language => _language;

  @override
  Future<void> setLanguage(AppLanguage language) async {
    final saved = await _preferences.setString(_languageKey, language.name);
    if (!saved) throw StateError('Could not save the selected language');
    _language = language;
  }
}
