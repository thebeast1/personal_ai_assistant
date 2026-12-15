# Voice Mode Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** A hands-free English voice conversation with Khadeja (modes: conversation and English practice), fully on device.

**Architecture:** A new `lib/features/voice/` feature in the project's clean architecture. Data wraps `record` (mic stream), Silero VAD, an `AgentSession` and the package's `VoiceSession.custom` (`runAudioTurn`, `streamAudio: true`, Inflect). A `VoiceProvider` state machine drives listening → thinking → speaking through use cases only; the mic is stopped for each turn and restarted when she has finished speaking.

**Tech Stack:** Flutter, flutter_edge_ai 2.9.1, flutter_edge_ai_agent 0.5.0, flutter_edge_ai_speech 0.7.4, record ^7.2.0, audioplayers, provider, get_it + injectable, dartz, new: wakelock_plus.

**Spec:** `docs/superpowers/specs/2026-12-15-voice-mode-design.md`

## Global Constraints

- Clean architecture is the owner's top requirement: presentation → domain ← data. The provider uses use cases only; `domain/` imports no Flutter and no `flutter_edge_ai*` / `record` types.
- English only: replies are spoken with Inflect-Nano-v2; voice instructions tell her to reply in English.
- Replies: 1–3 short spoken sentences, plain text, no markdown, no lists, no emoji.
- Practice mode: no tools; she leads (ends most replies with a question); corrects grammar/word mistakes by recasting inside her reply, no explanation unless asked; adapts to the user's level.
- Conversation mode: the app's built-in skills (`current-time`, `prayer-times`) on. MCP is not included in voice mode.
- The mic is off from the end of an utterance until her last reply chunk has played. Interrupting is a button.
- Reading speed (`SpeechRate.playbackRate`) applies to reply playback.
- Screen stays awake while voice mode is open (`wakelock_plus`).
- New prefs key `voice_mode` MUST be added to `prefsKeys` in `lib/core/services/storage_injection.dart`.
- All UI strings in `AppStrings`, English and Arabic.
- After any DI change: `dart run build_runner build --delete-conflicting-outputs`.
- Commits: never add a `Co-Authored-By` trailer.
- Every task ends with `dart analyze` showing no issues and `flutter test` passing.

## Review Focus

1. **User talks while she thinks or speaks** → nothing is sent; the mic is not even listening (Task 7: `ignores speech outside listening`).
2. **Empty reply** (turn completes with no audio) → straight back to listening, no hang (Task 7: `empty reply returns to listening`).
3. **Turn fails mid-reply** → playback queue cleared, error shown, back to listening (Task 7: `turn error clears queue and listens again`).
4. **Screen closed or app backgrounded mid-turn** → turn interrupted, mic stopped, session closed (Task 7: `end during thinking interrupts and closes`; Task 8: lifecycle test).
5. **End tapped while Inflect is still downloading** → when preparation finishes, nothing starts listening (Task 7: `end while preparing never listens`).

---

### Task 1: Domain layer

**Files:**
- Create: `lib/features/voice/domain/enums/voice_mode.dart`
- Create: `lib/features/voice/domain/entities/voice_turn_event.dart`
- Create: `lib/features/voice/domain/entities/voice_activity.dart`
- Create: `lib/features/voice/domain/repositories/voice_repository.dart`
- Create: `lib/features/voice/domain/use_cases/{start_voice_session,listen,run_voice_turn,interrupt_voice_turn,end_voice_session,get_voice_mode,change_voice_mode}_use_case.dart`
- Modify: `lib/core/network/error/failure.dart` (add two failures)
- Test: `test/features/voice/domain/voice_mode_test.dart`, `test/features/voice/domain/voice_use_cases_test.dart`

**Interfaces:**
- Produces:
  - `enum VoiceMode { conversation, practice; static VoiceMode? parse(String? name) }`
  - `sealed class VoiceTurnEvent`; `VoiceReplyText(String text)`; `VoiceReplyAudio(Uint8List pcm, {required int sampleRate, required bool isFinal})`; `VoiceTurnEnded({required bool interrupted})`
  - `sealed class VoiceActivity`; `SpeechStarted()`; `SpeechEnded(Uint8List pcm)` (16 kHz mono PCM16)
  - `class MicrophoneFailure extends Failure` (message `'Microphone permission was denied.'`), `class VoiceSetupFailure extends Failure` (ctor `VoiceSetupFailure({this.error})`, message `error ?? 'Voice mode could not start.'`)
  - `abstract class VoiceRepository`:
    - `Future<Either<Failure, Unit>> start({required VoiceMode mode, void Function(int percent)? onProgress})` — checks mic permission, loads Inflect, opens the session
    - `Stream<VoiceActivity> listen()` — starts the mic; cancelling the subscription stops it
    - `Stream<VoiceTurnEvent> runTurn(Uint8List pcm)` — errors come through the stream
    - `Future<Either<Failure, Unit>> interrupt()`, `Future<Either<Failure, Unit>> end()`
    - `VoiceMode get savedMode`, `Future<Either<Failure, Unit>> saveMode(VoiceMode mode)`
  - Use cases (`@injectable`, field `voiceRepository`):
    - `StartVoiceSessionUseCase implements UseCase<Unit, StartVoiceParams>`; `class StartVoiceParams { final VoiceMode mode; final void Function(int)? onProgress; }`
    - `ListenUseCase { Stream<VoiceActivity> call() }`, `RunVoiceTurnUseCase { Stream<VoiceTurnEvent> call(Uint8List pcm) }` (streaming: no `Either`, like `SendMessageUseCase`)
    - `InterruptVoiceTurnUseCase`, `EndVoiceSessionUseCase implements UseCase<Unit, NoParams>`
    - `GetVoiceModeUseCase { VoiceMode call() }`, `ChangeVoiceModeUseCase implements UseCase<Unit, VoiceMode>`

- [ ] **Step 1: Write the failing tests**
  - `voice_mode_test.dart`: `parse('practice') == VoiceMode.practice`; `parse('conversation') == VoiceMode.conversation`; `parse(null) == null`; `parse('nope') == null`.
  - `voice_use_cases_test.dart` with a `_FakeVoiceRepository` recording calls: each use case forwards to the matching repository member with the same arguments and returns its result (`start` receives `mode` and the same `onProgress`; `runTurn` receives the same `pcm` bytes).
- [ ] **Step 2: Run** `flutter test test/features/voice/domain` — expected: FAIL (files missing).
- [ ] **Step 3: Implement** the files above with exactly those names. `domain/` imports only `dart:typed_data`, `dartz`, `injectable` and core (`Failure`, `UseCase`, `NoParams`).
- [ ] **Step 4: Run** `flutter test test/features/voice/domain` — expected: PASS. `dart analyze` — no issues.
- [ ] **Step 5: Commit** `feat(voice): add the voice mode domain layer`

---

### Task 2: Saved voice mode (local data source)

**Files:**
- Create: `lib/features/voice/data/data_sources/voice_settings_local_data_source.dart`
- Modify: `lib/core/services/storage_injection.dart` (add key to `prefsKeys`)
- Test: `test/features/voice/data/voice_settings_local_data_source_test.dart`, `test/core/services/storage_injection_test.dart`

**Interfaces:**
- Produces: `abstract class VoiceSettingsLocalDataSource { VoiceMode read(); Future<void> save(VoiceMode mode); }`; `@LazySingleton(as: VoiceSettingsLocalDataSource) class VoiceSettingsLocalDataSourceImpl` with `static const voiceModeKey = 'voice_mode'`, taking `SharedPreferencesWithCache` like `AppSettingsLocalDataSourceImpl`. Default when unset or unknown: `VoiceMode.conversation`.

- [ ] **Step 1: Write the failing tests**: unset → `conversation`; after `save(practice)`, `read() == practice`; stored `'garbage'` → `conversation`. In `storage_injection_test.dart`, add: reading `VoiceSettingsLocalDataSourceImpl.voiceModeKey` from real in-memory prefs built with `prefsKeys` does not throw.
- [ ] **Step 2: Run** both test files — expected: FAIL.
- [ ] **Step 3: Implement** the data source; add `VoiceSettingsLocalDataSourceImpl.voiceModeKey` to `prefsKeys`.
- [ ] **Step 4: Run** the tests — expected: PASS.
- [ ] **Step 5: Commit** `feat(voice): save the chosen voice mode`

---

### Task 3: Share Inflect and the app's agent toolkit

Voice mode must reuse the loaded Inflect voice and the same skills/executors as the chat, not duplicate them.

**Files:**
- Modify: `lib/features/speech/data/tts_data_source.dart`
- Create: `lib/core/skills/agent_toolkit.dart`
- Modify: `lib/features/chat/data/data_sources/agent_chat_data_source.dart`
- Test: `test/core/skills/agent_toolkit_test.dart` (move the existing skill-loading tests here if any exist for `loadSkills`)

**Interfaces:**
- Produces:
  - On `TtsDataSource`: `Future<SpeechSynthesizer> loadSynthesizer({void Function(int percent)? onProgress})` — the same cached `_synthesizer` future `synthesizeWav` uses (one Inflect load for the whole app).
  - In `agent_toolkit.dart`: `const appSkillNames = ['current-time', 'prayer-times']`; `Future<List<Skill>> loadAppSkills(AssetBundle bundle)` (with the existing folder-name check); `List<SkillExecutor> appSkillExecutors(ToolRegistry registry, {McpHub? mcpHub})` returning the four executors the chat uses today. Use the agent package's real executor base type name.
  - `AgentChatDataSourceImpl` uses these; its `skillNames` / `loadSkills` / `jsSourceFor` move or delegate (keep public names used by existing tests working, or update those tests).

- [ ] **Step 1: Write the failing test**: `loadAppSkills` with a fake `AssetBundle` returns skills named `current-time` and `prayer-times`, and throws `StateError` when a SKILL.md's name differs from its folder.
- [ ] **Step 2: Run** `flutter test test/core/skills/agent_toolkit_test.dart` — expected: FAIL.
- [ ] **Step 3: Implement** the toolkit and `loadSynthesizer`; switch `AgentChatDataSourceImpl` to them without changing its behaviour.
- [ ] **Step 4: Run** `flutter test` (whole suite) — expected: PASS, including the existing chat and speech tests.
- [ ] **Step 5: Commit** `refactor: share Inflect and the agent toolkit with voice mode`

---

### Task 4: Microphone and voice activity data sources

**Files:**
- Create: `lib/features/voice/data/data_sources/microphone_data_source.dart`
- Create: `lib/features/voice/data/data_sources/utterance_buffer.dart`
- Create: `lib/features/voice/data/data_sources/voice_activity_data_source.dart`
- Test: `test/features/voice/data/utterance_buffer_test.dart`, `test/features/voice/data/voice_activity_data_source_test.dart`

**Interfaces:**
- Produces:
  - `abstract class MicrophoneDataSource { Future<bool> hasPermission(); Stream<Uint8List> stream(); }` — `stream()` calls `AudioRecorder.startStream(RecordConfig(encoder: AudioEncoder.pcm16bits, sampleRate: 16000, numChannels: 1, echoCancel: true, noiseSuppress: true, autoGain: true))`; cancelling the returned stream stops the recorder. `@LazySingleton(as:)` impl.
  - `class UtteranceBuffer { void add(Uint8List chunk); Uint8List take(int startSample, int endSample); }` — keeps bytes from the stream's first sample; `take` returns bytes `[2*start, 2*end)` (clamped to what was received) and drops everything before `2*end`, keeping absolute sample indices valid.
  - `abstract class VoiceActivityDataSource { Stream<VoiceActivity> listen(Stream<Uint8List> pcm); }` — `VoiceActivityDetector.create()` once (cached), then `detect` on a broadcast copy of `pcm` while feeding the same chunks to a fresh `UtteranceBuffer`; maps `VadSpeechStart` → `SpeechStarted()`, `VadSpeechEnd(startSample, endSample)` → `SpeechEnded(buffer.take(start, end))`. Injected detector factory so tests can use a fake `detect`.

- [ ] **Step 1: Write the failing tests**
  - `UtteranceBuffer`: chunks `[0..9]` then `[10..19]` (as 2-byte samples) → `take(3, 12)` returns samples 3–11; a following `take(15, 18)` returns 15–17; `take` past the end clamps.
  - `VoiceActivityDataSource` with a fake detector emitting `VadSpeechStart(2)` then `VadSpeechEnd(2, 6, …)` over a 10-sample input → emits `SpeechStarted`, then `SpeechEnded` with exactly samples 2–5.
- [ ] **Step 2: Run** the two tests — expected: FAIL.
- [ ] **Step 3: Implement** the three files. The microphone data source is a thin adapter over `record` and is checked on a device (Task 9), not unit-tested.
- [ ] **Step 4: Run** the tests — expected: PASS.
- [ ] **Step 5: Commit** `feat(voice): listen with the mic and detect the end of speech`

---

### Task 5: Voice session data source and event mapper

**Files:**
- Create: `lib/features/voice/data/prompts/voice_prompts.dart`
- Create: `lib/features/voice/data/mappers/voice_event_mapper.dart`
- Create: `lib/features/voice/data/data_sources/voice_session_data_source.dart`
- Test: `test/features/voice/data/voice_event_mapper_test.dart`, `test/features/voice/data/voice_session_data_source_test.dart`

**Interfaces:**
- Consumes: `TtsDataSource.loadSynthesizer`, `loadAppSkills`, `appSkillExecutors` (Task 3); `VoiceMode`, `VoiceTurnEvent` (Task 1).
- Produces:
  - `String voiceSystemPrompt(VoiceMode mode)` — `AppConstants.agentSystemPrompt` (keeps `__SKILLS__`) plus the voice rules from Global Constraints; practice adds the tutor rules.
  - `Stream<VoiceTurnEvent> toVoiceTurnEvents(Stream<VoiceEvent> events)`: `VoiceReplyTextEvent` → `VoiceReplyText`; `VoiceReplyAudioEvent` → `VoiceReplyAudio(pcm, sampleRate, isFinal)`; `VoiceTurnCompleteEvent` → `VoiceTurnEnded(interrupted: false)`; `VoiceTurnInterruptedEvent` → `VoiceTurnEnded(interrupted: true)`; `VoiceTranscriptEvent` dropped.
  - `Stream<String> agentReplyText(Stream<AgentEvent> events)` — the `TextChunkEvent` texts, non-empty only.
  - `abstract class VoiceSessionDataSource { Future<void> open(VoiceMode mode, {void Function(int)? onProgress}); Stream<VoiceEvent> runTurn(Uint8List pcm); Future<void> interrupt(); Future<void> close(); }`
  - Impl: `open` → `loadSynthesizer(onProgress)`; `FlutterEdgeAi.getActiveModel(supportImage: true, supportAudio: true, maxTokens: 4096)` (the chat's model; verify it returns the already-loaded instance, not a second copy); `AgentSession.fromModel` with the chat's sampling settings, `systemPromptTemplate: voiceSystemPrompt(mode)`, `maxOutputTokens: 256`; conversation: `registry` with `loadAppSkills` selected and `appSkillExecutors(registry)` (no MCP); practice: empty registry, no executors. Then `VoiceSession.custom(recognizer: …, responder: VoiceResponder(respond: (t) => agentReplyText(agent.ask(t, isCancelled: …)), respondToAudio: (wav) => agentReplyText(agent.ask('', audioBytes: wav, isCancelled: …)), stop: () async { cancel token; await agent.chat.stopGeneration(); }), synthesizer: inflect, streamAudio: true)`. Use a per-turn cancel token, as the package's `fromChat` does. `runAudioTurn` ignores the recognizer: pass a minimal private `SpeechRecognizer` subclass that throws `UnsupportedError` if called. `close` closes the agent session (not the model, not Inflect).

- [ ] **Step 1: Write the failing tests**: mapper cases above, one per event type; `agentReplyText` keeps only non-empty `TextChunkEvent` text in order and ignores tool events; `voiceSystemPrompt` for both modes still contains `__SKILLS__` and contains `English`; the practice prompt differs from the conversation prompt.
- [ ] **Step 2: Run** the tests — expected: FAIL.
- [ ] **Step 3: Implement** the three files. The data source's model-loading path is checked on a device (Task 9).
- [ ] **Step 4: Run** the tests — expected: PASS.
- [ ] **Step 5: Commit** `feat(voice): run a spoken turn through the agent and Inflect`

---

### Task 6: Repository and DI

**Files:**
- Create: `lib/features/voice/data/repositories/voice_repository_impl.dart`
- Modify: generated `lib/core/services/injection.config.dart` (via build_runner)
- Test: `test/features/voice/data/voice_repository_impl_test.dart`

**Interfaces:**
- Consumes: the data sources from Tasks 2, 4, 5.
- Produces: `@LazySingleton(as: VoiceRepository) class VoiceRepositoryImpl`.
  - `start`: `hasPermission()` false → `Left(MicrophoneFailure())`; `open` throws → `Left(VoiceSetupFailure(error: e.toString()))`; else `Right(unit)`.
  - `listen()` → `voiceActivity.listen(microphone.stream())`.
  - `runTurn(pcm)` → `toVoiceTurnEvents(session.runTurn(pcm))`.
  - `interrupt`/`end` → `Right(unit)`, or `Left(VoiceSetupFailure(...))` if they throw. `end` also never throws when called twice.
  - `savedMode` / `saveMode` → the settings data source; `saveMode` failure → `Left(CacheFailure())`.

- [ ] **Step 1: Write the failing tests** with fake data sources for each bullet above.
- [ ] **Step 2: Run** — expected: FAIL.
- [ ] **Step 3: Implement**; run `dart run build_runner build --delete-conflicting-outputs`.
- [ ] **Step 4: Run** `flutter test` — expected: PASS. `dart analyze` — no issues.
- [ ] **Step 5: Commit** `feat(voice): add the voice repository`

---

### Task 7: VoiceProvider (state machine)

**Files:**
- Create: `lib/features/voice/presentation/provider/voice_provider.dart`
- Test: `test/features/voice/presentation/voice_provider_test.dart`

**Interfaces:**
- Consumes: all Task 1 use cases.
- Produces:
  - `enum VoiceStatus { idle, preparing, listening, thinking, speaking }`
  - `class VoiceProvider extends ChangeNotifier`, ctor with optional named use cases (lazy `sl<…>()` fallback, like `AppSettingsProvider`), plus `double Function()? playbackRate` (default `sl<AppSettingsRepository>().current.speechRate.playbackRate`), `Future<void> Function(Uint8List wav, double rate)? play` (awaits until the clip finishes), `Future<void> Function()? stopPlayback`.
  - State: `VoiceStatus status`, `VoiceMode mode` (initially `GetVoiceModeUseCase()`), `int? downloadProgress`, `String captions` (current reply text), `Failure? failure` (last error, cleared on the next turn).
  - Methods: `Future<void> start()`, `Future<void> interrupt()`, `Future<void> end()`, `Future<void> setMode(VoiceMode mode)` (only while `listening`; ends and restarts the session in the new mode and saves it).
- Behaviour:
  - `start`: `preparing` → `StartVoiceSessionUseCase(mode, onProgress)`; `Left` → `idle` with `failure`; `Right` → `_listen()`.
  - `_listen`: `listening`; subscribe to `ListenUseCase()`. On `SpeechEnded(pcm)`: cancel the listen subscription (mic off), `thinking`, clear `captions`, run `RunVoiceTurnUseCase(pcm)`.
  - Turn events: `VoiceReplyText` appends to `captions`; non-empty `VoiceReplyAudio` → enqueue `pcmToWav(pcm, sampleRate)`; first queued chunk → `speaking`; chunks play strictly in order with `play(wav, playbackRate())`. `VoiceTurnEnded` or stream done → when the queue has drained, `_listen()` again. Stream error → `failure`, clear queue, `stopPlayback()`, `_listen()`.
  - `interrupt`: only in `thinking`/`speaking`: `InterruptVoiceTurnUseCase`, clear queue, `stopPlayback()`, `_listen()`.
  - `end`: from any state: cancel subscriptions, clear queue, `stopPlayback()`, interrupt if a turn is running, `EndVoiceSessionUseCase`, `idle`. A pending `start` that completes after `end` must not listen (use a generation counter, like `SpeechProvider._request`).

- [ ] **Step 1: Write the failing tests** (fake use cases with controllable streams; fake `play` that completes on demand):
  - `start goes preparing then listening` (and passes the saved mode to `StartVoiceSessionUseCase`)
  - `start failure returns to idle with the failure`
  - `speech end stops listening and starts a turn` (listen subscription cancelled; `RunVoiceTurnUseCase` got the pcm)
  - `ignores speech outside listening` — while `thinking`, a `SpeechEnded` from a stale stream does not start a second turn
  - `reply text builds captions`
  - `audio chunks play in order at the saved rate` — two chunks, second `play` starts only after the first completes; rate passed is `playbackRate()`
  - `turn end after playback returns to listening`
  - `empty reply returns to listening`
  - `turn error clears queue and listens again` — `stopPlayback` called, `failure` set, `status == listening`
  - `interrupt while speaking stops playback and listens`
  - `end during thinking interrupts and closes` — interrupt + end use cases called, `status == idle`, no listen subscription active
  - `end while preparing never listens`
  - `setMode only while listening` — ignored in `thinking`; in `listening` saves the mode and restarts with it
- [ ] **Step 2: Run** `flutter test test/features/voice/presentation/voice_provider_test.dart` — expected: FAIL.
- [ ] **Step 3: Implement** `VoiceProvider`.
- [ ] **Step 4: Run** — expected: PASS. `dart analyze` — no issues.
- [ ] **Step 5: Commit** `feat(voice): drive the voice conversation with VoiceProvider`

---

### Task 8: Voice screen, strings and entry point

**Files:**
- Create: `lib/features/voice/presentation/voice_screen.dart`
- Create: `lib/features/voice/presentation/widgets/{voice_orb,voice_captions,voice_controls,voice_mode_switch}.dart`
- Modify: `lib/features/chat/presentation/widgets/chat_input_bar.dart` (voice mode button next to the mic)
- Modify: `pubspec.yaml` (`flutter pub add wakelock_plus`), `lib/core/localization/app_strings.dart`
- Test: `test/features/voice/presentation/voice_screen_test.dart`, update `test/features/chat/...` input bar tests if they count buttons

**Interfaces:**
- Consumes: `VoiceProvider` (Task 7).
- Produces `AppStrings` getters (English / Arabic): `voiceMode` ("Voice mode" / "الوضع الصوتي"), `voiceConversation` ("Conversation" / "محادثة"), `voicePractice` ("English practice" / "تمرين إنجليزي"), `voiceListening` ("Listening…" / "بتسمعك…"), `voiceThinking` ("Thinking…" / "بتفكر…"), `voiceSpeaking` ("Speaking…" / "بتتكلم…"), `voicePreparing` ("Preparing the voice…" / "بنجهز الصوت…"), `voiceStop` ("Stop" / "قاطعها"), `voiceEnd` ("End" / "إنهاء"), `voiceMicDenied` ("Allow the microphone in Settings to use voice mode." / "اسمح للتطبيق بالمايك من الإعدادات عشان تستخدم الوضع الصوتي."), `voiceFailed` ("Voice mode couldn't start." / "الوضع الصوتي مقدرش يبدأ."), `voiceTurnFailed` ("Sorry, something went wrong. Try again." / "حصلت مشكلة، جرب تاني."), `voiceRetry` ("Try again" / "جرب تاني"). Use the file's existing Arabic register; adjust wording to match it.
- Produces: `VoiceScreen` (route pushed from the input bar with its own `ChangeNotifierProvider<VoiceProvider>`), calling `start()` on open and `end()` on dispose. Default `play` uses `audioplayers` `BytesSource` + `setPlaybackRate` (after `play`, as `SpeechProvider` does) and completes on `onPlayerComplete`.
- Layout per the spec sketch: `VoiceModeSwitch` (SegmentedButton Conversation | Practice, enabled only when `listening`), `VoiceOrb` (animated per status; shows the download ring while `preparing`), status label, `VoiceCaptions`, `VoiceControls` (big **Stop** enabled in `thinking`/`speaking`, big **End** always; End pops the route). Failure shows `voiceMicDenied` / `voiceFailed` (both in `idle`, with a **Try again** button that calls `start()`) / `voiceTurnFailed` (in the captions area, while listening again).
- `WakelockPlus.enable()` on open, `disable()` on close. A `WidgetsBindingObserver`: `paused`/`hidden` → `provider.end()` and pop.
- Input bar: an `IconButton` with `Icons.graphic_eq` and tooltip `voiceMode`, disabled while a reply is being generated or a recording is in progress.

- [ ] **Step 1: Write the failing widget tests** (fake `VoiceProvider` subclass or one built with fake use cases):
  - shows `voiceListening` in `listening`, `voiceThinking` in `thinking`, captions text in `speaking`
  - Stop disabled in `listening`, enabled in `speaking` and calls `interrupt`
  - mode switch disabled outside `listening`; tapping Practice in `listening` calls `setMode(VoiceMode.practice)`
  - End calls `end` and pops
  - app lifecycle `paused` calls `end`
  - input bar shows the voice mode button and it opens `VoiceScreen`
  - a `VoiceSetupFailure` in `idle` shows `voiceFailed` and Try again calls `start`
- [ ] **Step 2: Run** — expected: FAIL.
- [ ] **Step 3: Implement** the screen, widgets and button.
- [ ] **Step 4: Run** `flutter test` — expected: PASS. `dart analyze` — no issues.
- [ ] **Step 5: Commit** `feat(voice): add the voice mode screen`

---

### Task 9: Device check, platform audio and README

**Files:**
- Modify (only if the device check needs it): `ios/Runner/AppDelegate.swift` or audio session config, `android/app/src/main/AndroidManifest.xml`
- Modify: `README.md` (new "🗣️ Voice mode" section under Features; project structure gets `voice/`; tech stack adds wakelock_plus; known limitations: English only, no transcript of your words, screen must stay on, button-only interrupt)

- [ ] **Step 1:** Run on the iPhone (`flutter run` on the device). Check, and note results in the commit message:
  - first open downloads Inflect (or reuses it) and reaches Listening
  - a spoken English question gets a short spoken answer; she doesn't answer her own voice
  - conversation mode: "what time is it?" uses the time skill
  - practice mode: "I goed to the gym yesterday" gets a recast ("…you went…") and a follow-up question
  - Stop cuts her off and she listens again; End and backgrounding the app stop the mic (mic indicator off)
  - recording and playback both work in the same session (if playback is silent or routed to the earpiece, set the iOS audio session to play-and-record with default-to-speaker)
  - `getActiveModel` in voice mode didn't load a second copy of Gemma (memory in Xcode stays about the same)
- [ ] **Step 2:** Tune `VadOptions` only if turns cut off mid-sentence (raise `minSilence`, e.g. to 800 ms) — record the value chosen.
- [ ] **Step 3:** Update the README.
- [ ] **Step 4: Run** `dart analyze` and `flutter test` — expected: clean / PASS.
- [ ] **Step 5: Commit** `docs: describe voice mode in the README`
