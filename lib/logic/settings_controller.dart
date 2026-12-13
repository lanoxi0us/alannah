import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../data/settings_repository.dart';

/// Theme, haptics, keep-awake and scientific-panel state, all persisted.
class SettingsController extends ChangeNotifier {
  SettingsController(this._repo)
      : _themeMode = _repo.themeMode,
        _haptics = _repo.haptics,
        _keepAwake = _repo.keepAwake,
        _scientificOpen = _repo.scientificOpen {
    if (_keepAwake) _applyKeepAwake(true);
  }

  static const MethodChannel _screenChannel =
      MethodChannel('com.alan.alannah/screen');

  final SettingsRepository _repo;
  ThemeMode _themeMode;
  bool _haptics;
  bool _keepAwake;
  bool _scientificOpen;

  ThemeMode get themeMode => _themeMode;
  bool get haptics => _haptics;
  bool get keepAwake => _keepAwake;
  bool get scientificOpen => _scientificOpen;

  void setThemeMode(ThemeMode mode) {
    if (mode == _themeMode) return;
    _themeMode = mode;
    notifyListeners();
    _repo.setThemeMode(mode);
  }

  /// Flips between explicit dark and light based on what is showing now.
  void toggleTheme(Brightness current) => setThemeMode(
      current == Brightness.dark ? ThemeMode.light : ThemeMode.dark);

  void setHaptics(bool value) {
    _haptics = value;
    notifyListeners();
    _repo.setHaptics(value);
  }

  void setKeepAwake(bool value) {
    _keepAwake = value;
    notifyListeners();
    _repo.setKeepAwake(value);
    _applyKeepAwake(value);
  }

  void toggleScientific() {
    _scientificOpen = !_scientificOpen;
    notifyListeners();
    _repo.setScientificOpen(_scientificOpen);
  }

  Future<void> _applyKeepAwake(bool enabled) async {
    try {
      await _screenChannel
          .invokeMethod<void>('setKeepAwake', {'enabled': enabled});
    } on MissingPluginException {
      // Not available on this platform (e.g. tests); silently skip.
    } on PlatformException {
      // Ignore: keeping the screen awake is a convenience, not a requirement.
    }
  }
}
