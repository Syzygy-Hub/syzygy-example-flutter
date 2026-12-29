import 'package:flutter/material.dart' show ThemeMode;
import 'package:syzygy_ai_flutter/syzygy_ai_flutter.dart';

/// The assistant's one tool: it changes the app's Appearance setting.
abstract final class SetThemeTool {
  static final definition = ToolDefinition(
    name: 'set_theme',
    description: 'Changes the appearance of this app.',
    inputSchema: JsonObject.from({
      'type': 'object',
      'properties': {
        'theme': {
          'type': 'string',
          'enum': [for (final mode in ThemeMode.values) mode.name],
        },
      },
      'required': ['theme'],
      'additionalProperties': false,
    }).value,
  );

  /// Runs [call]. An unknown tool or a bad argument changes nothing, and the
  /// result says so to the model.
  static ToolCallResult run(
    ToolCall call,
    void Function(ThemeMode mode) setAppearance,
  ) {
    ToolCallResult result(String content, {bool isError = false}) =>
        ToolCallResult(toolCallId: call.id, content: content, isError: isError);

    if (call.name != definition.name) {
      return result('There is no such tool.', isError: true);
    }
    final mode = ThemeMode.values
        .asNameMap()[call.arguments['theme']?.stringValue];
    if (mode == null) {
      return result('theme must be dark, light or system.', isError: true);
    }
    setAppearance(mode);
    return result('The theme is now ${mode.name}.');
  }
}
