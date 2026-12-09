import 'package:flutter/foundation.dart';
import 'package:flutter_edge_ai_agent/flutter_edge_ai_agent.dart';

import '../../../../core/skills/tool_intent_bridge.dart';
import '../../domain/entities/chat_event.dart';

/// Turns the agent's [AgentEvent]s into the [ChatEvent]s the chat already
/// understands, so the screen works the same whichever path answered.
///
/// An app tool run through a skill arrives as a `runIntent` call followed by
/// its result; it becomes a [ToolExecuted] under the tool's own name (the
/// intent), so its card still shows. A JS skill (`runSkill`) becomes one under
/// the skill's name. Kept apart from the data source so it can be tested
/// without loading Gemma.
Stream<ChatEvent> agentToChatEvents(Stream<AgentEvent> events) async* {
  String? pending;
  await for (final event in events) {
    switch (event) {
      case TextChunkEvent(:final text) when text.isNotEmpty:
        yield TextChunk(text);
      case ToolCallEvent(:final toolName, :final args):
        debugPrint('Agent called $toolName $args');
        final name = switch (toolName) {
          AgentToolNames.runIntent => args['intent'],
          AgentToolNames.runSkill => args['skillName'],
          _ => null,
        };
        pending = name is String && name.trim().isNotEmpty ? name.trim() : null;
      case ToolResultEvent(:final result) when pending != null:
        debugPrint('Agent got ${_describe(result)}');
        yield ToolExecuted(pending, toToolResult(result));
        pending = null;
      case ToolResultEvent(:final result):
        debugPrint('Agent got ${_describe(result)}');
      case SkillLoadEvent(:final skillName, :final found):
        debugPrint('Agent loaded skill "$skillName" (found: $found)');
      case AgentErrorEvent(:final message):
        // Already fed back to the model, which explains it in the reply.
        debugPrint('Agent error: $message');
      case MaxIterationsEvent(:final iterations):
        debugPrint('Agent stopped after $iterations iterations');
      case EmptyAnswerEvent(:final skillName):
        debugPrint('Agent gave no answer after loading "$skillName"');
      default:
        break;
    }
  }
}

/// A short form of a tool's result for the console.
String _describe(SkillResult result) => switch (result) {
  TextResult(:final text) => 'text (${text.length} chars)',
  ErrorResult(:final message) => 'error: $message',
  _ => result.runtimeType.toString(),
};
