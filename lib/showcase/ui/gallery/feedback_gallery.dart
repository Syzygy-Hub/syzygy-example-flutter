import 'package:flutter/material.dart';
import 'package:syzygy_ui_flutter/syzygy_ui_flutter.dart';

/// Everything that tells the user how things stand.
class FeedbackGallery extends StatefulWidget {
  const FeedbackGallery({super.key, required this.show});

  final ValueChanged<String> show;

  @override
  State<FeedbackGallery> createState() => _FeedbackGalleryState();
}

class _FeedbackGalleryState extends State<FeedbackGallery> {
  double _progress = 0.3;
  int _refreshes = 0;
  late ScaffoldMessengerState _messenger;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _messenger = ScaffoldMessenger.of(context);
  }

  @override
  void dispose() {
    // A snackbar with an action stays until it is used, on other screens too.
    final messenger = _messenger;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (messenger.mounted) messenger.removeCurrentSnackBar();
    });
    super.dispose();
  }

  void _toast(ToastVariant variant) {
    ToastView.show(context, message: 'ToastView', variant: variant);
    widget.show('Toast: ${variant.name}');
  }

  void _snackbar() {
    _messenger.showSnackBar(
      AppSnackbar.build(
        context,
        message: 'AppSnackbar',
        actionLabel: 'Undo',
        onAction: () => widget.show('Snackbar: undone'),
      ),
    );
    widget.show('Snackbar shown');
  }

  Future<void> _refresh() async {
    await Future<void>.delayed(const Duration(milliseconds: 400));
    if (!mounted) return;
    setState(() => _refreshes++);
    widget.show('PullToRefresh: $_refreshes');
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: AppSpacing.sm,
    children: [
      SecondaryButton(
        label: 'More progress',
        onPressed: () {
          setState(() => _progress = _progress > 0.9 ? 0 : _progress + 0.1);
          widget.show('Progress: ${(_progress * 100).round()}%');
        },
      ),
      ProgressBar(progress: _progress, semanticLabel: 'Sample progress'),
      Row(
        spacing: AppSpacing.md,
        children: [
          CircularProgress(
            progress: _progress,
            semanticLabel: 'Sample progress',
          ),
          const Expanded(child: LoadingView(message: 'LoadingView')),
        ],
      ),
      for (final variant in AlertVariant.values)
        InlineAlert(message: 'InlineAlert: ${variant.name}', variant: variant),
      const Row(
        spacing: AppSpacing.md,
        children: [
          SkeletonView(shape: SkeletonShape.circle, width: 40, height: 40),
          Expanded(child: SkeletonView()),
        ],
      ),
      Wrap(
        spacing: AppSpacing.sm,
        children: [
          for (final variant in ToastVariant.values)
            GhostButton(
              label: 'Toast ${variant.name}',
              onPressed: () => _toast(variant),
            ),
          GhostButton(label: 'Snackbar', onPressed: _snackbar),
        ],
      ),
      EmptyStateView(
        icon: Icons.inbox_outlined,
        title: 'EmptyStateView',
        subtitle: 'Nothing here yet',
        ctaLabel: 'Add one',
        onCtaPressed: () => widget.show('EmptyStateView: add'),
      ),
      ErrorStateView(
        title: 'ErrorStateView',
        subtitle: 'For errors of your own',
        retryLabel: 'Try once more',
        onRetryPressed: () => widget.show('ErrorStateView: retry'),
      ),
      SizedBox(
        height: 120,
        child: PullToRefresh(
          onRefresh: _refresh,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            children: [
              ListRow(
                title: 'PullToRefresh: pull down here',
                subtitle: 'Refreshes: $_refreshes',
              ),
            ],
          ),
        ),
      ),
    ],
  );
}
