import 'package:flutter/material.dart';
import 'package:syzygy_ui_flutter/syzygy_ui_flutter.dart';

/// The layout helpers, each in a small box.
class LayoutGallery extends StatefulWidget {
  const LayoutGallery({super.key, required this.show});

  final ValueChanged<String> show;

  @override
  State<LayoutGallery> createState() => _LayoutGalleryState();
}

class _LayoutGalleryState extends State<LayoutGallery> {
  int _boxes = 4;
  bool _narrow = true;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: AppSpacing.md,
    children: [
      SecondaryButton(
        label: 'Add a box',
        onPressed: () {
          setState(() => _boxes = _boxes == 12 ? 1 : _boxes + 1);
          widget.show('FlowLayout: $_boxes boxes');
        },
      ),
      const SectionHeader(title: 'LabeledDivider'),
      for (final (label, alignment) in const [
        ('Left', LabeledDividerAlignment.leading),
        ('or', LabeledDividerAlignment.center),
        ('Right', LabeledDividerAlignment.trailing),
      ])
        LabeledDivider(label: label, alignment: alignment),
      const SectionHeader(title: 'FlowLayout wraps'),
      FlowLayout(children: [for (var i = 1; i <= _boxes; i++) _Box('Box $i')]),
      const SectionHeader(title: 'AdaptiveStack'),
      ToggleSwitch(
        label: 'Narrower than the breakpoint',
        value: _narrow,
        onChanged: (narrow) {
          setState(() => _narrow = narrow);
          widget.show('AdaptiveStack: ${narrow ? 'a column' : 'a row'}');
        },
      ),
      AdaptiveStack(
        breakpoint: _narrow ? 5000 : 1,
        children: const [_Box('First'), _Box('Second')],
      ),
      const SectionHeader(title: 'StickyHeader stays on top'),
      SizedBox(
        height: 180,
        child: StickyHeader(
          header: ColoredBox(
            color: SyzygyThemeProvider.of(context).colors.primaryMuted,
            child: const Center(child: Text('Header')),
          ),
          child: Column(
            children: [for (var i = 1; i <= 10; i++) ListRow(title: 'Row $i')],
          ),
        ),
      ),
      const SectionHeader(title: 'KeyboardAvoidingScrollView'),
      const SizedBox(
        height: 110,
        child: KeyboardAvoidingScrollView(
          child: TextInput(label: 'Stays above the keyboard'),
        ),
      ),
      const SectionHeader(title: 'SafeAreaWrapper'),
      const SafeAreaWrapper(
        top: false,
        bottom: false,
        child: Text('Keeps clear of the sides only'),
      ),
    ],
  );
}

class _Box extends StatelessWidget {
  const _Box(this.name);

  final String name;

  @override
  Widget build(BuildContext context) {
    final theme = SyzygyThemeProvider.of(context);
    return Container(
      padding: const EdgeInsets.all(AppSpacing.sm),
      decoration: BoxDecoration(
        color: theme.colors.primaryMuted,
        borderRadius: BorderRadius.circular(theme.radius.sm),
      ),
      child: Text(name),
    );
  }
}
