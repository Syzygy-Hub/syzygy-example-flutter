import 'package:flutter/material.dart';
import 'package:syzygy_ui_flutter/syzygy_ui_flutter.dart';

/// The colour sets the demo can use. Each has a light and a dark theme.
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

/// The theme picked for the preview panel. The app's own setting stays as is.
class ThemeDemo extends ChangeNotifier {
  ThemeMode _mode = ThemeMode.system;
  ThemePalette _palette = ThemePalette.standard;

  ThemeMode get mode => _mode;
  ThemePalette get palette => _palette;

  set mode(ThemeMode value) {
    _mode = value;
    notifyListeners();
  }

  set palette(ThemePalette value) {
    _palette = value;
    notifyListeners();
  }

  /// The theme for the panel, given the app's own.
  SyzygyTheme theme(SyzygyTheme app, {required bool appIsDark}) =>
      switch (_mode) {
        ThemeMode.system when _palette == ThemePalette.standard => app,
        ThemeMode.system => appIsDark ? _palette.dark : _palette.light,
        ThemeMode.light => _palette.light,
        ThemeMode.dark => _palette.dark,
      };
}
