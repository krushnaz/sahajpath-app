import 'package:equatable/equatable.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shared_preferences/shared_preferences.dart';

class SettingsState extends Equatable {
  const SettingsState({this.themeMode = ThemeMode.system, this.locale});

  final ThemeMode themeMode;

  /// Null follows the device language.
  final Locale? locale;

  @override
  List<Object?> get props => [themeMode, locale];
}

/// Appearance and language preferences, persisted on the device.
class SettingsCubit extends Cubit<SettingsState> {
  SettingsCubit(this._prefs) : super(_read(_prefs));

  final SharedPreferences _prefs;

  static const _themeKey = 'sp_theme_mode';
  static const _localeKey = 'sp_locale';
  static const supportedLanguageCodes = ['en', 'hi', 'mr'];

  static SettingsState _read(SharedPreferences prefs) {
    final theme =
        ThemeMode.values.asNameMap()[prefs.getString(_themeKey)] ??
        ThemeMode.system;
    final code = prefs.getString(_localeKey);
    return SettingsState(
      themeMode: theme,
      locale: supportedLanguageCodes.contains(code) ? Locale(code!) : null,
    );
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    emit(SettingsState(themeMode: mode, locale: state.locale));
    await _prefs.setString(_themeKey, mode.name);
  }

  Future<void> setLocale(Locale? locale) async {
    emit(SettingsState(themeMode: state.themeMode, locale: locale));
    if (locale == null) {
      await _prefs.remove(_localeKey);
    } else {
      await _prefs.setString(_localeKey, locale.languageCode);
    }
  }
}
