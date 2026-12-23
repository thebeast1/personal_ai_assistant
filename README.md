<p align="center">
  <img src="assets/icon/app_icon.png" alt="Khadeja app icon" width="120" />
</p>

<h1 align="center">Khadeja · خديچة</h1>

<p align="center">
  An AI chat assistant that runs <b>on your phone</b> or <b>in the cloud</b> — your choice.<br/>
  On the phone, Google's <b>Gemma 4 E2B</b> answers through LiteRT-LM and chats never leave the device; only tools like weather go online. In the cloud, Gemini answers through Firebase AI and nothing needs downloading first.
</p>

<p align="center">
  <img alt="Flutter" src="https://img.shields.io/badge/Flutter-3.50-02569B?logo=flutter&logoColor=white" />
  <img alt="Dart" src="https://img.shields.io/badge/Dart-3.14-0175C2?logo=dart&logoColor=white" />
  <img alt="Platforms" src="https://img.shields.io/badge/platforms-Android%20%7C%20iOS-673AB7" />
  <img alt="Model" src="https://img.shields.io/badge/model-Gemma%204%20E2B-4285F4" />
  <img alt="Languages" src="https://img.shields.io/badge/UI-English%20%7C%20العربية-555" />
</p>

<p align="center">
  <img src="docs/screenshots/14_empty_chat_new.png" alt="Empty chat with the menu button and suggestions" width="230" />
  <img src="docs/screenshots/13_settings_drawer.png" alt="The settings drawer" width="230" />
  <img src="docs/screenshots/15_read_aloud.png" alt="A reply with the read-aloud button under it" width="230" />
</p>

---

## Table of contents

- [What it does](#what-it-does)
- [Screenshots](#screenshots)
- [Features](#features)
- [How it works](#how-it-works)
- [Project structure](#project-structure)
- [Tech stack](#tech-stack)
- [Getting started](#getting-started)
- [Platform setup](#platform-setup)
- [Configuration](#configuration)
- [Testing](#testing)
- [Known limitations](#known-limitations)
- [Roadmap](#roadmap)
- [Acknowledgements](#acknowledgements)

---

## What it does

Khadeja is a Flutter chat app for Android and iOS. On first launch you choose
where answers come from. **On this phone** downloads the **Gemma 4 E2B (instruction-tuned)**
model once, then every conversation runs **locally on the device** with [`flutter_edge_ai`](https://pub.dev/packages/flutter_edge_ai) and the
LiteRT-LM engine. After the download, chatting works **fully offline**. **Cloud** downloads
no chat model: messages go to **Gemini** through Firebase AI. Either way, she can also call
**tools**: ask about the weather and she looks it up (this one needs internet), ask the time,
or ask her to switch the app's language or to dark mode.

You can talk to her in **English or Arabic**, by text, with a **photo**, or with a
**voice message**, and she answers with streamed, markdown-formatted replies. She can also
**read her English replies aloud** and **turn a voice recording into text**, both with small
speech models that run on the device too, and hold a **hands-free spoken conversation** in
English, including a mode for practising English.

## Screenshots

| Empty chat (new app bar) | Settings drawer | Read aloud button |
|:---:|:---:|:---:|
| <img src="docs/screenshots/14_empty_chat_new.png" width="200" /> | <img src="docs/screenshots/13_settings_drawer.png" width="200" /> | <img src="docs/screenshots/15_read_aloud.png" width="200" /> |

| First-run download | Empty chat (RTL) | Streamed reply | Recording a voice message |
|:---:|:---:|:---:|:---:|
| <img src="docs/screenshots/01_download.png" width="200" /> | <img src="docs/screenshots/02_empty_chat.png" width="200" /> | <img src="docs/screenshots/03_text_reply.png" width="200" /> | <img src="docs/screenshots/04_recording.png" width="200" /> |

| Voice message attached | Reply to a voice message | Clear conversation |
|:---:|:---:|:---:|
| <img src="docs/screenshots/05_voice_attached.png" width="200" /> | <img src="docs/screenshots/06_voice_reply.png" width="200" /> | <img src="docs/screenshots/07_clear_dialog.png" width="200" /> |

| Photo attached | Thinking… | Reply about the photo |
|:---:|:---:|:---:|
| <img src="docs/screenshots/08_photo_attached.png" width="200" /> | <img src="docs/screenshots/09_thinking.png" width="200" /> | <img src="docs/screenshots/10_photo_reply.png" width="200" /> |

| Thinking mode: thoughts folded | Thinking mode: thoughts unfolded |
|:---:|:---:|
| <img src="docs/screenshots/11_thinking_folded.png" width="200" /> | <img src="docs/screenshots/12_thinking_expanded.png" width="200" /> |

| App icon | Splash screen |
|:---:|:---:|
| <img src="assets/icon/app_icon.png" width="140" /> | <img src="assets/splash/splash.png" width="140" /> |

> Screenshots are from real devices running the model on-device: an iPhone, plus an Android phone for
> the download screen. The first row shows the current design; the older shots below still show the
> earlier app bar, with its settings buttons before they moved into the drawer.

## Features

### 💬 Chat
- **Streaming replies** — tokens appear as the model writes them.
- **Skeleton loading** — a shimmering placeholder bubble until the first token arrives.
- **Response time** under each reply (e.g. *⏱ 1m 23s*): from sending to the last word,
  tool calls and thinking included.
- **Markdown rendering** for replies: headings, lists, code blocks, quotes, tables, links.
- **Chat bubbles** — user on one side, assistant (with avatar) on the other; text is selectable.
- **Empty-chat screen** — Khadeja introduces herself with up to **5 tappable suggestions**
  (e.g. *“What can you do?”*) that send immediately.
- **Clear conversation** with a **confirmation dialog**; starts a fresh model session.
- Input is locked while a reply is being generated.

### ⚙️ Settings drawer
- The **menu button** in the app bar opens a side drawer with the settings: **thinking mode**,
  **reading speed**, **language**, **theme** (light, dark or follow the phone) and, with agent
  skills on, the **MCP servers** and the **notes**
  for the assistant. It slides in from the right in Arabic.
- The app bar keeps only the menu button, the title and **Clear conversation**.

<p>
  <img src="docs/screenshots/13_settings_drawer.png" alt="Settings drawer: thinking mode, reading speed, language, theme and MCP servers" width="200" />
  <img src="docs/screenshots/14_empty_chat_new.png" alt="Empty chat with the menu button in the app bar" width="200" />
</p>

### 🧠 Thinking mode
- A **Thinking mode switch** in the settings drawer turns thinking on or off. When it's on, Khadeja reasons
  step by step before she answers: slower, but more careful on maths, logic and multi-step
  questions. It's **off by default** and can't be switched while a reply is being written.
- The reasoning appears in a **"Thoughts" panel above the reply**, with an arrow to fold or
  unfold it. It stays open while she thinks ("Thinking…"), folds itself when the answer starts,
  and older replies keep it folded, so long reasoning doesn't add scrolling.
- Switching **keeps the conversation**: the chat reopens with the new setting and replays the
  messages so far.
- Reasoning is capped at **512 tokens** per reply (`thinkingTokenBudget`), so she can't spend the
  whole reply thinking and answer nothing.
- The setting isn't saved yet: it's off again after a restart.

<p>
  <img src="docs/screenshots/11_thinking_folded.png" alt="Weather reply with the Thoughts panel folded above it" width="200" />
  <img src="docs/screenshots/12_thinking_expanded.png" alt="The Thoughts panel unfolded, showing the model's reasoning" width="200" />
</p>

### 🖼️ Images & 🎙️ voice
- **Attach a photo** from the **camera** or **gallery**; preview thumbnail with full-screen,
  pinch-to-zoom view and a remove button.
- **Record a voice message** (16 kHz mono WAV, up to **60 s**) with a live preview: pulsing
  indicator, elapsed time vs. limit, progress bar, and a warning in the last 10 seconds.
- Recorded clips show in the bubble as a **voice-message row** with a **waveform drawn from the
  actual audio** and its duration.
- Images and audio are sent to Gemma 4's multimodal encoders together with (or without) text.

### 🔊 Read aloud & 📝 voice to text
Both run on the device with [`flutter_edge_ai_speech`](https://pub.dev/packages/flutter_edge_ai_speech).
Each model downloads the first time it's used, with a progress ring on its button.

- **Read aloud**: a speaker button under each of Khadeja's **English** replies reads it with the
  **Inflect-Nano-v2** voice (~50 MB). Tap again to stop; starting another message stops the first.
  Markdown symbols aren't read. Arabic replies have no button: the voice speaks English only.
- **Reading speed**: the settings drawer picks **slow (0.8×)**, **normal (1×)** or
  **fast (1.25×)**. It's saved, and applies from the next message read.
- **Voice to text**: a recorded clip has a **Convert to text** button. **Whisper Tiny** (int8,
  ~41 MB) writes what was said into the message field, in the app's language (Arabic or English),
  so you can edit it before sending. Clips longer than 30 s are transcribed 30 s at a time.

<p>
  <img src="docs/screenshots/15_read_aloud.png" alt="A reply with copy, share, read-aloud and response-time under it" width="200" />
</p>

### 🗣️ Voice mode
A hands-free spoken conversation, for when you're walking or driving, or want to practise
English. Everything runs on the device.

- When the message field is empty, the **send button becomes a voice mode button**. It opens a
  full screen that listens straight away.
- **No buttons to press while you talk**: a voice detector (Silero VAD) notices when you stop
  speaking, Gemma hears the recording itself (no speech-to-text step), and she answers aloud
  with the Inflect voice, sentence by sentence as she writes. Then she listens again.
- The microphone is **off while she answers**, so she never hears herself. **Stop** cuts her
  off; **End**, leaving the screen, or switching apps ends voice mode.
- Two modes, remembered between uses:
  - **Conversation**: short spoken answers (no lists or markdown), with the time and
    prayer-times skills.
  - **English practice**: she keeps the conversation going with questions and corrects your
    mistakes by saying the right form in her reply (*"Oh nice, you **went** to the gym!"*).
- The screen stays on while voice mode is open, and the reading speed from the settings drawer
  applies here too.

### 🌍 English & Arabic
- **Language choice** (English / العربية) in the settings drawer; it's **saved** and restored on next launch
  (defaults to the device language).
- **Full right-to-left layout** in Arabic — bubbles, tails, shimmer direction and icons mirror.
- **Per-message text direction** — an Arabic message reads RTL even in the English UI, and
  vice versa.
- **Localized launcher name** — *خديچة* on Arabic devices, *Khadeja* elsewhere.

### 📋 Copy and share
- **Copy** and **Share** buttons under every message. Share opens the phone's share sheet
  (WhatsApp, Telegram, …). Khadeja's replies are shared without markdown symbols.

### 🤖 Assistant persona
- A short, structured **system prompt**: her name (*Khadeja / خديچة*), a warm and concise tone,
  how to use her tools, honesty about what she can't know, and safety rules. In Arabic she speaks about
  herself with feminine grammar.
- Context window set to **4096 tokens**, replies capped at **1024 tokens** (**2048** with
  thinking mode on, since the reasoning counts toward the cap).

### 🛠️ Tools (function calling)
- Gemma can ask the app to run a **tool**, then answers with the result.
- **`get_weather`**: current weather for a city, from [Open-Meteo](https://open-meteo.com)
  (free, no API key). Only the city name is sent. A weather card appears above her reply,
  in English or Arabic.
- **`get_local_weather`**: the weather where you are, when you ask without naming a city.
  Location permission is asked **the first time you ask**, never at startup. Only lat/lng go
  to Open-Meteo; the place name comes from the phone's own geocoder. If the location isn't
  available (denied, off, or slow), she **asks which city you're in** and looks that up.
- **`get_current_time`**: the time, date and day of the week from the phone's clock, in its
  time zone. Works offline.
- **`change_language`**: switches the app to English or Arabic ("switch to Arabic"), the same
  as the choice in the settings drawer.
- **`change_theme`**: light, dark, or follow the phone ("dark mode please"). The language and
  theme are saved and kept after a restart.
- Errors (no internet, unknown city) come back to Gemma, which explains them in the chat.

### ☁️ On this phone or in the cloud
- The first launch asks; the settings drawer switches later. Nothing large downloads until you
  pick **On this phone**.
- Skills, tools, MCP servers, photos, recordings and voice mode work with both.
- Switching starts a new conversation, so a chat held on the phone is never sent to the cloud.
- On Firebase's free plan Google may use cloud messages to improve its products, and people may
  review them. The app says so before you choose.

### 📥 First-run model download
- Only for **On this phone**, and you can leave it for the cloud halfway.
- One-time download screen with an animated **progress ring**, status text and a progress bar.

### 🎨 Branding
- Original **keyhole + spark** app icon — *intelligence you keep under lock*.
  - Android adaptive icon with a **themed (monochrome) layer** for Android 13+.
  - iOS icon set without transparency (App Store-ready).
- **Native splash screen** (Android 12+ splash API and legacy Android, iOS launch screen).
- Material 3 theme from a deep-purple seed; every widget takes its colours from the theme.

### 🔐 Permissions
- **Camera** and **microphone** permissions requested at runtime with
  [`permission_handler`](https://pub.dev/packages/permission_handler); photo-library access is
  declared for both platforms, and the gallery itself opens through the system photo picker.

## How it works

```mermaid
flowchart LR
    U[User] -->|text · photo · voice| IB[ChatInputBar]
    IB --> CP[ChatComposerProvider<br/>draft text, image, recording]
    CP -->|Message| CH[ChatProvider]
    CH -->|addQuery + generateChatResponseAsync| EA[flutter_edge_ai<br/>InferenceChat]
    EA --> LM[LiteRT-LM engine<br/>Gemma 4 E2B .litertlm]
    LM -->|token stream| CH
    CH -->|draftMessage| UI[Chat list<br/>skeleton → streaming bubble]
```

1. **Startup** — `main()` initializes `flutter_edge_ai` with the LiteRT-LM engine and loads the
   saved language before the first frame (the native splash covers this).
2. **Model** — `ChatProvider.init()` opens the model the user chose through `ActiveModel`: Gemma,
   downloaded once from Hugging Face as a `.litertlm` file, or `CloudInferenceModel`, which puts
   Gemini behind the same `flutter_edge_ai` interface. The rest of the app doesn't know which.
3. **Sending** — the composer builds a `Message` (text + optional image/audio bytes) and
   `ChatProvider.send()` adds it to the session.
4. **Streaming** — tokens from `generateChatResponseAsync()` are appended to a `StringBuffer`;
   only the bottom “draft” bubble rebuilds per token. When the stream ends, the draft becomes a
   normal message in the history.

State management uses [`provider`](https://pub.dev/packages/provider) with `ChangeNotifier`s.

## Project structure

```text
lib/
├── main.dart                         # App entry: engine init, DI, locale, theme, providers
├── core/
│   ├── localization/                 # All UI text (English + Arabic)
│   ├── network/
│   │   ├── error/                    # Failure types, ErrorHandler, NotFoundException
│   │   └── web_service/              # NetworkHelper + DioImpl, API endpoints
│   ├── services/                     # get_it + injectable; ToolsInjection registers tools
│   ├── tools/                        # The toolbox: AppTool, ToolRegistry, ToolResult, cards
│   ├── use_cases/use_cases.dart      # UseCase<T, Params> → Either<Failure, T>
│   └── utils/                        # Constants + system prompt, text direction, WAV info
└── features/
    ├── app_settings/                 # Language, theme, reading speed, saved; change_language, change_theme
    │   ├── data/                     # shared_preferences data source, repository
    │   ├── domain/                   # AppSettings, enums, repository, use cases
    │   ├── presentation/provider/    # AppSettingsProvider (feeds MaterialApp)
    │   └── tool/                     # change_language, change_theme
    ├── chat/
    │   ├── data/                     # ChatDataSource (only file using flutter_edge_ai), tool loop
    │   ├── domain/                   # ChatEvent, ChatEntry, repository, use cases
    │   └── presentation/             # Screen, providers, bubbles, input bar, tool cards
    ├── time/                         # get_current_time: use case + tool, no data layer
    ├── location/                     # Current lat/lng + place name (geolocator, geocoding)
    ├── speech/                       # On-device voice: read aloud (TTS) + voice to text (STT)
    │   ├── data/                     # Inflect TTS and Whisper STT data sources, PCM → WAV
    │   └── presentation/provider/    # SpeechProvider: one message read aloud at a time
    ├── voice/                        # Voice mode: hands-free spoken conversation
    │   ├── data/                     # Mic stream, Silero VAD, agent + VoiceSession, saved mode
    │   ├── domain/                   # VoiceMode, turn events, repository, use cases
    │   └── presentation/             # VoiceProvider (listen → think → speak), screen, widgets
    └── weather/                      # One tool feature: get_weather + get_local_weather
        ├── data/                     # Open-Meteo data source, models, repository
        ├── domain/                   # Params, repository, GetCurrentWeatherUseCase
        ├── tool/                     # get_weather, get_local_weather: schema + args → use case
        └── presentation/widgets/weather_card.dart

assets/
├── icon/      # App icon sources (SVG) and 1024 px PNGs
└── splash/    # Splash screen images (legacy + Android 12)

test/                                 # Mirrors lib/; fixtures/ holds saved API responses
```

The full design is in [`docs/ai-tools-architecture-design/architecture-design.md`](docs/ai-tools-architecture-design/architecture-design.md).

### Adding a tool

1. Create `lib/features/<tool>/` with `data`, `domain`, `tool/<name>_tool.dart` (extends
   `AppTool`) and, if it needs a card, `presentation/widgets/`.
2. Add the tool to `ToolsInjection` in `lib/core/services/injection.dart` (and its card to
   `ToolResultViews`), then run `dart run build_runner build --delete-conflicting-outputs`.
3. List it in the Tools section above, and say whether it goes online.

## Tech stack

| Area | Package |
|---|---|
| On-device inference | [`flutter_edge_ai`](https://pub.dev/packages/flutter_edge_ai), [`flutter_edge_ai_litertlm`](https://pub.dev/packages/flutter_edge_ai_litertlm) |
| Cloud model | [`firebase_ai`](https://pub.dev/packages/firebase_ai) (Gemini), [`firebase_app_check`](https://pub.dev/packages/firebase_app_check) |
| On-device model | [`litert-community/gemma-4-E2B-it-litert-lm`](https://huggingface.co/litert-community/gemma-4-E2B-it-litert-lm) |
| On-device speech | [`flutter_edge_ai_speech`](https://pub.dev/packages/flutter_edge_ai_speech): Inflect-Nano-v2 (read aloud), Whisper Tiny int8 (voice to text) |
| Audio playback | [`audioplayers`](https://pub.dev/packages/audioplayers) |
| Screen on during voice mode | [`wakelock_plus`](https://pub.dev/packages/wakelock_plus) |
| UI | [`material_ui`](https://pub.dev/packages/material_ui), [`flutter_markdown_plus`](https://pub.dev/packages/flutter_markdown_plus) |
| State | [`provider`](https://pub.dev/packages/provider) |
| DI | [`get_it`](https://pub.dev/packages/get_it), [`injectable`](https://pub.dev/packages/injectable) |
| Network | [`dio`](https://pub.dev/packages/dio), [`pretty_dio_logger`](https://pub.dev/packages/pretty_dio_logger), [`dartz`](https://pub.dev/packages/dartz) |
| Weather API | [Open-Meteo](https://open-meteo.com) (no key) |
| Location | [`geolocator`](https://pub.dev/packages/geolocator), [`geocoding`](https://pub.dev/packages/geocoding) |
| Storage | [`shared_preferences`](https://pub.dev/packages/shared_preferences) |
| Sharing | [`share_plus`](https://pub.dev/packages/share_plus) |
| Media | [`image_picker`](https://pub.dev/packages/image_picker), [`record`](https://pub.dev/packages/record) |
| Permissions | [`permission_handler`](https://pub.dev/packages/permission_handler) |
| Branding (dev) | [`flutter_launcher_icons`](https://pub.dev/packages/flutter_launcher_icons), [`flutter_native_splash`](https://pub.dev/packages/flutter_native_splash) |

## Getting started

### Requirements

- **Flutter 3.50+** (Dart **3.14+**)
- **Xcode** for iOS, **JDK 17+** and the Android SDK for Android
- A device with an **arm64** CPU and a few GB of free storage for the model
  - Android **11+** (`minSdk 30`) · iOS **15+**

### Run

```bash
git clone https://github.com/thebeast1/personal_ai_assistant.git
cd personal_ai_assistant
flutter pub get
flutter run
```

On first launch, choose **On this phone** (downloads a few GB, so use Wi-Fi; then it works
offline) or **Cloud**.

### Cloud model in debug builds

Firebase only answers apps it can verify (App Check). A debug build needs a debug token,
registered in the Firebase console under *App Check → Apps → Manage debug tokens*. Keep it in
`app_check.debug.json` (git-ignored) and run with it:

```json
{"APP_CHECK_DEBUG_TOKEN": "your-token"}
```

```bash
flutter run --dart-define-from-file=app_check.debug.json
```

> The token is a secret: anyone who has it can use your Gemini quota. Never commit it, and don't
> share a debug build made with it. If it leaks, delete it under *Manage debug tokens* and make a new
> one. Release builds leave it out.

Release builds use Play Integrity on Android and App Attest or DeviceCheck on iOS. Both apps must
be registered for those in App Check first. The cloud model needs Google services on Android.

## Platform setup

Already configured in this repo — listed here for reference.

**Android** (`android/app/src/main/AndroidManifest.xml`, `build.gradle.kts`)
- `minSdk = 30` (required by LiteRT-LM).
- `INTERNET` for the model download and online tools (also in release builds).
- `ACCESS_COARSE_LOCATION` for `get_local_weather` (asked only when it runs).
- `CAMERA`, `RECORD_AUDIO`, and photo access (`READ_MEDIA_IMAGES`,
  `READ_MEDIA_VISUAL_USER_SELECTED`, `READ_EXTERNAL_STORAGE` up to API 32).
- GPU/NPU native-library entries merge in automatically from the plugin.

**iOS** (`ios/Runner/Info.plist`, `Runner.entitlements`)
- Deployment target **15.0**.
- `NSCameraUsageDescription`, `NSPhotoLibraryUsageDescription`, `NSMicrophoneUsageDescription`,
  `NSLocationWhenInUseUsageDescription`.
- Increased-memory and extended-virtual-addressing entitlements for the large model
  (needs a paid Apple developer account; remove them for free provisioning).
- Localized display name in `en.lproj` / `ar.lproj` `InfoPlist.strings`.

> **permission_handler + Swift Package Manager:** permissions are compiled in based on the
> `Info.plist` keys, and Xcode caches that result. After adding a new usage-description key,
> clear the caches so a request doesn't return `permanentlyDenied` without a prompt:
>
> ```bash
> flutter clean
> rm -rf ~/Library/Caches/org.swift.swiftpm/manifests ~/Library/Developer/Xcode/DerivedData
> ```

## Configuration

| What | Where |
|---|---|
| Model download URL | `AppConstants.gemmaURL` |
| Cloud model | `AppConstants.cloudModel` |
| Assistant name | `AppConstants.assistantNameEn` / `assistantNameAr` |
| System prompt | `AppConstants.systemInstruction` |
| Context window / reply length | `maxTokens` / `maxOutputTokens` in `ChatDataSource` |
| Thinking budget | `LiteRtLmEngine(thinkingTokenBudget:)` in `main.dart` |
| Read-aloud voice | `TtsDataSourceImpl._load()` (`LiteRtSpeechModels.inflectNanoV2.bundle`) |
| Voice-to-text model | `SttDataSourceImpl._load()` (`LiteRtSpeechModels.whisperTiny.i8`; `whisperBase.i8` reads Arabic better, ~77 MB) |
| Reading speeds | `SpeechRate` in `lib/features/app_settings/domain/enums/speech_rate.dart` |
| UI text (EN/AR) | `lib/core/localization/app_strings.dart` |
| App icon | `assets/icon/` → `dart run flutter_launcher_icons` |
| Splash screen | `assets/splash/` → `dart run flutter_native_splash:create` |
| Launcher name | `android/.../res/values*/strings.xml`, `ios/Runner/*.lproj/InfoPlist.strings` |

## Testing

```bash
flutter analyze
flutter test
```

`test/core/wav_info_test.dart` checks WAV duration parsing, the generated waveform, and rejection
of non-WAV data.

`integration_test/screenshots_test.dart` drives the real app (with the real model) through the main
screens and saves screenshots to `docs/screenshots/` (it uses its own file names; the README images
were taken by hand on real devices). `flutter drive` uninstalls the
app when it finishes, so each run downloads the model (~2.6 GB) again first:

```bash
flutter drive -d <device-id> \
  --driver=test_driver/integration_test.dart \
  --target=integration_test/screenshots_test.dart \
  --dart-define=SAMPLE_PHOTO=/path/to/photo.png   # optional, for the attachment shot
```

## Known limitations

- **iOS Simulator runs the model on CPU only** — the GPU engine fails there and falls back to
  CPU, so replies are slow. The simulator also has no camera. Test on a real device.
- **arm64 only** — LiteRT-LM ships arm64 binaries; x86 Android emulators can't run the model.
- **Context fills up** in long chats (4096 tokens, images ≈ 140 tokens each). When it's full the
  message is rejected; clear the conversation to start a new session.
- **Read aloud is English only**: Inflect has one English voice, and no other on-device voice in
  the package speaks Arabic yet. Its voice and pitch can't be changed, only the speed.
- **Voice to text writes in the app's language**: Whisper is told the language rather than
  detecting it, so English speech with the app in Arabic comes back translated into Arabic.
  Whisper Tiny's Arabic is often inaccurate.
- **Voice mode is English only**, for the same reason, and **shows no text of what you said**:
  Gemma hears your voice directly. It only works with the app open and the screen on, and you
  interrupt her with the Stop button, not by talking over her. Pronunciation feedback in
  practice mode is unreliable; grammar and word corrections are the dependable part.
- **Voice messages can't be played back** in the app yet — the bubble shows the waveform and
  duration only.
- The model has **no web access**: only its tools (weather for now) go online, so it can't
  answer about current events.

## Roadmap

- [ ] Web search (RAG) for up-to-date answers
- [ ] Automatically start a new session when the context window is full
- [ ] Voice-message playback
- [ ] Save conversations between launches
- [ ] Stop-generation button
- [ ] Save the thinking-mode setting between launches
- [ ] Arabic voice mode, once an on-device Arabic voice exists
- [x] Hands-free voice mode, with an English practice mode
- [x] Read replies aloud on the device, with a saved reading speed
- [x] Turn a voice recording into text on the device
- [x] Thinking mode with a foldable reasoning panel
- [x] Dark theme (follows the system setting, or pick light or dark in the settings drawer or by asking Khadeja)
- [x] Function calling (tools): weather by city and for your location
- [x] Ask for your city when the location isn't available
- [x] Tools for the time, the app's language and light/dark mode

## Acknowledgements

- [Gemma](https://ai.google.dev/gemma) by Google DeepMind — Gemma 4 E2B weights are released under Apache-2.0.
- [LiteRT-LM](https://github.com/google-ai-edge/LiteRT-LM) and the
  [`flutter_edge_ai`](https://pub.dev/packages/flutter_edge_ai) packages for on-device inference.
