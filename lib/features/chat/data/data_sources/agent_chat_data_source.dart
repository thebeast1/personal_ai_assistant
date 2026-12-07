import 'package:flutter/services.dart';
import 'package:flutter_edge_ai/engine.dart';
import 'package:flutter_edge_ai_agent/flutter_edge_ai_agent.dart';

import '../../../../core/skills/tool_intent_bridge.dart';
import '../../../../core/tools/tool_registry.dart';
import '../../../../core/utils/app_constants.dart';
import '../../domain/entities/chat_event.dart';
import 'agent_event_mapper.dart';
import 'chat_data_source.dart';

/// The [ChatDataSource] for agent-skills mode
/// ([AppConstants.useAgentSkills]): Gemma answers through
/// flutter_edge_ai_agent's [AgentSession] and reaches the app's tools only
/// through the skills in `assets/skills/`.
class AgentChatDataSourceImpl implements ChatDataSource {
  AgentChatDataSourceImpl({required this.toolRegistry, AssetBundle? bundle})
    : _bundle = bundle ?? rootBundle;

  final ToolRegistry toolRegistry;
  final AssetBundle _bundle;

  /// Every skill folder under `assets/skills/`. Each one is also listed in
  /// pubspec.yaml.
  static const skillNames = ['current-time', 'prayer-times'];

  /// Reply length cap, same as the plain chat without thinking.
  static const _kMaxOutputTokens = 1024;

  /// Model ↔ tool round-trips for one reply. A skill takes two or three
  /// (loadSkill, then runIntent and/or runSkill), so this is higher than the
  /// plain chat's 4.
  static const _kMaxIterations = 8;

  late InferenceModel _model;
  late SkillRegistry _skills;
  late AgentSession _agent;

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
    _agent = await _openSession();
  }

  /// Reads and parses every skill in [skillNames]. Throws a [StateError] when
  /// a SKILL.md names a different skill than its folder.
  Future<List<Skill>> loadSkills() async => [
    for (final folder in skillNames)
      _checkName(
        folder,
        parseSkillMd(
          await _bundle.loadString('assets/skills/$folder/SKILL.md'),
        ),
      ),
  ];

  static Skill _checkName(String folder, Skill skill) {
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
  static JsSkillSource jsSourceFor(Skill skill) => JsSkillSource.asset(
    'assets/skills/${skill.name}/scripts/${skill.scriptName}',
  );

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

  Future<AgentSession> _openSession() => AgentSession.fromModel(
    _model,
    registry: _skills,
    executors: [
      NativeIntentExecutor(handlers: toolIntentHandlers(toolRegistry)),
      JsSkillExecutor(sourceFor: jsSourceFor),
      TextSkillExecutor(),
    ],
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
