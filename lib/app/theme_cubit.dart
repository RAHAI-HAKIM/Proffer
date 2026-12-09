import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import 'settings_store.dart';

class ThemeCubit extends Cubit<ThemeMode> {
  ThemeCubit(this._settings) : super(_settings.themeMode);

  final SettingsStore _settings;

  Future<void> setMode(ThemeMode mode) async {
    await _settings.setThemeMode(mode);
    emit(mode);
  }
}
