import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Manages the user's light/dark theme and text scale preferences, persisting them across sessions.
class ThemeService extends ChangeNotifier {
  static final ThemeService _instance = ThemeService._internal();
  factory ThemeService() => _instance;
  ThemeService._internal();

  static const String _prefsKey = 'sp_theme_mode';
  static const String _textScalePrefsKey = 'sp_text_scale';
  static const List<double> textScaleSteps = [1.0, 1.15, 1.3];

  ThemeMode _themeMode = ThemeMode.light;
  double _textScaleFactor = 1.0;

  ThemeMode get themeMode => _themeMode;
  bool get isDark => _themeMode == ThemeMode.dark;
  double get textScaleFactor => _textScaleFactor;
  String get textScaleLabel => _textScaleFactor <= 1.05
      ? 'Normal'
      : (_textScaleFactor <= 1.2 ? 'Large' : 'Extra Large');

  Future<void> loadSavedTheme() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getString(_prefsKey);
      if (saved == 'dark') {
        _themeMode = ThemeMode.dark;
      } else if (saved == 'system') {
        _themeMode = ThemeMode.system;
      } else {
        _themeMode = ThemeMode.light;
      }
      final savedScale = prefs.getDouble(_textScalePrefsKey);
      if (savedScale != null) {
        _textScaleFactor = savedScale.clamp(1.0, 1.3).toDouble();
      }
      notifyListeners();
    } catch (_) {
      // Safe fallback when storage is unavailable
    }
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    if (_themeMode == mode) return;
    _themeMode = mode;
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      final value = switch (mode) {
        ThemeMode.dark => 'dark',
        ThemeMode.system => 'system',
        ThemeMode.light => 'light',
      };
      await prefs.setString(_prefsKey, value);
    } catch (_) {}
  }

  Future<void> toggleTheme() async {
    await setThemeMode(isDark ? ThemeMode.light : ThemeMode.dark);
  }

  Future<void> setTextScale(double scale) async {
    final clamped = scale.clamp(1.0, 1.3).toDouble();
    if (_textScaleFactor == clamped) return;
    _textScaleFactor = clamped;
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setDouble(_textScalePrefsKey, clamped);
    } catch (_) {}
  }

  Future<void> cycleTextScale() async {
    final currentIndex = textScaleSteps.indexWhere(
      (step) => (step - _textScaleFactor).abs() < 0.05,
    );
    final nextIndex = currentIndex == -1 ? 1 : (currentIndex + 1) % textScaleSteps.length;
    await setTextScale(textScaleSteps[nextIndex]);
  }

  @visibleForTesting
  void resetForTest() {
    _themeMode = ThemeMode.light;
    _textScaleFactor = 1.0;
  }
}
