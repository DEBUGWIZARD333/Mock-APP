import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AppThemeController extends ChangeNotifier {
  static const _preferenceKey = 'themeMode';

  ThemeMode _themeMode = ThemeMode.system;
  String? _errorMessage;
  ThemeMode get themeMode => _themeMode;
  String? get errorMessage => _errorMessage;

  Future<void> load() async {
    try {
      final preferences = await SharedPreferences.getInstance();
      final stored = preferences.getString(_preferenceKey);
      _themeMode = switch (stored) {
        'light' => ThemeMode.light,
        'dark' => ThemeMode.dark,
        _ => ThemeMode.system,
      };
      _errorMessage = null;
      notifyListeners();
    } on PlatformException catch (error) {
      _errorMessage = 'Could not load the saved theme: ${error.message}';
      notifyListeners();
    } on MissingPluginException catch (error) {
      _errorMessage = 'Could not load the saved theme: ${error.message}';
      notifyListeners();
    }
  }

  Future<void> setThemeMode(ThemeMode themeMode) async {
    final previous = _themeMode;
    _themeMode = themeMode;
    notifyListeners();
    try {
      final preferences = await SharedPreferences.getInstance();
      final value = switch (themeMode) {
        ThemeMode.light => 'light',
        ThemeMode.dark => 'dark',
        ThemeMode.system => 'system',
      };
      if (!await preferences.setString(_preferenceKey, value)) {
        throw const ThemePreferenceException(
          'The theme preference could not be saved.',
        );
      }
    } on ThemePreferenceException {
      _themeMode = previous;
      notifyListeners();
      rethrow;
    } on PlatformException catch (error) {
      _themeMode = previous;
      notifyListeners();
      throw ThemePreferenceException(
        'The theme preference could not be saved: ${error.message}',
      );
    } on MissingPluginException catch (error) {
      _themeMode = previous;
      notifyListeners();
      throw ThemePreferenceException(
        'The theme preference could not be saved: ${error.message}',
      );
    }
  }
}

class ThemePreferenceException implements Exception {
  const ThemePreferenceException(this.message);

  final String message;
}
