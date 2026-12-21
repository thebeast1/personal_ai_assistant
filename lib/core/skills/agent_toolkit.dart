import 'package:flutter/services.dart';
import 'package:flutter_edge_ai_agent/flutter_edge_ai_agent.dart';

import '../../features/mcp/data/mcp_hub.dart';
import '../tools/tool_registry.dart';
import 'tool_intent_bridge.dart';

/// The skills and executors the agent uses, shared by the chat and voice mode.

/// Every skill folder under `assets/skills/`. Each one is also listed in
/// pubspec.yaml.
const appSkillNames = [
  'current-time',
  'prayer-times',
  'weather',
  'app-settings',
];

/// Reads and parses every skill in [appSkillNames]. Throws a [StateError] when
/// a SKILL.md names a different skill than its folder.
Future<List<Skill>> loadAppSkills(AssetBundle bundle) async => [
  for (final folder in appSkillNames)
    _checkName(
      folder,
      parseSkillMd(await bundle.loadString('assets/skills/$folder/SKILL.md')),
    ),
];

Skill _checkName(String folder, Skill skill) {
  if (skill.name != folder) {
    throw StateError(
      'assets/skills/$folder/SKILL.md is named "${skill.name}"; '
      'the name must match its folder.',
    );
  }
  return skill;
}

/// Where a JS skill's page is: `assets/skills/<name>/scripts/<scriptName>`
/// (index.html unless its SKILL.md names another).
JsSkillSource jsSourceFor(Skill skill) => JsSkillSource.asset(
  'assets/skills/${skill.name}/scripts/${skill.scriptName}',
);

/// What runs a skill the model picked: the app's tools (intents), the JS
/// skills, text skills and, when given, the user's MCP servers.
List<SkillExecutor> appSkillExecutors(
  ToolRegistry toolRegistry, {
  McpHub? mcpHub,
}) => [
  NativeIntentExecutor(handlers: toolIntentHandlers(toolRegistry)),
  JsSkillExecutor(sourceFor: jsSourceFor),
  TextSkillExecutor(),
  if (mcpHub case final hub?) hub.executor,
];
