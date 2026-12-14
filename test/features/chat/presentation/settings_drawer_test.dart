import 'dart:async';

import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:personal_ai_assistant/core/network/error/failure.dart';
import 'package:personal_ai_assistant/features/app_settings/domain/entities/app_settings.dart';
import 'package:personal_ai_assistant/features/app_settings/domain/enums/app_language.dart';
import 'package:personal_ai_assistant/features/app_settings/domain/enums/app_theme_mode.dart';
import 'package:personal_ai_assistant/features/app_settings/domain/enums/speech_rate.dart';
import 'package:personal_ai_assistant/features/app_settings/domain/repositories/app_settings_repository.dart';
import 'package:personal_ai_assistant/features/app_settings/domain/use_cases/change_language_use_case.dart';
import 'package:personal_ai_assistant/features/app_settings/domain/use_cases/change_speech_rate_use_case.dart';
import 'package:personal_ai_assistant/features/app_settings/domain/use_cases/change_theme_mode_use_case.dart';
import 'package:personal_ai_assistant/features/app_settings/presentation/provider/app_settings_provider.dart';
import 'package:personal_ai_assistant/features/chat/domain/use_cases/clear_chat_use_case.dart';
import 'package:personal_ai_assistant/features/chat/domain/use_cases/init_chat_use_case.dart';
import 'package:personal_ai_assistant/features/chat/domain/use_cases/send_message_use_case.dart';
import 'package:personal_ai_assistant/features/chat/domain/use_cases/set_thinking_use_case.dart';
import 'package:personal_ai_assistant/features/chat/presentation/provider/chat_provider.dart';
import 'package:personal_ai_assistant/features/chat/presentation/widgets/settings_drawer.dart';
import 'package:provider/provider.dart';

class _MockRepository extends Mock implements AppSettingsRepository {}

class _MockChangeLanguage extends Mock implements ChangeLanguageUseCase {}

class _MockChangeSpeechRate extends Mock implements ChangeSpeechRateUseCase {}

class _MockChangeTheme extends Mock implements ChangeThemeModeUseCase {}

class _MockInitChat extends Mock implements InitChatUseCase {}

class _MockSendMessage extends Mock implements SendMessageUseCase {}

class _MockClearChat extends Mock implements ClearChatUseCase {}

class _MockSetThinking extends Mock implements SetThinkingUseCase {}

void main() {
  late _MockRepository repository;
  late _MockChangeLanguage changeLanguage;
  late _MockChangeSpeechRate changeSpeechRate;
  late _MockChangeTheme changeTheme;
  late StreamController<AppSettings> changes;

  setUpAll(() {
    registerFallbackValue(AppLanguage.en);
    registerFallbackValue(SpeechRate.normal);
    registerFallbackValue(AppThemeMode.system);
  });

  setUp(() {
    repository = _MockRepository();
    changeLanguage = _MockChangeLanguage();
    changeSpeechRate = _MockChangeSpeechRate();
    changeTheme = _MockChangeTheme();
    changes = StreamController<AppSettings>.broadcast();
    when(() => repository.current).thenReturn(const AppSettings());
    when(() => repository.changes).thenAnswer((_) => changes.stream);
    when(() => changeLanguage(any()))
        .thenAnswer((_) async => const Right<Failure, bool>(true));
    when(() => changeSpeechRate(any()))
        .thenAnswer((_) async => const Right<Failure, bool>(true));
    when(() => changeTheme(any()))
        .thenAnswer((_) async => const Right<Failure, bool>(true));
  });

  tearDown(() => changes.close());

  Future<void> pumpDrawer(
    WidgetTester tester, {
    VoidCallback? onManageMcpServers,
  }) async {
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider(
            create: (_) => AppSettingsProvider(
              repository: repository,
              changeLanguageUseCase: changeLanguage,
              changeSpeechRateUseCase: changeSpeechRate,
              changeThemeModeUseCase: changeTheme,
            ),
          ),
          ChangeNotifierProvider(
            create: (_) => ChatProvider(
              initChatUseCase: _MockInitChat(),
              sendMessageUseCase: _MockSendMessage(),
              clearChatUseCase: _MockClearChat(),
              setThinkingUseCase: _MockSetThinking(),
            ),
          ),
        ],
        child: MaterialApp(
          supportedLocales: const [Locale('en'), Locale('ar')],
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          home: Scaffold(
            appBar: AppBar(),
            drawer: SettingsDrawer(onManageMcpServers: onManageMcpServers),
          ),
        ),
      ),
    );
    await tester.tap(find.byTooltip('Open navigation menu'));
    await tester.pumpAndSettle();
  }

  testWidgets('shows thinking, reading speed and language', (tester) async {
    await pumpDrawer(tester);

    expect(find.text('Thinking mode'), findsOneWidget);
    expect(find.byType(SwitchListTile), findsOneWidget);
    expect(find.text('Reading aloud'), findsOneWidget);
    expect(find.text('English'), findsOneWidget);
    expect(find.text('العربية'), findsOneWidget);
  });

  testWidgets('picking a speed saves it', (tester) async {
    await pumpDrawer(tester);

    await tester.tap(find.text('Fast'));
    await tester.pump();

    verify(() => changeSpeechRate(SpeechRate.fast)).called(1);
  });

  testWidgets('picking Arabic changes the language', (tester) async {
    await pumpDrawer(tester);

    await tester.tap(find.text('العربية'));
    await tester.pump();

    verify(() => changeLanguage(AppLanguage.ar)).called(1);
  });

  testWidgets('picking Dark changes the theme', (tester) async {
    await pumpDrawer(tester);

    expect(find.text('System'), findsOneWidget);
    await tester.tap(find.text('Dark'));
    await tester.pump();

    verify(() => changeTheme(AppThemeMode.dark)).called(1);
  });

  testWidgets('the MCP item closes the drawer, then opens', (tester) async {
    var opened = 0;
    await pumpDrawer(tester, onManageMcpServers: () => opened++);

    // The drawer is taller than the test window: scroll the item into view.
    await tester.scrollUntilVisible(
      find.text('Manage servers'),
      100,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.ensureVisible(find.text('Manage servers'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Manage servers'));
    await tester.pumpAndSettle();

    expect(opened, 1);
    expect(find.byType(Drawer), findsNothing);
  });

  testWidgets('without MCP callbacks there is no MCP section', (tester) async {
    await pumpDrawer(tester);
    expect(find.text('MCP servers'), findsNothing);
  });
}
