import 'dart:convert';

import 'package:flutter_edge_ai/flutter_edge_ai.dart';
import 'package:flutter_edge_ai_agent/flutter_edge_ai_agent.dart';

import '../tools/tool_registry.dart';
import '../tools/tool_result.dart';

/// Lets agent skills run the app's own tools.
///
/// The agent only gives the model its four built-in tools, so an app tool is
/// reached as a native intent: a SKILL.md tells the model to call
/// `run_intent` with the tool's name as the intent, and this handler sends
/// that call to [ToolRegistry.dispatch]. Every tool in [registry] gets one,
/// under its own name (for example `get_current_time`).
Map<String, IntentHandler> toolIntentHandlers(ToolRegistry registry) => {
  for (final name in registry.names)
    name: (params) async =>
        toSkillResult(await registry.dispatch(
          FunctionCallResponse(name: name, args: params),
        )),
};

/// The [ToolResult] as the agent feeds it back to the model: the same JSON
/// the plain tool path sends, as text, or an error.
SkillResult toSkillResult(ToolResult result) => switch (result) {
  ToolSuccess(:final data) => TextResult(jsonEncode(data)),
  ToolFailure() => ErrorResult(jsonEncode(result.toModelResponse())),
};

/// The reverse of [toSkillResult], so the chat can show a tool's card (the
/// weather card, say) when the tool ran through a skill.
ToolResult toToolResult(SkillResult result) {
  if (result is ErrorResult) {
    final decoded = _decodeObject(result.message);
    return ToolFailure(
      code: decoded?['error'] as String? ?? 'skill_error',
      message: decoded?['message'] as String? ?? result.message,
    );
  }
  if (result is TextResult) {
    final decoded = _decodeObject(result.text);
    if (decoded != null) return ToolSuccess(decoded);
    return ToolSuccess({'result': result.text});
  }
  return const ToolFailure(
    code: 'unsupported_result',
    message: 'The skill returned something other than text.',
  );
}

Map<String, dynamic>? _decodeObject(String text) {
  try {
    final decoded = jsonDecode(text);
    return decoded is Map<String, dynamic> ? decoded : null;
  } on FormatException {
    return null;
  }
}
