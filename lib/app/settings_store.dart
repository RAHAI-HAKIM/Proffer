import 'package:shared_preferences/shared_preferences.dart';
import 'package:material_ui/material_ui.dart';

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
  ThemeMode get themeMode;
  Future<void> setThemeMode(ThemeMode mode);
  bool get reminderNotificationsEnabled;
  Future<void> setReminderNotificationsEnabled(bool enabled);
  int get reminderTimeMinutes;
  Future<void> setReminderTimeMinutes(int minutes);
  String? get lastSignedInUid;
  Future<void> setLastSignedInUid(String? uid);
}

class MemorySettingsStore implements SettingsStore {
  MemorySettingsStore()
    : _language = AppLanguage.system,
      _themeMode = ThemeMode.system,
      _reminderNotificationsEnabled = true,
      _reminderTimeMinutes = 9 * 60,
      _lastSignedInUid = null;

  AppLanguage _language;
  ThemeMode _themeMode;
  bool _reminderNotificationsEnabled;
  int _reminderTimeMinutes;
  String? _lastSignedInUid;

  @override
  AppLanguage get language => _language;

  @override
  Future<void> setLanguage(AppLanguage language) async {
    _language = language;
  }

  @override
  ThemeMode get themeMode => _themeMode;

  @override
  Future<void> setThemeMode(ThemeMode mode) async {
    _themeMode = mode;
  }

  @override
  bool get reminderNotificationsEnabled => _reminderNotificationsEnabled;

  @override
  Future<void> setReminderNotificationsEnabled(bool enabled) async {
    _reminderNotificationsEnabled = enabled;
  }

  @override
  int get reminderTimeMinutes => _reminderTimeMinutes;

  @override
  Future<void> setReminderTimeMinutes(int minutes) async {
    _validateReminderTime(minutes);
    _reminderTimeMinutes = minutes;
  }

  @override
  String? get lastSignedInUid => _lastSignedInUid;

  @override
  Future<void> setLastSignedInUid(String? uid) async {
    _lastSignedInUid = uid;
  }
}

class SharedPreferencesSettingsStore implements SettingsStore {
  SharedPreferencesSettingsStore(
    this._preferences,
    this._language,
    this._themeMode,
    this._reminderNotificationsEnabled,
    this._reminderTimeMinutes,
    this._lastSignedInUid,
  );

  static const _languageKey = 'language';
  static const _themeModeKey = 'themeMode';
  static const _reminderNotificationsEnabledKey =
      'reminderNotificationsEnabled';
  static const _reminderTimeMinutesKey = 'reminderTimeMinutes';
  static const _lastSignedInUidKey = 'lastSignedInUid';
  final SharedPreferences _preferences;
  AppLanguage _language;
  ThemeMode _themeMode;
  bool _reminderNotificationsEnabled;
  int _reminderTimeMinutes;
  String? _lastSignedInUid;

  static Future<SharedPreferencesSettingsStore> load() async {
    final preferences = await SharedPreferences.getInstance();
    final storedLanguage = preferences.getString(_languageKey);
    final language = storedLanguage == null
        ? AppLanguage.system
        : AppLanguage.values.byName(storedLanguage);
    final storedThemeMode = preferences.getString(_themeModeKey);
    final themeMode = storedThemeMode == null
        ? ThemeMode.system
        : ThemeMode.values.byName(storedThemeMode);
    final reminderNotificationsEnabled =
        preferences.getBool(_reminderNotificationsEnabledKey) ?? true;
    final reminderTimeMinutes =
        preferences.getInt(_reminderTimeMinutesKey) ?? 9 * 60;
    _validateReminderTime(reminderTimeMinutes);
    final lastSignedInUid = preferences.getString(_lastSignedInUidKey);
    return SharedPreferencesSettingsStore(
      preferences,
      language,
      themeMode,
      reminderNotificationsEnabled,
      reminderTimeMinutes,
      lastSignedInUid,
    );
  }

  @override
  AppLanguage get language => _language;

  @override
  Future<void> setLanguage(AppLanguage language) async {
    final saved = await _preferences.setString(_languageKey, language.name);
    if (!saved) throw StateError('Could not save the selected language');
    _language = language;
  }

  @override
  ThemeMode get themeMode => _themeMode;

  @override
  Future<void> setThemeMode(ThemeMode mode) async {
    final saved = await _preferences.setString(_themeModeKey, mode.name);
    if (!saved) throw StateError('Could not save the selected theme');
    _themeMode = mode;
  }

  @override
  bool get reminderNotificationsEnabled => _reminderNotificationsEnabled;

  @override
  Future<void> setReminderNotificationsEnabled(bool enabled) async {
    final saved = await _preferences.setBool(
      _reminderNotificationsEnabledKey,
      enabled,
    );
    if (!saved) {
      throw StateError('Could not save the reminder notification setting');
    }
    _reminderNotificationsEnabled = enabled;
  }

  @override
  int get reminderTimeMinutes => _reminderTimeMinutes;

  @override
  Future<void> setReminderTimeMinutes(int minutes) async {
    _validateReminderTime(minutes);
    final saved = await _preferences.setInt(_reminderTimeMinutesKey, minutes);
    if (!saved) throw StateError('Could not save the reminder time');
    _reminderTimeMinutes = minutes;
  }

  @override
  String? get lastSignedInUid => _lastSignedInUid;

  @override
  Future<void> setLastSignedInUid(String? uid) async {
    final saved = uid == null
        ? await _preferences.remove(_lastSignedInUidKey)
        : await _preferences.setString(_lastSignedInUidKey, uid);
    if (!saved) throw StateError('Could not save the signed-in account');
    _lastSignedInUid = uid;
  }
}

void _validateReminderTime(int minutes) {
  if (minutes < 0 || minutes >= 24 * 60) {
    throw ArgumentError.value(minutes, 'minutes', 'Must be within one day');
  }
}
