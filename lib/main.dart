import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_edge_ai/engine.dart';
import 'package:flutter_edge_ai_litertlm/flutter_edge_ai_litertlm.dart';
import 'package:flutter_edge_ai_speech/flutter_edge_ai_speech.dart';
import 'package:material_ui/material_ui.dart';
import 'package:personal_ai_assistant/core/localization/app_strings.dart';
import 'package:personal_ai_assistant/core/services/injection.dart';
import 'package:personal_ai_assistant/features/app_settings/presentation/provider/app_settings_provider.dart';
import 'package:personal_ai_assistant/features/chat/presentation/chat_screen.dart';
import 'package:personal_ai_assistant/features/chat/presentation/provider/chat_provider.dart';
import 'package:personal_ai_assistant/features/speech/presentation/provider/speech_provider.dart';
import 'package:personal_ai_assistant/firebase_options.dart';
import 'package:provider/provider.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  await FlutterEdgeAi.initialize(
    // Caps the reasoning of each reply when thinking mode is on, so the
    // model can't spend the whole output budget thinking and answer nothing.
    inferenceEngines: [LiteRtLmEngine(thinkingTokenBudget: 512)],
    // On-device voice that reads Khadeja's replies aloud (Inflect, English).
    ttsBackends: const [LiteRtTtsBackend()],
    // On-device speech-to-text for voice recordings (Whisper, ar/en).
    sttBackends: const [LiteRtSttBackend()],
    // On-device embeddings (EmbeddingGemma 2), to pick the MCP tools that
    // fit a request by meaning. Downloaded only when a server needs it.
    embeddingBackends: const [LiteRtEmbeddingBackend()],
  );
  await configureInjection();

  runApp(
    ChangeNotifierProvider(
      create: (_) => AppSettingsProvider(),
      child: const MyApp(),
    ),
  );
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  // This widget is the root of your application.
  @override
  Widget build(BuildContext context) {
    final settings = context.watch<AppSettingsProvider>();
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      // Task-switcher title, in the app's language.
      onGenerateTitle: (context) => AppStrings.of(context).assistantName,
      // Arabic switches the whole app to right-to-left.
      locale: settings.locale,
      supportedLocales: AppSettingsProvider.supportedLocales,
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      // The agent package's MCP manager and permission dialog are built on
      // package:flutter/material.dart; the bridge gives them its Theme and
      // MaterialLocalizations, which this material_ui app doesn't provide.
      // ignore: deprecated_member_use
      builder: (context, child) => MaterialUiCompatibilityBridge(child: child!),
      // Light and dark themes from the same seed. Follows the phone unless the
      // user picked light or dark (through Khadeja's change_theme tool).
      theme: _theme(Brightness.light),
      darkTheme: _theme(Brightness.dark),
      themeMode: settings.themeMode,
      home: MultiProvider(
        providers: [
          ChangeNotifierProvider(create: (context) => ChatProvider()..init()),
          ChangeNotifierProvider(create: (context) => SpeechProvider()),
        ],
        child: ChatScreen(),
      ),
    );
  }
}

ThemeData _theme(Brightness brightness) => ThemeData(
  colorScheme: .fromSeed(seedColor: Colors.deepPurple, brightness: brightness),
);
