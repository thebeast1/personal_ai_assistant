import 'dart:async';

import 'package:dartz/dartz.dart';
import 'package:flutter_edge_ai/flutter_edge_ai.dart' show Message;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:personal_ai_assistant/core/network/error/failure.dart';
import 'package:personal_ai_assistant/core/services/injection.dart';
import 'package:personal_ai_assistant/features/chat/domain/entities/chat_entry.dart';
import 'package:personal_ai_assistant/features/chat/domain/entities/chat_event.dart';
import 'package:personal_ai_assistant/features/chat/domain/params/init_chat_params.dart';
import 'package:personal_ai_assistant/features/chat/domain/use_cases/clear_chat_use_case.dart';
import 'package:personal_ai_assistant/features/chat/domain/use_cases/init_chat_use_case.dart';
import 'package:personal_ai_assistant/features/chat/domain/use_cases/send_message_use_case.dart';
import 'package:personal_ai_assistant/features/chat/domain/use_cases/set_thinking_use_case.dart';
import 'package:personal_ai_assistant/features/chat/presentation/chat_screen.dart';
import 'package:personal_ai_assistant/features/chat/presentation/provider/chat_provider.dart';
import 'package:personal_ai_assistant/features/mcp/data/data_sources/mcp_servers_local_data_source.dart';
import 'package:personal_ai_assistant/features/mcp/data/mcp_hub.dart';
import 'package:personal_ai_assistant/features/model_choice/domain/cloud_model_exception.dart';
import 'package:personal_ai_assistant/features/model_choice/domain/enums/answer_source.dart';
import 'package:personal_ai_assistant/features/model_choice/domain/repositories/answer_source_repository.dart';
import 'package:personal_ai_assistant/features/model_choice/presentation/widgets/model_choice_view.dart';
import 'package:provider/provider.dart';

class _MockInitChat extends Mock implements InitChatUseCase {}

class _MockSendMessage extends Mock implements SendMessageUseCase {}

class _MockClearChat extends Mock implements ClearChatUseCase {}

class _MockSetThinking extends Mock implements SetThinkingUseCase {}

class _MockServers extends Mock implements McpServersLocalDataSource {}

class _FakeSources implements AnswerSourceRepository {
  AnswerSource? saved;
  bool installed = false;

  @override
  Future<AnswerSource?> resolve() async => saved;

  @override
  Future<bool> isLocalModelInstalled() async => installed;

  @override
  Future<void> save(AnswerSource source) async => saved = source;
}

void main() {
  late _MockInitChat initChat;
  late _MockSendMessage sendMessage;
  late _FakeSources sources;
  late ChatProvider provider;

  /// Each start, in order, to finish by hand.
  late List<(InitChatParams, Completer<Either<Failure, Unit>>)> starts;

  setUpAll(() {
    registerFallbackValue(
      InitChatParams(source: AnswerSource.cloud, onProgress: (_) {}),
    );
    registerFallbackValue(Message.text(text: '', isUser: true));
  });

  setUp(() {
    initChat = _MockInitChat();
    sendMessage = _MockSendMessage();
    sources = _FakeSources();
    starts = [];
    when(() => initChat(any())).thenAnswer((call) {
      final done = Completer<Either<Failure, Unit>>();
      starts.add((call.positionalArguments.single as InitChatParams, done));
      return done.future;
    });
    provider = ChatProvider(
      initChatUseCase: initChat,
      sendMessageUseCase: sendMessage,
      clearChatUseCase: _MockClearChat(),
      setThinkingUseCase: _MockSetThinking(),
      answerSources: sources,
    );
  });

  Future<void> finishStart([Either<Failure, Unit> result = const Right(unit)]) {
    starts.last.$2.complete(result);
    return pumpEventQueue();
  }

  Future<void> startedOn(AnswerSource source) async {
    sources.saved = source;
    unawaited(provider.init());
    await pumpEventQueue();
    await finishStart();
  }

  Future<void> send([String text = 'Hi']) =>
      provider.send(Message.text(text: text, isUser: true));

  group('ChatProvider', () {
    test('without a choice it asks and starts nothing', () async {
      await provider.init();
      expect(provider.needsSource, isTrue);
      expect(starts, isEmpty);
    });

    test('choosing saves the source and starts it', () async {
      await provider.init();
      unawaited(provider.chooseSource(AnswerSource.cloud));
      await pumpEventQueue();
      expect(provider.needsSource, isFalse);
      expect(sources.saved, AnswerSource.cloud);
      expect(starts.single.$1.source, AnswerSource.cloud);
      await finishStart();
      expect(provider.isInitializing, isFalse);
    });

    test('switching starts a new conversation', () async {
      await startedOn(AnswerSource.onDevice);
      when(() => sendMessage(any()))
          .thenAnswer((_) => Stream.value(TextChunk('Hello')));
      await send();
      expect(provider.chatList, isNotEmpty);

      unawaited(provider.chooseSource(AnswerSource.cloud));
      await pumpEventQueue();
      expect(provider.chatList, isEmpty);
      expect(starts.last.$1.source, AnswerSource.cloud);
    });

    test('picking the source already in use does nothing', () async {
      await startedOn(AnswerSource.cloud);
      await provider.chooseSource(AnswerSource.cloud);
      expect(starts, hasLength(1));
    });

    test('it cannot switch in the middle of a reply', () async {
      await startedOn(AnswerSource.onDevice);
      final reply = StreamController<ChatEvent>();
      when(() => sendMessage(any())).thenAnswer((_) => reply.stream);
      final sending = send();
      await provider.chooseSource(AnswerSource.cloud);
      expect(provider.source, AnswerSource.onDevice);
      await reply.close();
      await sending;
    });

    test('a failed start can be tried again', () async {
      sources.saved = AnswerSource.onDevice;
      unawaited(provider.init());
      await pumpEventQueue();
      await finishStart(Left(ServerFailure()));
      expect(provider.startFailed, isTrue);

      unawaited(provider.chooseSource(AnswerSource.onDevice));
      await pumpEventQueue();
      expect(provider.startFailed, isFalse);
      await finishStart();
      expect(provider.isInitializing, isFalse);
    });

    test('an abandoned download cannot touch the new start', () async {
      sources.saved = AnswerSource.onDevice;
      unawaited(provider.init());
      await pumpEventQueue();
      unawaited(provider.chooseSource(AnswerSource.cloud));
      await pumpEventQueue();

      final (oldParams, oldDone) = starts.first;
      oldParams.onProgress(70);
      oldDone.complete(Left(ServerFailure()));
      await pumpEventQueue();
      expect(provider.installProgress, 0);
      expect(provider.startFailed, isFalse);
      expect(provider.isInitializing, isTrue);

      await finishStart();
      expect(provider.isInitializing, isFalse);
    });

    test('a cloud error is told, even after part of the reply', () async {
      await startedOn(AnswerSource.cloud);
      when(() => sendMessage(any())).thenAnswer((_) async* {
        yield TextChunk('Par');
        throw const CloudModelException(CloudErrorKind.offline, 'x');
      });
      await send();
      expect(provider.chatList, hasLength(3));
      expect(
        (provider.chatList.last as NoReplyEntry).cloudError,
        CloudErrorKind.offline,
      );
    });
  });

  group('screens', () {
    setUp(() {
      final servers = _MockServers();
      sl.registerSingleton<McpHub>(McpHub(servers));
    });
    tearDown(() => sl.reset());

    Future<void> pump(WidgetTester tester, {String language = 'en'}) async {
      await tester.pumpWidget(
        MaterialApp(
          locale: Locale(language),
          supportedLocales: const [Locale('en'), Locale('ar')],
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          builder: (context, child) =>
              // ignore: deprecated_member_use
              MaterialUiCompatibilityBridge(child: child!),
          home: ChangeNotifierProvider.value(
            value: provider,
            child: const ChatScreen(),
          ),
        ),
      );
      await tester.pump();
    }

    Future<void> settle(WidgetTester tester) async {
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
    }

    testWidgets('first launch asks, and says where messages go', (
      tester,
    ) async {
      await provider.init();
      await pump(tester);
      expect(find.byType(ModelChoiceView), findsOneWidget);
      expect(find.textContaining('go to Google'), findsOneWidget);

      await tester.tap(find.text('Cloud'));
      await tester.pump();
      expect(starts.single.$1.source, AnswerSource.cloud);
      expect(find.text('Getting ready…'), findsOneWidget);
    });

    testWidgets('the choice fits a small phone in Arabic', (tester) async {
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await provider.init();
      await pump(tester, language: 'ar');
      expect(find.text('على هذا الهاتف'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('a download can be left for the cloud', (tester) async {
      sources.saved = AnswerSource.onDevice;
      unawaited(provider.init());
      await pump(tester);
      await settle(tester);
      await tester.ensureVisible(find.text('Use cloud instead'));
      await tester.tap(find.text('Use cloud instead'));
      await settle(tester);
      await tester.tap(find.text('Switch'));
      await settle(tester);
      expect(starts.last.$1.source, AnswerSource.cloud);
    });

    testWidgets('a cloud failure does not blame the question', (tester) async {
      sources.saved = AnswerSource.cloud;
      unawaited(provider.init());
      await pump(tester);
      starts.single.$2.complete(const Right(unit));
      await settle(tester);
      when(() => sendMessage(any())).thenAnswer(
        (_) => Stream.error(
          const CloudModelException(CloudErrorKind.other, 'no config'),
        ),
      );
      await send();
      await settle(tester);
      expect(
        find.textContaining("The cloud model couldn't answer"),
        findsOneWidget,
      );
    });

    testWidgets('a failed start offers another try', (tester) async {
      sources.saved = AnswerSource.onDevice;
      unawaited(provider.init());
      await pump(tester);
      starts.single.$2.complete(Left(ServerFailure()));
      await settle(tester);
      expect(find.text("Khadeja couldn't start"), findsOneWidget);
      await tester.tap(find.text('Try again'));
      await tester.pump();
      expect(starts, hasLength(2));
    });

    testWidgets('the drawer warns about the download, and can be cancelled', (
      tester,
    ) async {
      sources.saved = AnswerSource.cloud;
      unawaited(provider.init());
      await pump(tester);
      starts.single.$2.complete(const Right(unit));
      await settle(tester);
      expect(find.textContaining('I answer from the cloud'), findsOneWidget);

      await tester.tap(find.byTooltip('Open navigation menu'));
      await settle(tester);
      await tester.tap(find.text('On this phone'));
      await settle(tester);
      expect(find.textContaining('downloads about 2.6 GB'), findsOneWidget);
      await tester.tap(find.text('Cancel'));
      await settle(tester);
      expect(provider.source, AnswerSource.cloud);
      expect(starts, hasLength(1));

      await tester.tap(find.text('On this phone'));
      await settle(tester);
      await tester.tap(find.text('Switch'));
      await settle(tester);
      expect(starts.last.$1.source, AnswerSource.onDevice);
      expect(find.text('Settings'), findsNothing);
    });
  });
}
