import 'package:flutter/material.dart';
import 'package:syzygy_core_flutter/syzygy_core_flutter.dart';

import '../core/app_preferences.dart';

/// The app's light or dark setting, kept across restarts.
class AppearanceController extends ChangeNotifier {
  AppearanceController(this._mode, this._preferences, this._logger);

  final AppPreferences _preferences;
  final Logger _logger;
  ThemeMode _mode;

  ThemeMode get mode => _mode;

  /// Applies [mode] at once, then saves it.
  Future<void> setMode(ThemeMode mode) async {
    if (mode == _mode) return;
    _mode = mode;
    notifyListeners();
    try {
      await _preferences.setAppearance(mode);
    } catch (error) {
      _logger.error('Could not save the appearance', error: error);
    }
  }
}
