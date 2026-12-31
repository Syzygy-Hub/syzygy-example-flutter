import 'package:flutter/material.dart';
import 'package:syzygy_ui_flutter/syzygy_ui_flutter.dart';

/// Every button, enabled, disabled and busy.
class ButtonsGallery extends StatefulWidget {
  const ButtonsGallery({super.key, required this.show});

  final ValueChanged<String> show;

  @override
  State<ButtonsGallery> createState() => _ButtonsGalleryState();
}

class _ButtonsGalleryState extends State<ButtonsGallery> {
  bool _enabled = true;
  bool _loading = false;

  /// What each button does, or null when they are disabled.
  VoidCallback? _tap(String name) =>
      _enabled ? () => widget.show('Tapped $name') : null;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: AppSpacing.sm,
    children: [
      PrimaryButton(
        label: 'Primary',
        icon: Icons.check,
        isLoading: _loading,
        onPressed: _tap('Primary'),
      ),
      SecondaryButton(label: 'Secondary', onPressed: _tap('Secondary')),
      DestructiveButton(
        label: 'Destructive',
        isLoading: _loading,
        onPressed: _tap('Destructive'),
      ),
      GhostButton(label: 'Ghost', onPressed: _tap('Ghost')),
      Row(
        spacing: AppSpacing.md,
        children: [
          AppIconButton(
            icon: Icons.favorite_border,
            semanticLabel: 'Favourite',
            onPressed: _tap('Icon'),
          ),
          AppFloatingActionButton(
            icon: Icons.add,
            semanticLabel: 'Add',
            onPressed: () => widget.show('Tapped Floating'),
          ),
        ],
      ),
      ToggleSwitch(
        label: 'Enabled',
        value: _enabled,
        onChanged: (on) => setState(() => _enabled = on),
      ),
      ToggleSwitch(
        label: 'Loading',
        value: _loading,
        onChanged: (on) => setState(() => _loading = on),
      ),
    ],
  );
}
