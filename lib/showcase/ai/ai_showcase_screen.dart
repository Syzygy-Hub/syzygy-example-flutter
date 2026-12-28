import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:syzygy_ai_flutter/syzygy_ai_flutter.dart';
import 'package:syzygy_ui_flutter/syzygy_ui_flutter.dart';

import '../../navigation/app_router.dart';
import '../showcase_entry.dart';
import 'ai_demos.dart';

/// One entry per AI feature added in 3.5.7. The chat's `set_theme` call
/// changes this page's theme only.
class AiShowcaseScreen extends StatefulWidget {
  const AiShowcaseScreen({super.key});

  @override
  State<AiShowcaseScreen> createState() => _AiShowcaseScreenState();
}

class _AiShowcaseScreenState extends State<AiShowcaseScreen> {
  final _demos = AiDemos();

  @override
  void dispose() {
    _demos.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final demos = _demos;
    return ValueListenableBuilder(
      valueListenable: demos.theme,
      builder: (context, theme, page) => SyzygyThemeProvider(
        theme: theme ?? SyzygyThemeProvider.of(context),
        child: page!,
      ),
      child: Scaffold(
        appBar: SyzygyAppBar(
          title: 'AI',
          leading: AppBackButton(onPressed: () => context.go(AppRoutes.home)),
        ),
        body: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ShowcaseEntry(
                  title: 'Chat',
                  summary:
                      'A fake model streams its reply. Try "dark mode" or '
                      '"light mode": a tool call changes this page.',
                  inputLabel: 'Message',
                  control: ValueListenableBuilder(
                    valueListenable: demos.reply,
                    builder: (context, reply, _) => Text('Reply: $reply'),
                  ),
                  actions: [
                    ShowcaseAction('Send', demos.send),
                    ShowcaseAction('Stop', (_) => demos.stop()),
                    ShowcaseAction('Dark mode', (_) => demos.send('dark mode')),
                    ShowcaseAction(
                      'Light mode',
                      (_) => demos.send('light mode'),
                    ),
                  ],
                ),
                ShowcaseEntry(
                  title: 'Errors',
                  summary:
                      'The fake fails with a chosen code, shown by the UI '
                      'error view.',
                  control: ValueListenableBuilder(
                    valueListenable: demos.error,
                    builder: (context, error, _) => error == null
                        ? const Text('No error to show.')
                        : SizedBox(
                            height: 300,
                            child: SyzygyErrorView(
                              error: error,
                              retry: demos.clearError,
                            ),
                          ),
                  ),
                  actions: [
                    ShowcaseAction(
                      'Rate limited',
                      (_) => demos.fail(AIErrorCode.rateLimited),
                    ),
                    ShowcaseAction(
                      'Offline',
                      (_) => demos.fail(AIErrorCode.network),
                    ),
                    ShowcaseAction(
                      'Bad key',
                      (_) => demos.fail(AIErrorCode.authentication),
                    ),
                    ShowcaseAction(
                      'Too long',
                      (_) => demos.fail(AIErrorCode.contextLengthExceeded),
                    ),
                  ],
                ),
                ShowcaseEntry(
                  title: 'Memory',
                  summary:
                      'Notes kept until you leave, found by shared words. '
                      'Recall with nothing typed lists the newest first.',
                  inputLabel: 'Note or words to find',
                  actions: [
                    ShowcaseAction('Remember', demos.remember),
                    ShowcaseAction('Recall', demos.recall),
                    ShowcaseAction('Forget all', (_) => demos.forget()),
                  ],
                ),
                ShowcaseEntry(
                  title: 'Search',
                  summary:
                      'Searches three built-in documents and scores each by '
                      'the share of your words it has.',
                  inputLabel: 'Question',
                  actions: [ShowcaseAction('Search', demos.search)],
                ),
                ShowcaseEntry(
                  title: 'OpenAI-style connector',
                  summary:
                      'Runs against a made-up server reply inside the app. No '
                      'key is used.',
                  actions: [
                    ShowcaseAction('Ask OpenAI-style', (_) {
                      return demos.openAiStyle();
                    }),
                  ],
                ),
                ShowcaseEntry(
                  title: 'Claude connector',
                  summary:
                      'Runs against a made-up server reply inside the app. No '
                      'key is used.',
                  actions: [
                    ShowcaseAction('Ask Claude', (_) => demos.claude()),
                  ],
                ),
                ShowcaseEntry(
                  title: 'Custom connector',
                  summary:
                      'The template for any other server, with a made-up '
                      'reply inside the app.',
                  actions: [
                    ShowcaseAction('Ask custom', (_) => demos.custom()),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
