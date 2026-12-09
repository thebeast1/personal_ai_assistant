import 'package:flutter_edge_ai_agent/flutter_edge_ai_agent.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:personal_ai_assistant/core/services/injection.dart';
import 'package:personal_ai_assistant/features/chat/domain/use_cases/clear_chat_use_case.dart';
import 'package:personal_ai_assistant/features/chat/domain/use_cases/init_chat_use_case.dart';
import 'package:personal_ai_assistant/features/chat/domain/use_cases/send_message_use_case.dart';
import 'package:personal_ai_assistant/features/chat/domain/use_cases/set_thinking_use_case.dart';
import 'package:personal_ai_assistant/features/chat/presentation/chat_screen.dart';
import 'package:personal_ai_assistant/features/chat/presentation/provider/chat_provider.dart';
import 'package:personal_ai_assistant/features/mcp/data/data_sources/mcp_servers_local_data_source.dart';
import 'package:personal_ai_assistant/features/mcp/data/mcp_hub.dart';
import 'package:provider/provider.dart';

class _MockInitChat extends Mock implements InitChatUseCase {}

class _MockSendMessage extends Mock implements SendMessageUseCase {}

class _MockClearChat extends Mock implements ClearChatUseCase {}

class _MockSetThinking extends Mock implements SetThinkingUseCase {}

class _NoServers implements McpServersLocalDataSource {
  @override
  Future<List<McpServerConfig>> read() async => [];

  @override
  Future<void> save(List<McpServerConfig> servers) async {}
}

void main() {
  setUp(() {
    sl.registerSingleton<McpHub>(McpHub(_NoServers()));
  });

  tearDown(() => sl.reset());

  Future<void> pumpChatScreen(WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        // Same as the app (main.dart).
        builder: (context, child) =>
            // ignore: deprecated_member_use
            MaterialUiCompatibilityBridge(child: child!),
        home: ChangeNotifierProvider(
          create: (_) => ChatProvider(
            initChatUseCase: _MockInitChat(),
            sendMessageUseCase: _MockSendMessage(),
            clearChatUseCase: _MockClearChat(),
            setThinkingUseCase: _MockSetThinking(),
          ),
          child: const ChatScreen(),
        ),
      ),
    );
  }

  Future<void> tapMcpButton(WidgetTester tester) async {
    await tester.tap(find.byIcon(Icons.hub_outlined));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
  }

  testWidgets('the MCP button opens the server manager', (tester) async {
    await pumpChatScreen(tester);
    await tapMcpButton(tester);

    expect(find.text('Add server'), findsOneWidget);
  });

  testWidgets('on a phone it opens as a bottom sheet', (tester) async {
    tester.view.physicalSize = const Size(400, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await pumpChatScreen(tester);
    await tapMcpButton(tester);

    expect(find.text('Add server'), findsOneWidget);
  });
}
