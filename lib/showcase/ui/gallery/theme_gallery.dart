import 'package:flutter/material.dart';
import 'package:syzygy_ui_flutter/syzygy_ui_flutter.dart';

enum _Choice { light, dark, contrast, custom }

/// Every part of a theme can be replaced on its own.
final _customTheme = SyzygyTheme.defaultTheme.copyWith(
  colors: SyzygyColors.defaultColors.copyWith(
    primary: const Color(0xFF00695C),
    primaryMuted: const Color(0xFFCDEBE6),
  ),
  radius: const SyzygyRadius(xs: 4, sm: 8, md: 16, lg: 24, xl: 32, full: 9999),
  typography: SyzygyTypography.highContrast,
  spacing: const SyzygySpacing(
    xxs: 4,
    xs: 8,
    sm: 12,
    md: 20,
    lg: 28,
    xl: 36,
    xxl: 52,
    xxxl: 68,
  ),
  elevation: const SyzygyElevation(none: 0, sm: 2, md: 8, lg: 16),
  animation: const SyzygyAnimation(
    duration: SyzygyAnimationDuration(
      fast: Duration(milliseconds: 300),
      normal: Duration(milliseconds: 600),
      slow: Duration(seconds: 1),
    ),
  ),
);

/// A panel in the chosen theme, and the fixed tokens for use without one.
class ThemeGallery extends StatefulWidget {
  const ThemeGallery({super.key, required this.show});

  final ValueChanged<String> show;

  @override
  State<ThemeGallery> createState() => _ThemeGalleryState();
}

class _ThemeGalleryState extends State<ThemeGallery> {
  _Choice _choice = _Choice.light;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: AppSpacing.md,
    children: [
      for (final choice in _Choice.values)
        RadioButtonInput<_Choice>(
          label: switch (choice) {
            _Choice.light => 'Light',
            _Choice.dark => 'Dark',
            _Choice.contrast => 'High contrast',
            _Choice.custom => 'Custom',
          },
          value: choice,
          groupValue: _choice,
          onChanged: (value) {
            setState(() => _choice = value);
            widget.show('Theme: ${value.name}');
          },
        ),
      SyzygyThemeProvider(
        theme: switch (_choice) {
          _Choice.light => SyzygyTheme.defaultTheme,
          _Choice.dark => SyzygyTheme.dark,
          _Choice.contrast => SyzygyTheme.highContrast,
          _Choice.custom => _customTheme,
        },
        strings: _choice == _Choice.custom
            ? const SyzygyStrings(retry: 'Once more')
            : const SyzygyStrings(),
        child: const _ThemePanel(),
      ),
      const _FixedTokens(),
    ],
  );
}

class _ThemePanel extends StatefulWidget {
  const _ThemePanel();

  @override
  State<_ThemePanel> createState() => _ThemePanelState();
}

class _ThemePanelState extends State<_ThemePanel> {
  bool _wide = false;

  @override
  Widget build(BuildContext context) {
    final theme = SyzygyThemeProvider.of(context);
    final colors = theme.colors;
    Text text(String value, TextStyle style) =>
        Text(value, style: style.copyWith(color: colors.textPrimary));
    return Container(
      padding: EdgeInsets.all(theme.spacing.md),
      decoration: BoxDecoration(
        color: colors.background,
        border: Border.all(color: colors.border),
        borderRadius: BorderRadius.circular(theme.radius.lg),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: theme.spacing.sm,
        children: [
          text('Title', theme.typography.title),
          text('Body text', theme.typography.body),
          text('Caption', theme.typography.caption),
          Row(
            spacing: theme.spacing.sm,
            children: [
              for (final color in [
                colors.primary,
                colors.success,
                colors.warning,
                colors.destructive,
              ])
                ColorSwatchView(color: color, size: 24),
            ],
          ),
          AnimatedContainer(
            duration: theme.animation.duration.slow,
            width: _wide ? 220 : 80,
            height: 40,
            child: Material(
              color: colors.primaryMuted,
              elevation: theme.elevation.md,
              borderRadius: BorderRadius.circular(theme.radius.md),
            ),
          ),
          GhostButton(
            label: 'Animate',
            onPressed: () => setState(() => _wide = !_wide),
          ),
          text(
            'The word for retry: '
            '${SyzygyThemeProvider.stringsOf(context).retry}',
            theme.typography.footnote,
          ),
        ],
      ),
    );
  }
}

class _FixedTokens extends StatelessWidget {
  const _FixedTokens();

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    const themes = [
      ('Light', SyzygyColorTokensLight.primary),
      ('Dark', SyzygyColorTokensDark.primary),
      ('High contrast', SyzygyColorTokensHighContrast.primary),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: AppSpacing.sm,
      children: [
        Text('AppTypography', style: AppTypography.titleMedium(context)),
        Wrap(
          spacing: AppSpacing.md,
          runSpacing: AppSpacing.sm,
          children: [
            for (final (name, value) in themes)
              ColorSwatchView(color: Color(value), label: name),
          ],
        ),
        Icon(Icons.star, size: AppIconSize.xl, color: colors.primary),
        const Opacity(
          opacity: AppOpacity.secondary,
          child: Text('AppOpacity.secondary'),
        ),
        Material(
          elevation: AppElevation.md,
          color: colors.surface,
          shape: RoundedRectangleBorder(
            side: BorderSide(color: colors.border, width: AppBorderWidth.thick),
            borderRadius: BorderRadius.circular(AppRadius.md),
          ),
          child: const Padding(
            padding: EdgeInsets.all(AppSpacing.md),
            child: Text('AppRadius, AppBorderWidth and AppElevation'),
          ),
        ),
        TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: 1),
          duration: AppAnimationDuration.slow,
          curve: AppAnimationEasing.decelerate,
          builder: (_, value, child) => Opacity(opacity: value, child: child),
          child: const Text('AppAnimationDuration and AppAnimationEasing'),
        ),
        Theme(
          data: AppTheme.dark(),
          child: const Card(
            child: Padding(
              padding: EdgeInsets.all(AppSpacing.md),
              child: Text('AppTheme.dark for plain Material widgets'),
            ),
          ),
        ),
      ],
    );
  }
}
