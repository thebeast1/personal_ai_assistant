# On-device or cloud model Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:executing-plans to implement this plan task-by-task.

**Goal:** Let users pick Gemma on the phone or Gemini in the cloud, with no forced download.

**Architecture:** `ActiveModel` opens whichever model is chosen. The cloud one is a
`flutter_edge_ai` `InferenceModel` backed by `firebase_ai`, so the agent, skills, MCP and
voice mode run on it unchanged. `ChatProvider` drives the choice, download and switch.

**Tech Stack:** flutter_edge_ai 2.9.1, flutter_edge_ai_agent 0.5.0, firebase_ai 5.3.0, firebase_app_check 0.5.3

**Spec:** docs/superpowers/specs/2026-12-22-model-choice-design.md

## Global Constraints

- Nothing large downloads until the user picks "On this phone".
- A phone conversation is never sent to the cloud: a switch starts a new conversation.
- `answer_source` must be in `prefsKeys` (`storage_injection.dart`).
- Cloud model: `gemini-3.5-flash-lite`, in `AppConstants`.
- All new text in English and Arabic.
- No debug App Check token in the code.

## Review Focus

- Picking Cloud halfway through a download: the download stops and its late result is ignored.
- Download fails: error with retry and the other option, never an endless loading screen.
- Several tool calls in one Gemini turn: all results go back together, signatures kept.
- Reply fails or is stopped before any text: the failed turn is not left in the history.
- Offline, limit reached and unverified app each show their own message.

### Task 1: Firebase AI and App Check

**Files:** `pubspec.yaml`, `lib/core/utils/app_constants.dart`

- [ ] Enable AI Logic with the Gemini Developer API on `khadeja-ai-assistant` (Spark plan).
- [ ] Register a debug App Check token for the test simulator.

### Task 2: Cloud model adapter

**Files:** create `lib/features/model_choice/data/cloud/{cloud_model,cloud_session,cloud_converters,cloud_model_exception}.dart`; test `test/features/model_choice/data/cloud/*_test.dart`

**Produces:**
- `typedef GeminiStream = Stream<GenerateContentResponse> Function(List<Content>)`
- `typedef GeminiFactory = GeminiStream Function(SessionRequest)`
- `CloudInferenceModel({GeminiFactory? gemini}) extends InferenceModel`
- `CloudSession(GeminiStream) extends InferenceModelSession with RawSdkResponseSession`
- `enum CloudErrorKind { offline, limitReached, notVerified, other }`, `CloudModelException(kind, message)`

- [ ] Tests: text/photo/WAV to parts; JSON schema to Gemini schema; text streams and is kept
  in history; tool calls reach `lastRawResponse`; two tool results go in one content; a
  failed turn is rolled back; each error kind is mapped; an `AgentSession` over the model
  loads a skill, runs an intent and answers.
- [ ] Implement; tests pass; commit.

### Task 3: Saved choice and opening the model

**Files:** create `lib/features/model_choice/domain/{enums/model_source,repositories/model_source_repository}.dart`, `lib/features/model_choice/data/{model_source_repository_impl,active_model}.dart`; modify `storage_injection.dart`, `injection.dart`, `agent_chat_data_source.dart`, `chat_data_source.dart`, `chat_repository*.dart`, `init_chat_params.dart`, `voice_session_data_source.dart`, `voice_prompts.dart`, `app_constants.dart`

**Produces:**
- `enum AnswerSource { onDevice, cloud }` with `static AnswerSource? parse(String?)`
- `ModelSourceRepository { Future<AnswerSource?> resolve(); Future<bool> isLocalModelInstalled(); Future<void> save(AnswerSource) }`
- `ActiveModel { AnswerSource? source; InferenceModel get model; Future<InferenceModel> open(AnswerSource, {onProgress}); void cancelDownload(); }`
- `InitChatParams({required AnswerSource source, required onProgress})`

- [ ] Tests: saved wins; installed without a saved choice is `onDevice`; neither is `null`;
  key in `prefsKeys`; prompts claim privacy only on the phone.
- [ ] Implement; tests pass; commit.

### Task 4: Provider and screens

**Files:** modify `chat_provider.dart`, `chat_entry.dart`, `chat_screen.dart`, `chat_widget.dart`, `loading_widget.dart`, `empty_chat_widget.dart`, `settings_drawer.dart`, `app_strings.dart`; create `lib/features/model_choice/presentation/widgets/model_choice_view.dart`

**Produces:** on `ChatProvider`: `AnswerSource? source`, `bool needsModelChoice`, `bool startFailed`, `Future<void> chooseSource(AnswerSource)`, `Future<bool> isLocalModelInstalled()`

- [ ] Provider tests: no choice shows the choice and starts nothing; choosing starts that
  source; switching clears the chat; failure sets `startFailed`; a late result from an
  abandoned start is ignored; a cloud error carries its kind.
- [ ] Widget tests: choice screen in English and Arabic; failed start; drawer switch with and
  without confirmation.
- [ ] Implement; tests pass; commit.

### Task 5: Check it for real

- [ ] `flutter analyze`, full test suite, Android and iOS builds.
- [ ] Simulator: choice screen, cloud text, photo, weather card, switch, and no model file downloaded.
