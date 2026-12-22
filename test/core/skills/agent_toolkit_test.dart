import 'package:flutter/services.dart';
import 'package:flutter_edge_ai_agent/flutter_edge_ai_agent.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:personal_ai_assistant/core/skills/agent_toolkit.dart';
import 'package:personal_ai_assistant/features/app_settings/tool/change_language_tool.dart';
import 'package:personal_ai_assistant/features/app_settings/tool/change_theme_tool.dart';
import 'package:personal_ai_assistant/features/location/tool/get_current_location_tool.dart';
import 'package:personal_ai_assistant/features/time/tool/get_current_time_tool.dart';
import 'package:personal_ai_assistant/features/weather/tool/get_local_weather_tool.dart';
import 'package:personal_ai_assistant/features/weather/tool/get_weather_tool.dart';

/// Serves SKILL.md files from memory instead of the app bundle.
class _FakeBundle extends CachingAssetBundle {
  _FakeBundle(this.files);

  final Map<String, String> files;

  @override
  Future<ByteData> load(String key) async {
    final text = files[key];
    if (text == null) throw ArgumentError.value(key, 'key', 'No such asset');
    return ByteData.sublistView(Uint8List.fromList(text.codeUnits));
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('bundled skills', () {
    test('every skill loads from the app bundle and parses', () async {
      final skills = await loadAppSkills(rootBundle);

      expect(skills.map((s) => s.name), appSkillNames);
    });

    test(
      'current-time is an intent skill that runs get_current_time',
      () async {
        final skill = (await loadAppSkills(rootBundle))
            .singleWhere((s) => s.name == 'current-time');

        expect(skill.type, SkillType.intent);
        expect(
          skill.instructions,
          contains('intent: ${GetCurrentTimeTool.toolName}'),
        );
      },
    );

    test('weather is an intent skill that runs both weather tools', () async {
      final skill = (await loadAppSkills(rootBundle))
          .singleWhere((s) => s.name == 'weather');

      expect(skill.type, SkillType.intent);
      expect(
        skill.instructions,
        contains('intent: ${GetWeatherTool.toolName}'),
      );
      expect(
        skill.instructions,
        contains('intent: ${GetLocalWeatherTool.toolName}'),
      );
      expect(skill.description, contains('الطقس'));
    });

    test('app-settings is an intent skill for theme and language', () async {
      final skill = (await loadAppSkills(rootBundle))
          .singleWhere((s) => s.name == 'app-settings');

      expect(skill.type, SkillType.intent);
      expect(
        skill.instructions,
        contains('intent: ${ChangeThemeTool.toolName}'),
      );
      expect(
        skill.instructions,
        contains('intent: ${ChangeLanguageTool.toolName}'),
      );
      expect(skill.description, contains('الوضع الداكن'));
    });
  });

  test('prayer-times is a JS skill whose page is bundled', () async {
    final skills = await loadAppSkills(rootBundle);
    final skill = skills.singleWhere((s) => s.name == 'prayer-times');

    expect(skill.type, SkillType.js);
    expect(
      skill.instructions,
      contains('intent `${GetCurrentLocationTool.toolName}`'),
    );

    final source = jsSourceFor(skill) as AssetJsSource;
    expect(source.assetKey, 'assets/skills/prayer-times/scripts/index.html');
    final html = await rootBundle.loadString(source.assetKey);
    expect(html, contains('window.ai_edge_gallery_get_result'));
  });

  test('a SKILL.md named differently from its folder is rejected', () async {
    final bundle = _FakeBundle({
      'assets/skills/current-time/SKILL.md':
          '---\nname: other\ndescription: d\n---\nbody',
    });

    expect(() => loadAppSkills(bundle), throwsStateError);
  });
}
