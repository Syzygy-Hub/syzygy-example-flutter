import 'package:flutter/material.dart' hide Badge;
import 'package:syzygy_ui_flutter/syzygy_ui_flutter.dart';

/// Puts the "Demo" badge in a strip of its own above [child], so it is on every
/// screen and never covers a control.
class DemoBadgeFrame extends StatelessWidget {
  const DemoBadgeFrame({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = SyzygyThemeProvider.of(context);
    // Outside every Scaffold, so it brings the Material that text needs.
    return Material(
      color: theme.colors.surface,
      child: Column(
        children: [
          IgnorePointer(
            child: Semantics(
              container: true,
              label: 'Demo mode is on',
              excludeSemantics: true,
              child: const SafeArea(
                bottom: false,
                child: Padding(
                  padding: EdgeInsets.symmetric(vertical: AppSpacing.xs),
                  child: Badge(text: 'Demo', variant: BadgeVariant.warning),
                ),
              ),
            ),
          ),
          Expanded(
            // The strip already keeps clear of the status bar.
            child: MediaQuery.removePadding(
              context: context,
              removeTop: true,
              // A container of its own: a dialog hides what is behind it from
              // screen readers, and that must not include the badge.
              child: Semantics(container: true, child: child),
            ),
          ),
        ],
      ),
    );
  }
}
