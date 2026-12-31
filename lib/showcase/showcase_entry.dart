import 'dart:async';

import 'package:flutter/material.dart';
import 'package:syzygy_ui_flutter/syzygy_ui_flutter.dart';

/// A button in a [ShowcaseEntry]. [run] gets the text field's content (empty
/// without a field) and returns what to show.
class ShowcaseAction {
  const ShowcaseAction(this.label, this.run);

  final String label;
  final FutureOr<String> Function(String input) run;
}

/// Builds controls that report what they did with `show`.
typedef ShowcaseControl = Widget Function(ValueChanged<String> show);

/// The screen of one library feature: what it is, controls to try it and the
/// visible result.
class ShowcaseEntry extends StatefulWidget {
  const ShowcaseEntry({
    super.key,
    required this.title,
    required this.summary,
    this.actions = const [],
    this.inputLabel,
    this.control,
  });

  final String title;
  final String summary;
  final List<ShowcaseAction> actions;
  final String? inputLabel;

  /// Controls that are not plain buttons, shown above the buttons.
  final ShowcaseControl? control;

  @override
  State<ShowcaseEntry> createState() => _ShowcaseEntryState();
}

class _ShowcaseEntryState extends State<ShowcaseEntry> {
  final _input = TextEditingController();
  String? _result;

  @override
  void dispose() {
    _input.dispose();
    super.dispose();
  }

  Future<void> _run(ShowcaseAction action) async {
    String result;
    try {
      result = await action.run(_input.text);
    } catch (error) {
      result = 'Unexpected: $error';
    }
    _show(result);
  }

  void _show(String result) {
    if (mounted) setState(() => _result = result);
  }

  @override
  Widget build(BuildContext context) {
    final theme = SyzygyThemeProvider.of(context);
    return Scaffold(
      appBar: SyzygyAppBar(title: widget.title, leading: const AppBackButton()),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            // The result has a safe area of its own: its colour goes to the
            // edges.
            child: SafeArea(
              bottom: _result == null,
              // The result covers the bottom inset, so nothing in here must add
              // it again.
              child: Builder(
                builder: (context) => MediaQuery.removePadding(
                  context: context,
                  removeBottom: true,
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(AppSpacing.md),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      spacing: AppSpacing.md,
                      children: [
                        Text(
                          widget.summary,
                          style: theme.typography.subheadline.copyWith(
                            color: theme.colors.textSecondary,
                          ),
                        ),
                        if (widget.inputLabel case final label?)
                          TextInput(label: label, controller: _input),
                        ?widget.control?.call(_show),
                        for (final action in widget.actions)
                          SecondaryButton(
                            label: action.label,
                            onPressed: () => _run(action),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
          if (_result case final result?) _Result(result),
        ],
      ),
    );
  }
}

/// What the last control led to. It stays in view below long entries.
class _Result extends StatelessWidget {
  const _Result(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = SyzygyThemeProvider.of(context);
    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.3,
      ),
      decoration: BoxDecoration(
        color: theme.colors.surface,
        border: Border(top: BorderSide(color: theme.colors.border)),
      ),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Semantics(
            liveRegion: true,
            child: Text(
              text,
              key: const ValueKey('showcase-result'),
              style: theme.typography.body.copyWith(
                color: theme.colors.textPrimary,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// One page of the showcase: its entries by title. A tap opens the entry.
class ShowcasePage extends StatelessWidget {
  const ShowcasePage({super.key, required this.title, required this.entries});

  final String title;
  final List<ShowcaseEntry> entries;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: SyzygyAppBar(title: title, leading: const AppBackButton()),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final entry in entries)
                ListRow(
                  title: entry.title,
                  subtitle: entry.summary,
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => Navigator.of(
                    context,
                  ).push(MaterialPageRoute<void>(builder: (_) => entry)),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
