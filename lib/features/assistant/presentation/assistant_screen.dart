import 'package:flutter/material.dart';
import 'package:syzygy_ui_flutter/syzygy_ui_flutter.dart';

import '../../../di/app_module.dart';
import '../data/assistant_configuration.dart';
import 'assistant_chat.dart';

class AssistantScreen extends StatefulWidget {
  const AssistantScreen({super.key});

  @override
  State<AssistantScreen> createState() => _AssistantScreenState();
}

class _AssistantScreenState extends State<AssistantScreen> {
  final _chat = appContainer.resolve<AssistantChat>();
  final _configuration = appContainer.resolve<AssistantConfiguration>();
  final _input = TextEditingController();

  @override
  void dispose() {
    _chat.stop();
    _input.dispose();
    super.dispose();
  }

  void _send() {
    final text = _input.text;
    _input.clear();
    _chat.send(text);
  }

  @override
  Widget build(BuildContext context) {
    final theme = SyzygyThemeProvider.of(context);
    return ListenableBuilder(
      listenable: _chat,
      builder: (context, _) => Scaffold(
        appBar: SyzygyAppBar(
          title: 'Assistant',
          leading: const AppBackButton(),
          actions: [
            GhostButton(
              label: 'Clear chat',
              onPressed: _chat.messages.isEmpty ? null : _chat.clear,
            ),
          ],
        ),
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: AppSpacing.sm,
              children: [
                Text(
                  _configuration.label,
                  style: theme.typography.footnote.copyWith(
                    color: theme.colors.textSecondary,
                  ),
                ),
                Expanded(child: _conversation(theme)),
                _inputBar(),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _conversation(SyzygyTheme theme) {
    final messages = _chat.messages;
    final error = _chat.error;
    if (messages.isEmpty) {
      return Center(
        child: SingleChildScrollView(
          child: Text(
            'Ask something, or try "dark mode".',
            textAlign: TextAlign.center,
            style: theme.typography.body.copyWith(
              color: theme.colors.textSecondary,
            ),
          ),
        ),
      );
    }
    final waiting = _chat.isReplying && messages.last.isFromUser;
    // Newest first in a reversed list, which keeps the end in view as the
    // reply grows.
    final items = [
      if (error != null) SyzygyErrorView(error: error, retry: _chat.retry),
      if (waiting) const LoadingView(),
      for (final message in messages.reversed) _MessageBubble(message),
    ];
    return ListView.separated(
      reverse: true,
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      itemCount: items.length,
      separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.sm),
      itemBuilder: (_, index) => items[index],
    );
  }

  Widget _inputBar() => Row(
    crossAxisAlignment: CrossAxisAlignment.end,
    spacing: AppSpacing.sm,
    children: [
      Expanded(
        child: TextInput(label: 'Message', controller: _input),
      ),
      if (_chat.isReplying)
        SecondaryButton(label: 'Stop', onPressed: _chat.stop)
      else
        ValueListenableBuilder(
          valueListenable: _input,
          builder: (context, value, _) => PrimaryButton(
            label: 'Send',
            onPressed: value.text.trim().isEmpty ? null : _send,
          ),
        ),
    ],
  );
}

class _MessageBubble extends StatelessWidget {
  const _MessageBubble(this.message);

  final ChatMessage message;

  @override
  Widget build(BuildContext context) {
    final theme = SyzygyThemeProvider.of(context);
    final fromUser = message.isFromUser;
    return Align(
      alignment: fromUser
          ? AlignmentDirectional.centerEnd
          : AlignmentDirectional.centerStart,
      child: Container(
        margin: fromUser
            ? const EdgeInsetsDirectional.only(start: AppSpacing.xl)
            : const EdgeInsetsDirectional.only(end: AppSpacing.xl),
        padding: const EdgeInsets.all(AppSpacing.sm),
        decoration: BoxDecoration(
          color: fromUser ? theme.colors.primaryMuted : theme.colors.surface,
          borderRadius: BorderRadius.circular(theme.radius.md),
        ),
        child: Text(
          message.text,
          semanticsLabel: '${fromUser ? 'You' : 'Assistant'}: ${message.text}',
          style: theme.typography.body.copyWith(color: theme.colors.onSurface),
        ),
      ),
    );
  }
}
