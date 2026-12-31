import 'package:flutter/material.dart';
import 'package:syzygy_ui_flutter/syzygy_ui_flutter.dart';

/// System, Light or Dark: side by side, or below each other when large text
/// leaves no room for that.
class ThemeModePicker extends StatelessWidget {
  const ThemeModePicker({
    super.key,
    required this.mode,
    required this.onChanged,
  });

  final ThemeMode mode;
  final ValueChanged<ThemeMode> onChanged;

  static String _title(ThemeMode mode) => switch (mode) {
    ThemeMode.system => 'System',
    ThemeMode.light => 'Light',
    ThemeMode.dark => 'Dark',
  };

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.textScalerOf(context).scale(1) <= 1.3) {
      return SegmentedControl<ThemeMode>(
        options: ThemeMode.values,
        selection: mode,
        onChanged: onChanged,
        optionTitle: _title,
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final option in ThemeMode.values)
          RadioButtonInput<ThemeMode>(
            label: _title(option),
            value: option,
            groupValue: mode,
            onChanged: onChanged,
          ),
      ],
    );
  }
}
