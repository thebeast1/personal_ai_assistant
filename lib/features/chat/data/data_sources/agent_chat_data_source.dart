import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_edge_ai/engine.dart';
import 'package:flutter_edge_ai_agent/flutter_edge_ai_agent.dart';

import '../../../../core/skills/agent_toolkit.dart';
import '../../../../core/tools/tool_registry.dart';
import '../../../../core/utils/app_constants.dart';
import '../../../mcp/data/mcp_hub.dart';
import '../../../mcp/data/mcp_server_skills.dart';
import '../../../mcp/data/mcp_tool_selector.dart';
import '../../../model_choice/data/active_model.dart';
import '../../../model_choice/domain/enums/answer_source.dart';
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
    required this.activeModel,
    this.mcpHub,
    this.mcpToolSelector,
    AssetBundle? bundle,
  }) : _bundle = bundle ?? rootBundle;

  final ToolRegistry toolRegistry;
  final ActiveModel activeModel;

  /// The user's MCP servers. Null leaves MCP out.
  final McpHub? mcpHub;

  /// Narrows a big MCP server's skill to the tools that fit each request.
  /// Null lists every tool.
  final McpToolSelector? mcpToolSelector;

  /// [mcpToolSelector] while the phone's model answers. The cloud one copes
  /// with every tool, and picking would download an embedding model.
  McpToolSelector? get _selector =>
      activeModel.isCloud ? null : mcpToolSelector;
  final AssetBundle _bundle;

  /// Reply length cap, same as the plain chat without thinking.
  static const _kMaxOutputTokens = 1024;

  /// Model ↔ tool round-trips for one reply. A skill takes two or three
  /// (loadSkill, then runIntent and/or runSkill), so this is higher than the
  /// plain chat's 4.
  static const _kMaxIterations = 8;

  final _starts = StartQueue();
  late SkillRegistry _skills;
  AgentSession? _open;
  AgentSession get _agent =>
      _open ?? (throw StateError('The chat is not open.'));

  /// The MCP skills now in [_skills], so the next session can swap them.
  List<String> _mcpSkillNames = const [];

  /// The user's previous message, so a short follow-up ("and tomorrow?")
  /// is matched together with what it follows.
  String _previousRequest = '';

  bool _indexing = false;

  @override
  Future<void> init({
    required AnswerSource source,
    required void Function(int percent) onProgress,
  }) => _starts.run((cancelToken) async {
    await _open?.close();
    _open = null;
    _previousRequest = '';
    _mcpSkillNames = const [];
    await activeModel.open(
      source,
      onProgress: onProgress,
      cancelToken: cancelToken,
    );
    _skills = SkillRegistry()..addAll(await loadSkills(), selected: true);
    await mcpHub?.load();
    _open = await _openSession();
  });

  /// The app's skills, read from [_bundle].
  Future<List<Skill>> loadSkills() => loadAppSkills(_bundle);

  @override
  Stream<ChatEvent> send({required Message message}) async* {
    await _narrowMcpSkills(message.text);
    yield* agentToChatEvents(
      _agent.ask(
        message.text,
        imageBytes: message.imageBytes,
        audioBytes: message.audioBytes,
      ),
    );
  }

  @override
  Future<void> reset() async {
    await _agent.close();
    _previousRequest = '';
    _open = await _openSession();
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

  /// Rebuilds each MCP skill in [_skills] for [text]: a server with more
  /// tools than the selector shows lists only the closest ones when the
  /// model loads its skill. Only the instructions change, so the session's
  /// system prompt (built from the descriptions) stays valid.
  Future<void> _narrowMcpSkills(String text) async {
    final hub = mcpHub;
    final selector = _selector;
    if (hub == null || selector == null || _mcpSkillNames.isEmpty) return;
    _indexMcpTools();
    final request = [
      _previousRequest,
      text,
    ].where((t) => t.trim().isNotEmpty).join('\n');
    if (text.trim().isNotEmpty) _previousRequest = text;

    final picks = <String, Set<String>>{};
    if (request.isNotEmpty) {
      for (final server in hub.servers) {
        if (!server.enabled) continue;
        final picked = await selector.pick(
          _enabledTools(server),
          request: request,
        );
        if (picked != null) picks[server.url] = picked;
      }
    }
    // Rebuilt even with no picks, so the last request's narrowing is undone.
    final names = _mcpSkillNames.toSet();
    for (final skill in mcpServerSkills(
      hub.servers,
      notes: hub.notes,
      onlyTools: picks,
    )) {
      if (names.contains(skill.name)) _skills.add(skill, selected: true);
    }
  }

  /// Embeds, in the background, the tools of every server too big to list
  /// in full. Until it ends those servers list all their tools.
  void _indexMcpTools() {
    final hub = mcpHub;
    final selector = _selector;
    if (hub == null || selector == null || _indexing) return;
    final tools = [
      for (final server in hub.servers)
        if (server.enabled && selector.needsSelection(_enabledTools(server)))
          ..._enabledTools(server),
    ];
    if (tools.isEmpty) return;
    _indexing = true;
    unawaited(
      selector
          .index(tools)
          .catchError((Object e) => debugPrint('MCP tool indexing failed: $e'))
          .whenComplete(() => _indexing = false),
    );
  }

  static List<McpTool> _enabledTools(McpServerConfig server) => [
    for (final tool in server.tools)
      if (tool.enabled) tool,
  ];

  Future<AgentSession> _openSession() {
    _syncMcpSkills();
    _indexMcpTools();
    return AgentSession.fromModel(
      activeModel.model,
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
      systemPromptTemplate: activeModel.isCloud
          ? AppConstants.forCloud(AppConstants.agentSystemPrompt)
          : AppConstants.agentSystemPrompt,
    );
  }
}
