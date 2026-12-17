import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:personal_ai_assistant/features/chat/domain/use_cases/clear_chat_use_case.dart';
import 'package:personal_ai_assistant/features/chat/domain/use_cases/init_chat_use_case.dart';
import 'package:personal_ai_assistant/features/chat/domain/use_cases/send_message_use_case.dart';
import 'package:personal_ai_assistant/features/chat/domain/use_cases/set_thinking_use_case.dart';
import 'package:personal_ai_assistant/features/chat/presentation/provider/chat_composer_provider.dart';
import 'package:personal_ai_assistant/features/chat/presentation/provider/chat_provider.dart';
import 'package:personal_ai_assistant/features/chat/presentation/widgets/chat_input_bar.dart';
import 'package:provider/provider.dart';

class _MockInitChat extends Mock implements InitChatUseCase {}

class _MockSendMessage extends Mock implements SendMessageUseCase {}

class _MockClearChat extends Mock implements ClearChatUseCase {}

class _MockSetThinking extends Mock implements SetThinkingUseCase {}

void main() {
  setUp(() {
    // The composer makes an AudioRecorder, which talks to the native plugin.
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('com.llfbandit.record/messages'),
          (_) async => null,
        );
  });

  Future<void> pump(WidgetTester tester) => tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: MultiProvider(
          providers: [
            ChangeNotifierProvider(
              create: (_) => ChatProvider(
                initChatUseCase: _MockInitChat(),
                sendMessageUseCase: _MockSendMessage(),
                clearChatUseCase: _MockClearChat(),
                setThinkingUseCase: _MockSetThinking(),
              ),
            ),
            ChangeNotifierProvider(create: (_) => ChatComposerProvider()),
          ],
          child: const Align(
            alignment: Alignment.bottomCenter,
            child: ChatInputBar(),
          ),
        ),
      ),
    ),
  );

  testWidgets('with nothing to send, the main button opens voice mode', (
    tester,
  ) async {
    await pump(tester);
    expect(find.byTooltip('Voice mode'), findsOneWidget);
    expect(find.byIcon(Icons.arrow_upward_rounded), findsNothing);
  });

  testWidgets('typing turns it back into Send', (tester) async {
    await pump(tester);
    await tester.enterText(find.byType(TextField), 'hello');
    await tester.pump();
    expect(find.byTooltip('Voice mode'), findsNothing);
    expect(find.byIcon(Icons.arrow_upward_rounded), findsOneWidget);
  });
}
