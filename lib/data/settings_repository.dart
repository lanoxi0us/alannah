import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Persists user settings.
class SettingsRepository {
  SettingsRepository(this._prefs);

  static const String _themeKey = 'alannah.theme';
  static const String _hapticsKey = 'alannah.haptics';
  static const String _keepAwakeKey = 'alannah.keepAwake';
  static const String _scientificKey = 'alannah.scientific';

  final SharedPreferences _prefs;

  ThemeMode get themeMode => switch (_prefs.getString(_themeKey)) {
        'light' => ThemeMode.light,
        'system' => ThemeMode.system,
        _ => ThemeMode.dark,
      };

  Future<void> setThemeMode(ThemeMode mode) =>
      _prefs.setString(_themeKey, mode.name);

  bool get haptics => _prefs.getBool(_hapticsKey) ?? true;
  Future<void> setHaptics(bool value) => _prefs.setBool(_hapticsKey, value);

  bool get keepAwake => _prefs.getBool(_keepAwakeKey) ?? false;
  Future<void> setKeepAwake(bool value) =>
      _prefs.setBool(_keepAwakeKey, value);

  bool get scientificOpen => _prefs.getBool(_scientificKey) ?? false;
  Future<void> setScientificOpen(bool value) =>
      _prefs.setBool(_scientificKey, value);
}
