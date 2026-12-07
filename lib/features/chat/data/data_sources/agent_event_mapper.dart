import 'dart:developer';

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
        final name = switch (toolName) {
          AgentToolNames.runIntent => args['intent'],
          AgentToolNames.runSkill => args['skillName'],
          _ => null,
        };
        pending = name is String && name.trim().isNotEmpty ? name.trim() : null;
      case ToolResultEvent(:final result) when pending != null:
        yield ToolExecuted(pending, toToolResult(result));
        pending = null;
      case SkillLoadEvent(:final skillName, :final found):
        log('Agent loaded skill "$skillName" (found: $found)');
      case AgentErrorEvent(:final message):
        // Already fed back to the model, which explains it in the reply.
        log('Agent error: $message');
      case MaxIterationsEvent(:final iterations):
        log('Agent stopped after $iterations iterations');
      default:
        break;
    }
  }
}
