# On-device or cloud model — design

Date: 2026-12-22 · Status: approved

## Intent

Let each user choose how Khadeja answers: with Gemma on the phone, or with Gemini through
Firebase AI Logic. The owner's reason: users must not be forced to download the local model.

## Goals

- Nothing large downloads until the user picks "On this phone".
- The choice is remembered and can be changed in the settings drawer.
- Both options have the same features: text, photos, recordings, skills, MCP servers and
  voice mode.
- The app never says "private" or "on your device" while the cloud model is answering.

## Non-goals

- Android phones without Google services in cloud mode (owner's decision). They can still
  use the on-device model.
- Choosing a model automatically, or falling back from one to the other.
- User accounts, billing, or deleting the downloaded Gemma file from inside the app.
- Thinking mode in the cloud. It is already unavailable while agent skills are on.

## Anti-goals

- A conversation held on the phone must never be sent to the cloud by switching.
- No API key or debug App Check token of ours in a release build's code.

## Approaches considered

| | What | Trade-off |
|---|---|---|
| **A — chosen** | A cloud `InferenceModel` for `flutter_edge_ai`, backed by `firebase_ai`; the existing agent runs on top of it | Skills, MCP, tool cards and voice mode are reused. Depends on the package's engine interface. |
| B | A separate `FirebaseChatDataSource` that calls the app's tools directly | Simple on its own, but prayer times (a JS skill), MCP and voice mode would each need a second version. |
| C | Firebase's own hybrid on-device/cloud inference | Its on-device side doesn't run our Gemma file, so it would replace what exists. |

## What the user sees

First launch, when nothing was chosen and Gemma is not installed:

```
        How should Khadeja answer?

  [ On this phone                      ]
    Private and works offline.
    Large one-time download (about 2.6 GB).

  [ Cloud                              ]
    Ready right away. Needs internet.
    Your messages are sent to Google.

  You can change this later in Settings.
```

- **Existing users** with Gemma installed and no saved choice stay on this phone and never
  see the screen.
- **While downloading:** a "Use cloud instead" button cancels the download and switches.
- **If starting fails:** the screen shows the error with "Try again" and the other option.
  Today a failed download leaves the loading screen up forever.
- **Settings drawer:** an "Answers from" switch: On this phone / Cloud. Picking "On this
  phone" without the model asks before downloading.
- **Switching** starts a new conversation. If the chat has messages, it asks first.
- **Wording:** the empty-chat subtitle and the system prompt's "runs privately on the
  user's device" depend on the choice. All new text is in English and Arabic.
- **Cloud errors** (offline, limit reached, app not verified) show a short message in the
  chat instead of the generic "no reply".

## How it works

```
AgentSession (skills, MCP, tools)  ── unchanged
      │ InferenceModel
      ├── LiteRT-LM Gemma 4            on this phone
      └── CloudInferenceModel          cloud
              └── CloudSession ── firebase_ai ── Gemini
```

- `AnswerSource { onDevice, cloud }`, saved under `answer_source` in `SharedPreferences`. The
  key must be added to `prefsKeys` in `storage_injection.dart`, or the app hangs at the
  splash screen.
- `ModelProvider`: the one place that opens the active model. Chat and voice mode both ask
  it, instead of calling `FlutterEdgeAi` themselves. It closes the old model on a switch.
- `CloudSession` keeps its own Gemini history, including thought signatures, which Gemini
  needs back during tool calls. It passes tool calls to the agent in the package's raw
  response format (`RawSdkResponseSession`).
- In cloud mode every MCP tool is listed. The on-device tool picker is left out because it
  would download a 165 MB embedding model.
- Voice mode and read-aloud still download their small speech models on first use, in both
  modes.
- Model: `gemini-3.5-flash-lite`, kept in `AppConstants`.

## Firebase and app verification

- Enable AI Logic with the **Gemini Developer API** on `khadeja-ai-assistant`, staying on
  the free Spark plan.
- App Check is enforced by Firebase for AI Logic. Android uses **Play Integrity**; iOS uses
  **App Attest**, with DeviceCheck as the fallback. Debug builds use the debug provider,
  whose token is registered in the console for each test device.
- A release build must be recognised by Google Play (Android), or signed by an Apple
  developer account with App Attest (iOS). Until then, cloud mode works in debug builds only.

## Testing

- Unit: saved choice, existing-user rule, message and tool-call conversion both ways, error
  mapping, cancel, switching clears the chat.
- Widget: choice screen, drawer switch, confirmations, failed start, Arabic layout.
- By hand: a real cloud chat in the simulator with text, a photo and a weather question; and
  that choosing Cloud downloads no model.

## Calls to check

1. Switching starts a new conversation, so phone chats never reach Google.
2. `gemini-3.5-flash-lite` rather than `gemini-3.8-flash`: when tested on 2026-12-23, the bigger
   model was overloaded on the free plan and took minutes to answer.
3. Gemma stays on the phone after switching to Cloud, so switching back needs no download.
4. Free-plan data terms are not confirmed yet. They must be read before release, and the
   choice screen's wording updated if prompts may be used to improve Google's products.
