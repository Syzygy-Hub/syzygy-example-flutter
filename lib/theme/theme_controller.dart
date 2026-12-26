import 'package:flutter/material.dart';
import 'package:syzygy_ui_flutter/syzygy_ui_flutter.dart';

/// The colour sets the app can use. Each has a light and a dark theme.
enum ThemePalette {
  standard('Standard'),
  lagoon('Lagoon');

  const ThemePalette(this.label);

  final String label;

  SyzygyTheme get light => switch (this) {
    standard => SyzygyTheme.defaultTheme,
    lagoon => SyzygyTheme.defaultTheme.copyWith(
      colors: SyzygyColors.defaultColors.copyWith(
        primary: const Color(0xFF00695C),
        onPrimary: const Color(0xFFFFFFFF),
        primaryMuted: const Color(0xFFCDEBE6),
        primarySubtle: const Color(0xFFE6F5F2),
        link: const Color(0xFF00695C),
        focus: const Color(0xFF00695C),
        background: const Color(0xFFF0F8F6),
      ),
    ),
  };

  SyzygyTheme get dark => switch (this) {
    standard => SyzygyTheme.dark,
    lagoon => SyzygyTheme.dark.copyWith(
      colors: SyzygyColors.darkColors.copyWith(
        primary: const Color(0xFF4DD0BE),
        onPrimary: const Color(0xFF00201C),
        primaryMuted: const Color(0xFF12433D),
        primarySubtle: const Color(0xFF0C2F2B),
        link: const Color(0xFF4DD0BE),
        focus: const Color(0xFF4DD0BE),
        background: const Color(0xFF07161A),
        surface: const Color(0xFF0E2226),
      ),
    ),
  };
}

/// The theme the user picked. Kept in memory only.
class ThemeController extends ChangeNotifier {
  ThemeMode _mode = ThemeMode.system;
  ThemePalette _palette = ThemePalette.standard;

  ThemeMode get mode => _mode;
  ThemePalette get palette => _palette;

  set mode(ThemeMode value) {
    if (value == _mode) return;
    _mode = value;
    notifyListeners();
  }

  set palette(ThemePalette value) {
    if (value == _palette) return;
    _palette = value;
    notifyListeners();
  }

  SyzygyTheme get lightTheme => _palette.light;
  SyzygyTheme get darkTheme => _palette.dark;

  /// The theme to force, or null to follow the system.
  SyzygyTheme? get fixedTheme => switch (_mode) {
    ThemeMode.system => null,
    ThemeMode.light => lightTheme,
    ThemeMode.dark => darkTheme,
  };
}
