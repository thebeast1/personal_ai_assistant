import 'package:firebase_ai/firebase_ai.dart' as fb;
import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_edge_ai/engine.dart';

import '../../../../core/utils/app_constants.dart';
import 'cloud_converters.dart';
import 'cloud_session.dart';

/// Opens a connection to Gemini set up for one session.
typedef GeminiFactory = GeminiStream Function(SessionRequest request);

/// Gemini, through Firebase AI Logic, as a flutter_edge_ai model: the agent,
/// its skills and voice mode run on it as they do on Gemma.
final class CloudInferenceModel extends InferenceModel {
  /// Tests pass a [gemini] that never leaves the machine.
  CloudInferenceModel({GeminiFactory? gemini})
    : _gemini = gemini ?? firebaseGemini;

  final GeminiFactory _gemini;
  final _sessions = <CloudSession>[];

  /// How much of a chat is kept before the oldest messages are dropped. Far
  /// below Gemini's limit, so a long chat doesn't eat the free quota.
  @override
  int get maxTokens => 128000;

  /// Together with ModelType.gemma4, makes the chat hand its tools to the
  /// session and read calls from its raw response instead of from the text.
  @override
  ModelFileType get fileType => ModelFileType.litertlm;

  @override
  PreferredBackend? get activeBackend => null;

  @override
  InferenceModelSession? get session => null;

  @override
  List<InferenceModelSession> get engineSessions =>
      List.unmodifiable(_sessions);

  @override
  Future<InferenceModelSession> openEngineSession(
    SessionRequest request,
  ) async {
    final session = CloudSession(_gemini(request), onClosed: _sessions.remove);
    _sessions.add(session);
    return session;
  }

  @override
  Future<InferenceModelSession> createSession({
    double? temperature,
    int? randomSeed,
    int? topK,
    double? topP,
    String? loraPath,
    bool? enableVisionModality,
    bool? enableAudioModality,
    String? systemInstruction,
    bool enableThinking = false,
    List<Tool> tools = const [],
    int? maxOutputTokens,
  }) => throw UnsupportedError('Use openSession.');

  @override
  Future<void> closeModel() async {}
}

/// Gemini reasons before it answers and that counts as output, so it needs
/// room on top of the reply length the app asks for.
const _kThinkingRoom = 2048;

GeminiStream firebaseGemini(SessionRequest request) {
  final tools = request.tools;
  final model = fb.FirebaseAI.googleAI().generativeModel(
    model: AppConstants.cloudModel,
    systemInstruction: switch (request.systemInstruction) {
      final text? => fb.Content.system(text),
      null => null,
    },
    tools: tools.isEmpty
        ? null
        : [
            fb.Tool.functionDeclarations([
              for (final tool in tools) toDeclaration(tool),
            ]),
          ],
    generationConfig: fb.GenerationConfig(
      temperature: request.temperature,
      topK: request.topK,
      topP: request.topP,
      maxOutputTokens: switch (request.maxOutputTokens) {
        final cap? => cap + _kThinkingRoom,
        null => null,
      },
      thinkingConfig: fb.ThinkingConfig.withThinkingLevel(fb.ThinkingLevel.low),
    ),
  );
  return model.generateContentStream;
}

/// Lets Firebase check that requests come from this app; Firebase AI refuses
/// the rest. Called when the cloud model is first opened, so nobody who stays
/// on the phone's model contacts it.
///
/// Debug builds print a token to register in the Firebase console, under
/// App Check > Apps > Manage debug tokens.
Future<void> activateAppCheck() => FirebaseAppCheck.instance.activate(
  providerAndroid: kDebugMode
      ? const AndroidDebugProvider()
      : const AndroidPlayIntegrityProvider(),
  providerApple: kDebugMode
      ? const AppleDebugProvider()
      : const AppleAppAttestWithDeviceCheckFallbackProvider(),
);
