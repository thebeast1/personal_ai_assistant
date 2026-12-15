# Voice mode — design

Date: 2026-12-15 · Status: proposed

## Intent

A hands-free spoken conversation with Khadeja, like Claude's voice mode, running fully on
the phone. Two reasons, in the owner's words:

1. **While walking or driving**, when there's no time to type.
2. **To practise English**: she corrects mistakes gently and carries on talking.

## Goals

- One tap opens voice mode; after that the conversation runs by itself: you talk, stop,
  she answers aloud, she listens again. No need to look at the screen.
- Two modes, picked on the voice screen and remembered:
  - **Conversation**: short spoken answers; the app's tools (weather, time, prayer times…) work.
  - **English practice**: she leads the conversation (asks questions, opens topics) and
    corrects mistakes by recasting them inside her reply ("Oh nice, you **went** to the gym!
    What did you train?"), then continues. No lectures.
- Everything on the device, with the speech pieces from `flutter_edge_ai_speech`.

## Non-goals (for now)

- **Arabic replies spoken aloud.** Voice mode is English only. Inflect is the only voice
  and speaks English; the phone's own TTS was considered and set aside. The read-aloud
  button stays English-only too.
- Showing a transcript of what *you* said (see "Calls to check").
- Working with the screen locked or the app in the background (iOS stops GPU work there).
- Talking over her to interrupt (barge-in by voice). Interrupting is a button.
- Saving voice conversations into the text chat.
- Reliable pronunciation feedback. Gemma hears the audio and may catch obvious mistakes,
  but E2B isn't trained to grade pronunciation; grammar and word choice are the reliable part.

## Anti-goals

- She must never hear herself and answer her own voice (a feedback loop).
- The microphone must never stay open after voice mode is closed.
- No long, markdown-shaped answers read aloud (lists, headings, symbols).

## Constraints

- One model in memory: Gemma 4 E2B (~2.6 GB) is already loaded for the chat. Voice mode adds
  Inflect-Nano-v2 (~50 MB, downloaded on first use, as read-aloud does today) and Silero VAD
  (bundled with the package, copied to the cache on first use). No Whisper.
- The app talks to Gemma through `AgentSession` (`AppConstants.useAgentSkills = true`).
  `VoiceSession.fromChat` only takes an `InferenceChat`, so voice mode uses
  `VoiceSession.custom` with a `VoiceResponder` over an agent session.
- Any new `SharedPreferences` key must be added to `prefsKeys` in
  `lib/core/services/storage_injection.dart`; a missing key hangs the app at the splash
  screen (the `speech_rate` bug).
- iOS microphone permission already exists (voice messages).

## Approaches considered

| | What | Trade-off |
|---|---|---|
| A | Our own loop over the existing chat path, voice chosen per reply language | Needed for an Arabic phone voice; the most code to write and test (turn-taking, interruption, sentence-by-sentence speech). |
| **B — chosen** | `VoiceSession` from the package, English only | Turn-taking, clause-by-clause speech (`streamAudio`) and `interrupt()` come ready-made and tested. Takes one PCM voice, so English only. |
| C | `VoiceSession` for English plus a second path for Arabic | Two paths for one feature; the most complex. |

The owner chose **B**: English only for now, using what the package already provides. A
becomes relevant again if an on-device Arabic voice model appears.

## How it works

```
mic (record.startStream, 16 kHz mono PCM16, echoCancel on)
  └─► VoiceActivityDetector.detect  ──VadSpeechEnd──►  slice the kept PCM
                                                         └─► VoiceSession.runAudioTurn(pcm)
                                                               ├─ VoiceReplyTextEvent   → captions
                                                               ├─ VoiceReplyAudioEvent  → play queue
                                                               └─ VoiceTurnComplete / Interrupted
  (mic input is ignored from VadSpeechEnd until the last reply chunk finishes playing)
```

1. **Listening.** The mic streams PCM into the VAD and a buffer. Default `VadOptions`
   (600 ms of silence ends an utterance; 30 s maximum) — tune on a device.
2. **Thinking.** On `VadSpeechEnd`, the utterance is sliced out of the buffer
   (`2 * sample` bytes) and passed to `runAudioTurn`. Gemma hears the audio directly
   (no speech-to-text), as it does for voice messages today.
3. **Speaking.** `streamAudio: true`: reply audio arrives clause by clause
   (`VoiceReplyAudioEvent(isFinal: false)` chunks, then a zero-byte final marker). Chunks
   are played **in order** through `audioplayers` (`pcmToWav` → `BytesSource`), at the saved
   reading speed (`SpeechRate.playbackRate`). The reply text streams to captions.
4. When the last chunk has played, back to **Listening**. The VAD is restarted (or its
   events ignored) so that audio captured while she spoke is dropped.

**Responder.** `VoiceResponder(respondToAudio: (wav) => agent.ask('', audioBytes: wav)`
mapped to text tokens, `respond` the same with text, `stop: agent stop`).
The recognizer argument of `VoiceSession.custom` is unused by `runAudioTurn`; pass the
lightest valid value the API allows (builder to check whether one is required at all).

**The voice-mode session.** Voice mode opens its **own** `AgentSession` on the loaded model,
with voice instructions added to Khadeja's persona, and closes it when the screen closes:

- Both modes: reply in English, in 1–3 short spoken sentences, plain text, no markdown,
  no lists, no emoji.
- Conversation: the app's tools and skills stay on.
- English practice: no tools; act as a friendly conversation partner; ask a question at the
  end of most replies; when the user makes a grammar or word mistake, use the correct form
  naturally in the reply (recast) without explaining unless asked; adapt to the user's level.

**Interrupt.** The **Stop** button calls `session.interrupt()`, stops playback and clears the
play queue, then returns to Listening.

## Architecture (clean architecture, a must)

The owner's top requirement: voice mode follows the project's clean architecture exactly,
like `chat` and `app_settings`. New feature folder `lib/features/voice/`:

```
lib/features/voice/
├── domain/                                   # pure Dart, no Flutter, no flutter_edge_ai types
│   ├── entities/voice_turn_event.dart        # sealed: ReplyText, ReplyAudio(pcm, sampleRate, isFinal),
│   │                                         #         TurnComplete, TurnInterrupted
│   ├── entities/voice_activity.dart          # sealed: SpeechStarted, SpeechEnded(pcm)
│   ├── enums/voice_mode.dart                 # conversation | practice (+ parse, like SpeechRate)
│   ├── repositories/voice_repository.dart    # abstract
│   └── use_cases/
│       ├── start_voice_session_use_case.dart # UseCase<Unit, VoiceMode>: download Inflect, open session
│       ├── listen_use_case.dart              # Stream<VoiceActivity>   (streaming: no Either, like SendMessageUseCase)
│       ├── run_voice_turn_use_case.dart      # Stream<VoiceTurnEvent>
│       ├── interrupt_voice_turn_use_case.dart
│       ├── end_voice_session_use_case.dart
│       └── change_voice_mode_use_case.dart   # saves the mode (app_settings pattern)
├── data/
│   ├── data_sources/
│   │   ├── microphone_data_source.dart       # record.startStream, 16 kHz mono PCM16
│   │   ├── voice_activity_data_source.dart   # VoiceActivityDetector, buffer + slicing
│   │   ├── voice_session_data_source.dart    # AgentSession + VoiceSession.custom + Inflect
│   │   └── voice_settings_local_data_source.dart  # the saved mode (key added to prefsKeys)
│   ├── mappers/voice_event_mapper.dart       # package VoiceEvent → domain VoiceTurnEvent
│   └── repositories/voice_repository_impl.dart  # catches exceptions → Failure (dartz Either)
└── presentation/
    ├── provider/voice_provider.dart          # ChangeNotifier state machine; uses use cases only
    ├── voice_screen.dart
    └── widgets/ (voice_orb.dart, voice_captions.dart, voice_controls.dart, voice_mode_switch.dart)
```

Rules, as in the rest of the app:

- **Dependencies point inward**: presentation → domain ← data. The provider never touches
  `record`, `VoiceSession`, `AgentSession` or `SharedPreferences`; it calls use cases.
- **Package types stay in `data/`**: `VoiceEvent`, `VadEvent`, `SpeechSynthesizer` are mapped
  to domain entities there.
- **Errors**: data sources throw; the repository turns them into `Failure` with
  `Either`; streaming calls report errors through the stream (as `ChatRepository.send` does).
- **DI**: `@LazySingleton(as: …)` for data sources and the repository, `@injectable` use cases,
  then `dart run build_runner build --delete-conflicting-outputs`.
- **Audio playback** of reply chunks: reuse `pcmToWav` from `features/speech/data`; playing is
  presentation-side through an injected player function, as `SpeechProvider` does today, so the
  provider stays testable.
- **Tests per layer**: mapper and repository (fake data sources), each use case (fake
  repository), provider (fake use cases), widgets (fake provider).

## The screen

A full-screen page opened from a new **voice mode** button in the chat input bar (next to the
mic).

```
┌──────────────────────────────┐
│ [ Conversation | Practice ]  │  ← mode, remembered; changeable only while listening
│                              │
│            ( ◉ )             │  ← large animated circle: listening / thinking / speaking
│         "Listening…"         │
│                              │
│  "Oh nice, you went to the   │  ← captions: her current reply as it streams
│   gym! What did you train?"  │
│                              │
│   [ ■ Stop ]      [ ✕ End ]  │  ← big buttons; Stop = interrupt, End = close
└──────────────────────────────┘
```

- The screen stays awake while voice mode is open (`wakelock_plus`, new dependency).
- First use downloads Inflect with a progress ring (as read-aloud does) before listening starts.
- Leaving the page, or the app going to the background, stops the mic, playback and the turn,
  and closes the voice session.
- The mode is saved under a new preference key (add it to `prefsKeys`).
- Strings in `AppStrings` (English and Arabic UI), as everywhere else.

## Errors

- Microphone permission denied → message with a way to open settings; nothing starts.
- Inflect download fails → message and a retry; nothing starts.
- A turn fails (stream error) → short message in the captions area, back to Listening.
- Noise or a cough: VAD's `minSpeech` (250 ms) filters most; if Gemma answers with nothing,
  go straight back to Listening.

## Testing

- The voice controller (state machine: listening → thinking → speaking → listening,
  interrupt, close) unit-tested with `VoiceSession.custom` over fake responder and synthesizer,
  a fake mic stream and a fake VAD event stream.
- Widget tests: the screen's states, the mode switch only while listening, Stop and End.
- A storage test that the new preference key is allowed (like
  `test/core/services/storage_injection_test.dart`).
- Real behaviour (echo, VAD timing, latency) checked on an iPhone.

## Calls to check

These are my calls, made without asking; change any of them:

1. **No transcript of your own words.** Gemma hears your voice directly, so there's no text of
   what you said. For practice, the alternative is `runTurn` with Whisper Tiny: you'd see what
   she heard, at the cost of Gemma getting text instead of audio and another ~41 MB model.
2. **Voice mode has its own conversation**, not saved into the text chat.
3. **Tools off in practice mode**, on in conversation mode.
4. **Interrupting is a button**; the mic is off while she speaks (avoids her hearing herself).
5. **Reading speed** from the settings drawer applies to voice mode too.

## Left to the builder

- Whether a second `AgentSession` can live next to the chat's on the same loaded model, or the
  chat's session must be closed while voice mode is open and reopened (with its history
  replayed, as thinking mode does) afterwards.
- How to restart or gate the VAD around her speech (restart `detect` vs. ignore events).
- The exact `record` config for a 16 kHz mono PCM16 stream with echo cancellation on iOS and
  Android, and whether iOS needs an audio-session category for record + playback together.
