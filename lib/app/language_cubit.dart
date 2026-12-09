import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import 'settings_store.dart';

class LanguageCubit extends Cubit<AppLanguage> {
  LanguageCubit(this._settings) : super(_settings.language) {
    _updateIntlLocale(state);
  }

  final SettingsStore _settings;

  Locale? get locale {
    final code = state.localeCode;
    return code == null ? null : Locale(code);
  }

  Future<void> setLanguage(AppLanguage language) async {
    await _settings.setLanguage(language);
    _updateIntlLocale(language);
    emit(language);
  }

  void _updateIntlLocale(AppLanguage language) {
    Intl.defaultLocale =
        language.localeCode ??
        WidgetsBinding.instance.platformDispatcher.locale.toString();
  }
}
