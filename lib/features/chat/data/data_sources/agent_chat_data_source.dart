import 'package:flutter/services.dart';
import 'package:flutter_edge_ai/engine.dart';
import 'package:flutter_edge_ai_agent/flutter_edge_ai_agent.dart';

import '../../../../core/skills/agent_toolkit.dart';
import '../../../../core/tools/tool_registry.dart';
import '../../../../core/utils/app_constants.dart';
import '../../../mcp/data/mcp_hub.dart';
import '../../domain/entities/chat_event.dart';
import 'agent_event_mapper.dart';
import 'chat_data_source.dart';

/// The [ChatDataSource] for agent-skills mode
/// ([AppConstants.useAgentSkills]): Gemma answers through
/// flutter_edge_ai_agent's [AgentSession] and reaches the app's tools only
/// through the skills in `assets/skills/` ([appSkillNames]), plus one skill per connected MCP
/// server ([McpHub.skills]).
class AgentChatDataSourceImpl implements ChatDataSource {
  AgentChatDataSourceImpl({
    required this.toolRegistry,
    this.mcpHub,
    AssetBundle? bundle,
  }) : _bundle = bundle ?? rootBundle;

  final ToolRegistry toolRegistry;

  /// The user's MCP servers. Null leaves MCP out.
  final McpHub? mcpHub;
  final AssetBundle _bundle;

  /// Reply length cap, same as the plain chat without thinking.
  static const _kMaxOutputTokens = 1024;

  /// Model ↔ tool round-trips for one reply. A skill takes two or three
  /// (loadSkill, then runIntent and/or runSkill), so this is higher than the
  /// plain chat's 4.
  static const _kMaxIterations = 8;

  late InferenceModel _model;
  late SkillRegistry _skills;
  late AgentSession _agent;

  /// The MCP skills now in [_skills], so the next session can swap them.
  List<String> _mcpSkillNames = const [];

  @override
  Future<void> init({required void Function(int percent) onProgress}) async {
    await FlutterEdgeAi.installModel(
          modelType: ModelType.gemma4,
          fileType: ModelFileType.litertlm,
        )
        .fromNetwork(AppConstants.gemmaURL, foreground: true)
        .withProgress(onProgress)
        .install();

    _model = await FlutterEdgeAi.getActiveModel(
      supportImage: true,
      supportAudio: true,
      maxTokens: 4096,
    );
    _skills = SkillRegistry()..addAll(await loadSkills(), selected: true);
    await mcpHub?.load();
    _agent = await _openSession();
  }

  /// The app's skills, read from [_bundle].
  Future<List<Skill>> loadSkills() => loadAppSkills(_bundle);

  @override
  Stream<ChatEvent> send({required Message message}) => agentToChatEvents(
    _agent.ask(
      message.text,
      imageBytes: message.imageBytes,
      audioBytes: message.audioBytes,
    ),
  );

  @override
  Future<void> reset() async {
    await _agent.close();
    _agent = await _openSession();
  }

  /// The agent folds the model's reasoning into its answer, so thinking mode
  /// can't be offered here.
  @override
  Future<void> setThinking({required bool enabled}) async {
    if (!enabled) return;
    throw UnsupportedError('Thinking mode is off while agent skills are on.');
  }

  /// Puts the MCP servers' current skills in [_skills]. The skill list is
  /// part of the system prompt, so a server added or changed shows up from
  /// the next session on (a cleared chat).
  void _syncMcpSkills() {
    final hub = mcpHub;
    if (hub == null) return;
    _mcpSkillNames.forEach(_skills.remove);
    final skills = hub.skills;
    _skills.addAll(skills, selected: true);
    _mcpSkillNames = [for (final skill in skills) skill.name];
  }

  Future<AgentSession> _openSession() {
    _syncMcpSkills();
    return AgentSession.fromModel(
      _model,
      registry: _skills,
      executors: appSkillExecutors(toolRegistry, mcpHub: mcpHub),
      maxIterations: _kMaxIterations,
      modelType: ModelType.gemma4,
      supportImage: true,
      supportAudio: true,
      temperature: 1.0,
      topK: 64,
      topP: 0.95,
      maxOutputTokens: _kMaxOutputTokens,
      systemPromptTemplate: AppConstants.agentSystemPrompt,
    );
  }
}
