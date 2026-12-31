import 'package:syzygy_ai_flutter/syzygy_ai_flutter.dart';

/// Pretends to change a theme, and needs a yes before it runs.
class _ThemeTool extends AgentTool {
  const _ThemeTool();

  @override
  ToolDefinition get definition => ToolDefinition(
    name: 'set_theme',
    description: 'Pretends to set a theme',
    inputSchema: JsonObject.from({
      'type': 'object',
      'properties': {
        'theme': {
          'type': 'string',
          'enum': ['dark', 'light'],
        },
      },
    }).value,
  );

  @override
  bool get requiresApproval => true;

  @override
  Future<ToolResult> execute(JsonMap arguments) async => ToolResult(
    output: 'The theme would be ${arguments['theme']?.stringValue}.',
  );
}

/// Runs an [Agent] on the fake provider. The answer of [approve] stands in for
/// asking the user.
Future<String> runAgent({required bool approve}) async {
  Future<bool> approver(ToolCall call) async => approve;
  final ToolApprover answer = approver;
  final AgentProtocol agent = Agent(
    provider: const FakeLLMProvider(delayMs: 0),
    model: 'demo',
    approve: answer,
  );
  final AgentResult result = await agent.run(
    AgentRequest(
      input: 'dark mode, please',
      tools: const [_ThemeTool()],
      maxSteps: 3,
    ),
  );
  final AgentStopReason reason = result.stopReason;
  return [
    for (final AgentStep step in result.steps)
      '${step.toolCall.name}: ${_describe(step.status)}. ${step.result.output}',
    'Answer: ${result.finalAnswer}',
    'Stopped because: ${reason.name}',
  ].join('\n');
}

String _describe(AgentStepStatus status) =>
    status == AgentStepStatus.denied ? 'not approved' : status.name;

/// The kinds of value in a tool's arguments.
String describeJson() {
  final sample = JsonValue.parse(
    '{"name":"tea","cups":2,"hot":true,"sugar":null,"with":["milk"]}',
  );
  return [
    for (final MapEntry(:key, :value) in sample.objectValue!.entries)
      '$key: ${_kind(value)} ${value.stringify()}',
  ].join('\n');
}

String _kind(JsonValue value) => switch (value) {
  JsonNull() => 'null',
  JsonBool() => 'boolean',
  JsonNumber() => 'number',
  JsonString() => 'string',
  JsonArray() => 'array',
  JsonObject() => 'object',
};
