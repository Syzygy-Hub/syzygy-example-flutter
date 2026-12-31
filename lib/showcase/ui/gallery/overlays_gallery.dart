import 'package:flutter/material.dart' hide BottomSheet;
import 'package:syzygy_ui_flutter/syzygy_ui_flutter.dart';

/// Dialogs, sheets, a popover and a tooltip.
class OverlaysGallery extends StatelessWidget {
  const OverlaysGallery({super.key, required this.show});

  final ValueChanged<String> show;

  Future<void> _confirm(BuildContext context) async {
    show('ConfirmDialog: open');
    final confirmed = await ConfirmDialog.show(
      context,
      title: 'Delete the draft?',
      message: 'This is only a sample.',
      confirmLabel: 'Delete',
      isDestructive: true,
    );
    show('ConfirmDialog: ${confirmed ? 'confirmed' : 'cancelled'}');
  }

  Future<void> _dialog(BuildContext context) async {
    show('ModalDialog: open');
    await ModalDialog.show<void>(
      context,
      builder: (_) => const _Panel('ModalDialog'),
    );
    show('ModalDialog: closed');
  }

  Future<void> _sheet(BuildContext context) async {
    show('BottomSheet: open');
    await BottomSheet.show<void>(
      context,
      builder: (_) => const _Panel('BottomSheet'),
    );
    show('BottomSheet: closed');
  }

  void _actions(BuildContext context) {
    show('ActionSheet: open');
    ActionSheet.show(
      context,
      actions: [
        ActionSheetItem(
          label: 'Share',
          onTap: () => show('ActionSheet: share'),
        ),
        ActionSheetItem(
          label: 'Remove',
          isDestructive: true,
          onTap: () => show('ActionSheet: remove'),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: AppSpacing.sm,
    children: [
      SecondaryButton(
        label: 'Confirm dialog',
        onPressed: () => _confirm(context),
      ),
      SecondaryButton(label: 'Dialog', onPressed: () => _dialog(context)),
      SecondaryButton(label: 'Bottom sheet', onPressed: () => _sheet(context)),
      SecondaryButton(
        label: 'Action sheet',
        onPressed: () => _actions(context),
      ),
      const Popover(
        content: Text('Popover: a little more about this'),
        child: ListRow(
          title: 'Tap me for a popover',
          trailing: Icon(Icons.info_outline),
        ),
      ),
      const AppTooltip(
        message: 'AppTooltip: a short hint',
        child: ListRow(title: 'Touch and hold me for a tooltip'),
      ),
    ],
  );
}

class _Panel extends StatelessWidget {
  const _Panel(this.name);

  final String name;

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: AppSpacing.md,
    children: [
      Text(name, style: SyzygyThemeProvider.of(context).typography.headline),
      PrimaryButton(
        label: 'Close',
        onPressed: () => Navigator.of(context).pop(),
      ),
    ],
  );
}
