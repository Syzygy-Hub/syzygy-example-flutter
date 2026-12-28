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

/// One library feature: what it is, controls to try it and the visible result.
class ShowcaseEntry extends StatefulWidget {
  const ShowcaseEntry({
    super.key,
    required this.title,
    required this.summary,
    required this.actions,
    this.inputLabel,
    this.control,
  });

  final String title;
  final String summary;
  final List<ShowcaseAction> actions;
  final String? inputLabel;

  /// A control that is not a button, shown above the buttons.
  final Widget? control;

  @override
  State<ShowcaseEntry> createState() => _ShowcaseEntryState();
}

class _ShowcaseEntryState extends State<ShowcaseEntry> {
  final _input = TextEditingController();
  String _result = 'Nothing yet.';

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
    if (mounted) setState(() => _result = result);
  }

  @override
  Widget build(BuildContext context) {
    final typography = SyzygyThemeProvider.of(context).typography;
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.md),
      child: CardView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSpacing.sm,
          children: [
            Semantics(
              container: true,
              header: true,
              child: Text(widget.title, style: typography.headline),
            ),
            Text(widget.summary),
            if (widget.inputLabel case final label?)
              TextField(
                controller: _input,
                decoration: InputDecoration(labelText: label),
              ),
            ?widget.control,
            Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              children: [
                for (final action in widget.actions)
                  OutlinedButton(
                    onPressed: () => _run(action),
                    child: Text(action.label),
                  ),
              ],
            ),
            Semantics(
              liveRegion: true,
              child: Text(
                _result,
                key: ValueKey('result-${widget.title}'),
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
