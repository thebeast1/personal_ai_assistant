import 'package:flutter/services.dart';
import 'package:flutter_edge_ai/engine.dart';
import 'package:flutter_edge_ai_agent/flutter_edge_ai_agent.dart';
import 'package:flutter_edge_ai_speech/flutter_edge_ai_speech.dart';
import 'package:injectable/injectable.dart';

import '../../../../core/skills/agent_toolkit.dart';
import '../../../../core/tools/tool_registry.dart';
import '../../../speech/data/tts_data_source.dart';
import '../../domain/enums/voice_mode.dart';
import '../mappers/voice_event_mapper.dart';
import '../prompts/voice_prompts.dart';

/// One spoken conversation with Gemma, answered with the Inflect voice.
abstract class VoiceSessionDataSource {
  /// Gets the voice ready (downloading it the first time) and opens a new
  /// conversation in [mode].
  Future<void> open(VoiceMode mode, {void Function(int percent)? onProgress});

  /// Gemma hears [pcm] (16 kHz mono PCM16) and answers, spoken.
  Stream<VoiceEvent> runTurn(Uint8List pcm);

  Future<void> interrupt();

  /// Closes the conversation (not the model or the voice). Safe to repeat.
  Future<void> close();
}

@LazySingleton(as: VoiceSessionDataSource)
class VoiceSessionDataSourceImpl implements VoiceSessionDataSource {
  VoiceSessionDataSourceImpl({
    required this.tts,
    required this.toolRegistry,
    @ignoreParam AssetBundle? bundle,
  }) : _bundle = bundle ?? rootBundle;

  final TtsDataSource tts;
  final ToolRegistry toolRegistry;
  final AssetBundle _bundle;

  /// Spoken replies are short; this also bounds how long one takes.
  static const _kMaxOutputTokens = 256;

  /// Same as the chat's agent: a skill takes two or three round-trips.
  static const _kMaxIterations = 8;

  AgentSession? _agent;
  VoiceSession? _session;

  @override
  Future<void> open(
    VoiceMode mode, {
    void Function(int percent)? onProgress,
  }) async {
    await close();
    final synthesizer = await tts.loadSynthesizer(onProgress: onProgress);
    // The chat's model: already loaded, so this returns it.
    final model = await FlutterEdgeAi.getActiveModel(
      supportImage: true,
      supportAudio: true,
      maxTokens: 4096,
    );
    final conversation = mode == VoiceMode.conversation;
    final registry = SkillRegistry();
    if (conversation) {
      registry.addAll(await loadAppSkills(_bundle), selected: true);
    }
    final agent = await AgentSession.fromModel(
      model,
      registry: registry,
      // Practice has no skills; an explicit empty list, since null would
      // make the agent look for globally registered executors and throw.
      executors: conversation ? appSkillExecutors(toolRegistry) : const [],
      maxIterations: _kMaxIterations,
      modelType: ModelType.gemma4,
      supportImage: true,
      supportAudio: true,
      temperature: 1.0,
      topK: 64,
      topP: 0.95,
      maxOutputTokens: _kMaxOutputTokens,
      systemPromptTemplate: voiceSystemPrompt(mode),
    );
    _agent = agent;

    // Per turn, as VoiceSession.fromChat does: stopping one turn must not
    // un-stop an earlier one still draining.
    var cancelled = _Cancel();
    Stream<String> answer(String text, {Uint8List? wav}) {
      final token = cancelled = _Cancel();
      return agentReplyText(
        agent.ask(text, audioBytes: wav, isCancelled: () => token.value),
      );
    }

    _session = VoiceSession.custom(
      recognizer: _NoRecognizer(),
      responder: VoiceResponder(
        respond: answer,
        respondToAudio: (wav) => answer('', wav: wav),
        stop: () async {
          cancelled.value = true;
          await agent.chat.stopGeneration();
        },
      ),
      synthesizer: synthesizer,
      streamAudio: true,
    );
  }

  @override
  Stream<VoiceEvent> runTurn(Uint8List pcm) {
    final session = _session;
    if (session == null) {
      return Stream.error(StateError('Voice mode is not open.'));
    }
    return session.runAudioTurn(pcm);
  }

  @override
  Future<void> interrupt() async => _session?.interrupt();

  @override
  Future<void> close() async {
    final agent = _agent;
    _agent = null;
    _session = null;
    await agent?.close();
  }
}

class _Cancel {
  bool value = false;
}

/// [VoiceSession.runAudioTurn] never transcribes: Gemma hears the audio.
final class _NoRecognizer extends SpeechRecognizer {
  @override
  String? language;

  @override
  Future<String> transcribe(Uint8List pcm16kMono, {String? language}) =>
      throw UnsupportedError('Voice mode sends the audio to Gemma itself.');

  @override
  Future<void> closeModel() async {}
}
