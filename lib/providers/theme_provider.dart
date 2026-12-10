import 'package:material_ui/material_ui.dart';
import 'package:flutter/scheduler.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ThemeProvider extends ChangeNotifier {
  static const String _themeModeKey = 'theme_mode';

  // AUD-026: σταθερό wire format — οι τιμές του `ThemeMode.name` δεν είναι
  // εγγυημένο συμβόλαιο. Τα literals καλύπτουν και τα δεδομένα ≤ 2.4.11.
  static const String _systemModeValue = 'system';
  static const String _lightModeValue = 'light';
  static const String _darkModeValue = 'dark';

  static String _modeToStorage(ThemeMode mode) {
    switch (mode) {
      case ThemeMode.system:
        return _systemModeValue;
      case ThemeMode.light:
        return _lightModeValue;
      case ThemeMode.dark:
        return _darkModeValue;
    }
  }

  static ThemeMode _modeFromStorage(String? value) {
    switch (value) {
      case _lightModeValue:
        return ThemeMode.light;
      case _darkModeValue:
        return ThemeMode.dark;
      case _systemModeValue:
      default:
        return ThemeMode.system;
    }
  }

  ThemeMode _themeMode = ThemeMode.system;
  bool _isInitialized = false;

  ThemeMode get themeMode => _themeMode;
  bool get isInitialized => _isInitialized;

  Brightness get currentBrightness {
    if (_themeMode == ThemeMode.system) {
      return SchedulerBinding.instance.platformDispatcher.platformBrightness;
    }
    return _themeMode == ThemeMode.dark ? Brightness.dark : Brightness.light;
  }

  bool get isDarkMode => currentBrightness == Brightness.dark;
  bool get isLightMode => currentBrightness == Brightness.light;

  Future<void> initialize() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final savedMode = prefs.getString(_themeModeKey);

      if (savedMode != null) {
        _themeMode = _modeFromStorage(savedMode);
      }

      _isInitialized = true;
      notifyListeners();
    } catch (_) {
      _isInitialized = true;
      notifyListeners();
    }
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    if (_themeMode == mode) return;

    _themeMode = mode;
    notifyListeners();

    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_themeModeKey, _modeToStorage(mode));
    } catch (_) {}
  }

  Future<void> toggleTheme() async {
    if (_themeMode == ThemeMode.dark) {
      await setThemeMode(ThemeMode.light);
    } else {
      await setThemeMode(ThemeMode.dark);
    }
  }

  Future<void> setLightMode() => setThemeMode(ThemeMode.light);
  Future<void> setDarkMode() => setThemeMode(ThemeMode.dark);
  Future<void> setSystemMode() => setThemeMode(ThemeMode.system);
}
