import 'package:flutter/material.dart';
import 'package:syzygy_ai_flutter/syzygy_ai_flutter.dart';
import 'package:syzygy_ui_flutter/syzygy_ui_flutter.dart';

import '../showcase_entry.dart';
import 'agent_demo.dart';
import 'ai_demos.dart';

/// One entry per AI feature. The chat's `set_theme` call changes its own panel
/// only.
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
    return ShowcasePage(
      title: 'AI',
      entries: [
        ShowcaseEntry(
          title: 'Chat',
          summary:
              'FakeLLMProvider streams LLMStreamEvents. Try "dark mode" or '
              '"light mode": a ToolCall changes the panel. '
              'AICancellationToken stops it.',
          inputLabel: 'Message',
          control: (_) => _ChatPanel(demos),
          actions: [
            ShowcaseAction('Send', demos.send),
            ShowcaseAction('Stop', (_) => demos.stop()),
            ShowcaseAction('Dark mode', (_) => demos.send('dark mode')),
            ShowcaseAction('Light mode', (_) => demos.send('light mode')),
            ShowcaseAction('Every event', (_) => demos.events()),
          ],
        ),
        ShowcaseEntry(
          title: 'Errors',
          summary:
              'An AIError and its Foundation AISyzygyError, in the UI '
              'library\'s SyzygyErrorView. Retry calls again, and succeeds.',
          control: (show) => ValueListenableBuilder(
            valueListenable: demos.error,
            builder: (context, error, _) => error == null
                ? const Text('No error to show.')
                : SyzygyErrorView(
                    error: error,
                    retry: () async => show(await demos.retry()),
                  ),
          ),
          actions: [
            for (final (label, code) in const [
              ('Bad key', AIErrorCode.authentication),
              ('Rate limited', AIErrorCode.rateLimited),
              ('No network', AIErrorCode.network),
              ('Timeout', AIErrorCode.timeout),
            ])
              ShowcaseAction(label, (_) => demos.fail(code)),
          ],
        ),
        ShowcaseEntry(
          title: 'Memory',
          summary:
              'InMemoryMemoryManager keeps MemoryEntry notes until you leave, '
              'found by shared words. Recall with nothing typed lists the '
              'newest first.',
          inputLabel: 'Note or words to find',
          actions: [
            ShowcaseAction('Remember', demos.remember),
            ShowcaseAction('Recall', demos.recall),
            ShowcaseAction('Namespaces', (_) => demos.useNamespace()),
            ShowcaseAction('Forget all', (_) => demos.forget()),
          ],
        ),
        ShowcaseEntry(
          title: 'Search',
          summary:
              'InMemoryRAGProvider searches three built-in documents and '
              'scores each RAGChunk by the share of your words it has. '
              'EmbeddingProvider, with a stand-in service.',
          inputLabel: 'Question',
          actions: [
            ShowcaseAction('Search', demos.search),
            ShowcaseAction('Make an embedding', demos.embed),
          ],
        ),
        ShowcaseEntry(
          title: 'OpenAI-style connector',
          summary:
              'OpenAICompatibleProvider against a made-up server reply inside '
              'the app, and what ToolChoice, ResponseFormat and ContentPart '
              'become. No key is used.',
          actions: [
            ShowcaseAction('Ask OpenAI-style', (_) => demos.openAiStyle()),
            ShowcaseAction('Request options', (_) => demos.requestOptions()),
            ShowcaseAction('Content parts', (_) => demos.contentParts()),
          ],
        ),
        ShowcaseEntry(
          title: 'Claude connector',
          summary:
              'ClaudeProvider against a made-up server reply inside the app. '
              'No key is used.',
          actions: [ShowcaseAction('Ask Claude', (_) => demos.claude())],
        ),
        ShowcaseEntry(
          title: 'Custom connector',
          summary:
              'CustomLLMProvider with a CustomLLMSpec: the template for any '
              'other server, with a made-up reply inside the app.',
          actions: [ShowcaseAction('Ask custom', (_) => demos.custom())],
        ),
        ShowcaseEntry(
          title: 'Agent',
          summary:
              'An Agent asks the model, runs the AgentTool it wants if you '
              'approve, and asks again until there is an answer. JsonValue '
              'holds the arguments.',
          actions: [
            ShowcaseAction('Run, approve', (_) => runAgent(approve: true)),
            ShowcaseAction('Run, refuse', (_) => runAgent(approve: false)),
            ShowcaseAction('JSON values', (_) => describeJson()),
          ],
        ),
      ],
    );
  }
}

/// The reply, in the theme the last tool call picked.
class _ChatPanel extends StatelessWidget {
  const _ChatPanel(this.demos);

  final AiDemos demos;

  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
    valueListenable: demos.theme,
    builder: (context, picked, _) {
      final theme = picked ?? SyzygyThemeProvider.of(context);
      return Container(
        padding: const EdgeInsets.all(AppSpacing.md),
        decoration: BoxDecoration(
          color: theme.colors.background,
          border: Border.all(color: theme.colors.border),
          borderRadius: BorderRadius.circular(theme.radius.md),
        ),
        child: ValueListenableBuilder(
          valueListenable: demos.reply,
          builder: (context, reply, _) => Text(
            'Reply: $reply',
            style: theme.typography.body.copyWith(
              color: theme.colors.textPrimary,
            ),
          ),
        ),
      );
    },
  );
}
