import 'package:flutter/material.dart' show ThemeMode;
import 'package:flutter/foundation.dart';
import 'package:syzygy_ai_flutter/syzygy_ai_flutter.dart';
import 'package:syzygy_foundation_flutter/syzygy_foundation_flutter.dart';

import '../data/assistant_configuration.dart';
import '../domain/ai_settings.dart';
import '../domain/set_theme_tool.dart';

typedef ChatMessage = ({bool isFromUser, String text});

/// The chat. Messages are kept in memory only.
class AssistantChat extends ChangeNotifier {
  AssistantChat(this._configuration, this._setAppearance);

  static const maxToolRounds = 5;

  final AssistantConfiguration _configuration;
  final void Function(ThemeMode mode) _setAppearance;

  final _messages = <ChatMessage>[];

  /// What the provider is sent. It also holds the tool calls and their results,
  /// which are not shown.
  final _history = <LLMMessage>[];

  /// The message that is arriving, as an index into [_messages].
  int? _arriving;

  /// The running reply. A reply whose token is no longer this one was stopped
  /// and must not change anything.
  AICancellationToken? _token;
  SyzygyError? _error;

  List<ChatMessage> get messages => List.unmodifiable(_messages);
  bool get isReplying => _token != null;

  /// Why the last reply failed, or null.
  SyzygyError? get error => _error;

  /// Sends [text] and completes when the reply is over.
  Future<void> send(String text) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty || isReplying) return;
    _messages.add((isFromUser: true, text: trimmed));
    _history.add(LLMMessage.fromText(MessageRole.user, trimmed));
    await _run();
  }

  /// Sends the last message again, without repeating it in the list.
  Future<void> retry() async {
    final shown = _messages.lastIndexWhere((m) => m.isFromUser);
    if (shown < 0 || isReplying) return;
    final sent = _history.lastIndexWhere((m) => m.role == MessageRole.user);
    _messages.removeRange(shown + 1, _messages.length);
    _history.removeRange(sent + 1, _history.length);
    await _run();
  }

  /// Stops the reply and keeps what arrived.
  void stop() {
    final token = _token;
    if (token == null) return;
    _token = null;
    token.cancel();
    if (_arriving case final index?) {
      _history.add(
        LLMMessage.fromText(MessageRole.assistant, _messages[index].text),
      );
    }
    notifyListeners();
  }

  void clear() {
    _token?.cancel();
    _token = null;
    _arriving = null;
    _error = null;
    _messages.clear();
    _history.clear();
    notifyListeners();
  }

  @override
  void dispose() {
    _token?.cancel();
    _token = null;
    super.dispose();
  }

  Future<void> _run() async {
    final token = _token = AICancellationToken();
    _error = null;
    notifyListeners();
    AIError? failure;
    try {
      await _reply(token);
    } on AIError catch (error) {
      failure = error;
    } catch (_) {
      failure = const AIError(
        AIErrorCode.provider,
        'The assistant could not reply.',
      );
    }
    if (!identical(token, _token)) return;
    _error = failure?.toSyzygyError();
    _token = null;
    notifyListeners();
  }

  /// Streams the answer. The tool calls of each round are run and their results
  /// are sent back.
  Future<void> _reply(AICancellationToken token) async {
    final provider = _configuration.makeProvider();
    final used = _configuration.provider;
    final model = used == AssistantProvider.demo
        ? 'demo'
        : _configuration.model;
    for (var round = 0; ; round++) {
      final response = await _stream(
        provider,
        LLMRequest(
          model: model,
          messages: List.of(_history),
          tools: [
            if (used != AssistantProvider.custom) SetThemeTool.definition,
          ],
          cancellationToken: token,
        ),
      );
      if (response == null) return;
      if (response.toolCalls.isEmpty) {
        if (response.content.isNotEmpty) {
          _history.add(
            LLMMessage(role: MessageRole.assistant, parts: response.parts),
          );
        } else if (round == 0) {
          throw const AIError(
            AIErrorCode.invalidResponse,
            'The assistant sent an empty reply.',
          );
        }
        return;
      }
      if (round == maxToolRounds) {
        throw const AIError(
          AIErrorCode.invalidResponse,
          'The assistant used too many tools for one message.',
        );
      }
      _history
        ..add(
          LLMMessage(
            role: MessageRole.assistant,
            parts: response.parts,
            toolCalls: response.toolCalls,
          ),
        )
        ..addAll([
          for (final call in response.toolCalls)
            LLMMessage.toolResult(SetThemeTool.run(call, _setAppearance)),
        ]);
    }
  }

  /// Shows the text as it arrives. Null when the reply was stopped.
  Future<LLMResponse?> _stream(LLMProvider provider, LLMRequest request) async {
    _arriving = null;
    LLMResponse? response;
    await for (final event in provider.stream(request)) {
      if (!identical(request.cancellationToken, _token)) return null;
      switch (event) {
        case TextDelta(:final text):
          final index = _arriving ??= _messages.length;
          if (index == _messages.length) {
            _messages.add((isFromUser: false, text: text));
          } else {
            _messages[index] = (
              isFromUser: false,
              text: _messages[index].text + text,
            );
          }
          notifyListeners();
        case StreamDone():
          response = event.response;
        default:
          break;
      }
    }
    // It may have been stopped after the last event.
    return identical(request.cancellationToken, _token) ? response : null;
  }
}
