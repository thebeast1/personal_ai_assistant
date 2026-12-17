import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:personal_ai_assistant/core/network/error/failure.dart';
import 'package:personal_ai_assistant/features/voice/domain/enums/voice_mode.dart';
import 'package:personal_ai_assistant/features/voice/presentation/provider/voice_provider.dart';
import 'package:personal_ai_assistant/features/voice/presentation/voice_screen.dart';

/// A provider whose state the test sets, recording what the screen calls.
class _FakeVoice extends VoiceProvider {
  _FakeVoice()
    : super(
        playbackRate: () => 1,
        play: (_, _) async {},
        stopPlayback: () async {},
      );

  final calls = <String>[];
  VoiceStatus fakeStatus = VoiceStatus.listening;
  String fakeCaptions = '';
  Failure? fakeFailure;

  @override
  VoiceStatus get status => fakeStatus;

  @override
  VoiceMode get mode => VoiceMode.conversation;

  @override
  String get captions => fakeCaptions;

  @override
  Failure? get failure => fakeFailure;

  void set(VoiceStatus status, {String captions = '', Failure? failure}) {
    fakeStatus = status;
    fakeCaptions = captions;
    fakeFailure = failure;
    notifyListeners();
  }

  @override
  Future<void> start() async => calls.add('start');

  @override
  Future<void> interrupt() async => calls.add('interrupt');

  @override
  Future<void> end() async => calls.add('end');

  @override
  Future<void> setMode(VoiceMode mode) async =>
      calls.add('setMode:${mode.name}');
}

void main() {
  late _FakeVoice voice;
  late List<bool> awake;

  setUp(() {
    voice = _FakeVoice();
    awake = [];
  });

  Future<void> pump(WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => VoiceScreen(
                    create: () => voice,
                    setAwake: (on) async => awake.add(on),
                  ),
                ),
              ),
              child: const Text('open'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
  }

  testWidgets('opening starts the session and keeps the screen awake', (
    tester,
  ) async {
    await pump(tester);
    expect(voice.calls, contains('start'));
    expect(awake, [true]);
  });

  testWidgets('shows what she is doing', (tester) async {
    await pump(tester);
    expect(find.text('Listening…'), findsOneWidget);
    voice.set(VoiceStatus.thinking);
    await tester.pump();
    expect(find.text('Thinking…'), findsOneWidget);
    voice.set(VoiceStatus.speaking, captions: 'You went to the gym!');
    await tester.pump();
    expect(find.text('You went to the gym!'), findsOneWidget);
  });

  testWidgets('Stop is only enabled while she answers', (tester) async {
    await pump(tester);
    final stop = find.widgetWithText(FilledButton, 'Stop');
    expect(tester.widget<FilledButton>(stop).onPressed, isNull);
    voice.set(VoiceStatus.speaking);
    await tester.pump();
    await tester.tap(stop);
    expect(voice.calls, contains('interrupt'));
  });

  testWidgets('the mode switch works only while listening', (tester) async {
    await pump(tester);
    await tester.tap(find.text('English practice'));
    expect(voice.calls, contains('setMode:practice'));
    voice.calls.clear();
    voice.set(VoiceStatus.thinking);
    await tester.pump();
    await tester.tap(find.text('English practice'));
    expect(voice.calls, isNot(contains('setMode:practice')));
  });

  testWidgets('End closes the session and the screen', (tester) async {
    await pump(tester);
    await tester.tap(find.widgetWithText(OutlinedButton, 'End'));
    await tester.pumpAndSettle();
    expect(voice.calls, contains('end'));
    expect(find.byType(VoiceScreen), findsNothing);
    expect(awake, [true, false]);
  });

  testWidgets('going to the background ends voice mode', (tester) async {
    await pump(tester);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await tester.pump();
    expect(voice.calls, contains('end'));
    // No frames run in the background: come back to let the pop finish.
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    expect(voice.calls, contains('end'));
    expect(find.byType(VoiceScreen), findsNothing);
  });

  testWidgets('a failed start offers Try again', (tester) async {
    await pump(tester);
    voice.set(VoiceStatus.idle, failure: VoiceSetupFailure());
    await tester.pump();
    expect(find.text("Voice mode couldn't start."), findsOneWidget);
    voice.calls.clear();
    await tester.tap(find.text('Try again'));
    expect(voice.calls, ['start']);
  });

  testWidgets('a denied microphone says so', (tester) async {
    await pump(tester);
    voice.set(VoiceStatus.idle, failure: MicrophoneFailure());
    await tester.pump();
    expect(
      find.text('Allow the microphone in Settings to use voice mode.'),
      findsOneWidget,
    );
  });
}
