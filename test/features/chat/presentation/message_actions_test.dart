import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_edge_ai/flutter_edge_ai.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:personal_ai_assistant/features/chat/presentation/widgets/message_actions.dart';
import 'package:personal_ai_assistant/features/chat/presentation/widgets/message_bubble.dart';
import 'package:personal_ai_assistant/features/speech/data/tts_data_source.dart';
import 'package:personal_ai_assistant/features/speech/presentation/provider/speech_provider.dart';
import 'package:provider/provider.dart';

class _InstantTts implements TtsDataSource {
  @override
  Future<SpeechSynthesizer> loadSynthesizer({
    void Function(int percent)? onProgress,
  }) => throw UnimplementedError();

  final spoken = <String>[];

  @override
  Future<Uint8List> synthesizeWav(
    String text, {
    void Function(int percent)? onProgress,
  }) async {
    spoken.add(text);
    return Uint8List(4);
  }
}

Widget _app(Widget child, {Locale locale = const Locale('en')}) => MaterialApp(
  locale: locale,
  supportedLocales: const [Locale('en'), Locale('ar')],
  localizationsDelegates: GlobalMaterialLocalizations.delegates,
  home: Scaffold(body: child),
);

void main() {
  String? clipboard;

  setUp(() {
    clipboard = null;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, (call) async {
          if (call.method == 'Clipboard.setData') {
            clipboard = (call.arguments as Map)['text'] as String?;
          }
          return null;
        });
  });

  group('MessageActions', () {
    group('read aloud', () {
      late _InstantTts tts;
      late Completer<void> playback;

      Widget withSpeech(Widget child) => ChangeNotifierProvider(
        create: (_) => SpeechProvider(
          tts: tts,
          playbackRate: () => 1.0,
          play: (_, _) => (playback = Completer<void>()).future,
        ),
        child: child,
      );

      setUp(() => tts = _InstantTts());

      testWidgets('reads the plain text of an English reply, then stops', (
        tester,
      ) async {
        await tester.pumpWidget(
          _app(
            withSpeech(
              const MessageActions(text: 'It is **sunny**', isUser: false),
            ),
          ),
        );

        await tester.tap(find.byTooltip('Read aloud'));
        await tester.pump();
        expect(tts.spoken, ['It is sunny']);
        expect(find.byTooltip('Stop reading'), findsOneWidget);

        playback.complete();
        await tester.pumpAndSettle();
        expect(find.byTooltip('Read aloud'), findsOneWidget);
      });

      testWidgets('is hidden for Arabic replies and user messages', (
        tester,
      ) async {
        await tester.pumpWidget(
          _app(
            withSpeech(
              const Column(
                children: [
                  MessageActions(text: 'الجو مشمس', isUser: false),
                  MessageActions(text: 'Hello', isUser: true),
                ],
              ),
            ),
          ),
        );

        expect(find.byIcon(Icons.volume_up_rounded), findsNothing);
      });

      testWidgets('is hidden without a SpeechProvider', (tester) async {
        await tester.pumpWidget(
          _app(const MessageActions(text: 'Hello', isUser: false)),
        );

        expect(find.byIcon(Icons.volume_up_rounded), findsNothing);
      });
    });

    testWidgets('copy puts the plain text of a reply on the clipboard', (
      tester,
    ) async {
      await tester.pumpWidget(
        _app(const MessageActions(text: 'It is **sunny**', isUser: false)),
      );

      await tester.tap(find.byTooltip('Copy'));
      await tester.pump();

      expect(clipboard, 'It is sunny');
      expect(find.byIcon(Icons.check_rounded), findsOneWidget);
      expect(find.text('Copied'), findsOneWidget);

      await tester.pump(const Duration(seconds: 2));
      await tester.pump(const Duration(milliseconds: 200)); // icon fade
      expect(find.byIcon(Icons.check_rounded), findsNothing);
      await tester.pumpAndSettle();
    });

    testWidgets("the user's own message is copied as typed", (tester) async {
      await tester.pumpWidget(
        _app(const MessageActions(text: 'Use **this**', isUser: true)),
      );

      await tester.tap(find.byTooltip('Copy'));
      await tester.pump();

      expect(clipboard, 'Use **this**');
      await tester.pumpAndSettle(const Duration(seconds: 3));
    });

    testWidgets('share sends the plain text to the share sheet', (
      tester,
    ) async {
      String? shared;
      await tester.pumpWidget(
        _app(
          MessageActions(
            text: '# Tip\nDrink water',
            isUser: false,
            onShare: (text, _) async => shared = text,
          ),
        ),
      );

      await tester.tap(find.byTooltip('Share'));
      await tester.pump();

      expect(shared, 'Tip\nDrink water');
    });

    testWidgets('labels are in Arabic in the Arabic UI', (tester) async {
      await tester.pumpWidget(
        _app(
          const MessageActions(text: 'مرحبا', isUser: true),
          locale: const Locale('ar'),
        ),
      );

      expect(find.byTooltip('نسخ'), findsOneWidget);
      expect(find.byTooltip('مشاركة'), findsOneWidget);
    });
  });

  group('MessageBubble actions', () {
    testWidgets('a finished text message shows copy and share', (tester) async {
      await tester.pumpWidget(
        _app(MessageBubble(message: Message(text: 'Hi', isUser: false))),
      );
      expect(find.byType(MessageActions), findsOneWidget);
    });

    testWidgets('hidden while streaming (showActions: false)', (tester) async {
      await tester.pumpWidget(
        _app(
          MessageBubble(
            message: Message(text: 'Hi', isUser: false),
            showActions: false,
          ),
        ),
      );
      expect(find.byType(MessageActions), findsNothing);
    });

    testWidgets('hidden when the message has no text', (tester) async {
      await tester.pumpWidget(
        _app(MessageBubble(message: Message(text: '   ', isUser: true))),
      );
      expect(find.byType(MessageActions), findsNothing);
    });
  });
}
