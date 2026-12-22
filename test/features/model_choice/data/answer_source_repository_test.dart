import 'package:flutter_test/flutter_test.dart';
import 'package:personal_ai_assistant/core/services/storage_injection.dart';
import 'package:personal_ai_assistant/core/utils/app_constants.dart';
import 'package:personal_ai_assistant/features/model_choice/data/answer_source_repository_impl.dart';
import 'package:personal_ai_assistant/features/model_choice/domain/enums/answer_source.dart';
import 'package:personal_ai_assistant/features/voice/data/prompts/voice_prompts.dart';
import 'package:personal_ai_assistant/features/voice/domain/enums/voice_mode.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

void main() {
  late SharedPreferencesWithCache prefs;

  setUp(() async {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    // The app's allow-list: a key missing from it throws.
    prefs = await SharedPreferencesWithCache.create(
      cacheOptions: const SharedPreferencesWithCacheOptions(
        allowList: prefsKeys,
      ),
    );
  });

  AnswerSourceRepositoryImpl repository({required bool installed}) =>
      AnswerSourceRepositoryImpl(
        prefs,
        isInstalled: (file) async =>
            installed && file == 'gemma-4-E2B-it.litertlm',
      );

  test('a new user has no source', () async {
    expect(await repository(installed: false).resolve(), isNull);
  });

  test('a phone that already has the model stays on it', () async {
    expect(await repository(installed: true).resolve(), AnswerSource.onDevice);
  });

  test('the saved choice wins over the installed model', () async {
    final sources = repository(installed: true);
    await sources.save(AnswerSource.cloud);
    expect(await sources.resolve(), AnswerSource.cloud);
  });

  test('only the phone prompts claim to run on the phone', () {
    const claim = "runs privately on the user's device";
    for (final prompt in [
      AppConstants.agentSystemPrompt,
      AppConstants.systemInstruction,
    ]) {
      expect(prompt, contains(claim));
      expect(AppConstants.forCloud(prompt), isNot(contains(claim)));
      expect(AppConstants.forCloud(prompt), contains('cloud'));
    }
    for (final mode in VoiceMode.values) {
      expect(voiceSystemPrompt(mode), contains(claim));
      expect(voiceSystemPrompt(mode, cloud: true), isNot(contains(claim)));
    }
  });
}
