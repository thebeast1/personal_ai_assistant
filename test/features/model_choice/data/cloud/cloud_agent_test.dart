import 'package:firebase_ai/firebase_ai.dart' as fb;
import 'package:flutter_edge_ai/engine.dart';
import 'package:flutter_edge_ai_agent/flutter_edge_ai_agent.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:personal_ai_assistant/core/tools/tool_result.dart';
import 'package:personal_ai_assistant/features/chat/data/data_sources/agent_event_mapper.dart';
import 'package:personal_ai_assistant/features/chat/domain/entities/chat_event.dart';
import 'package:personal_ai_assistant/features/model_choice/data/cloud/cloud_converters.dart';
import 'package:personal_ai_assistant/features/model_choice/data/cloud/cloud_model.dart';
import 'package:personal_ai_assistant/features/model_choice/data/cloud/cloud_model_exception.dart';

import 'fake_gemini.dart';

void main() {
  Future<AgentSession> agentOn(FakeGemini gemini) => AgentSession.fromModel(
    CloudInferenceModel(gemini: gemini.call),
    registry: SkillRegistry()
      ..add(
        parseSkillMd(
          '---\nname: weather\ndescription: The weather\n---\nRun get_weather.',
        ),
        selected: true,
      ),
    executors: [
      NativeIntentExecutor(
        handlers: {'get_weather': (_) async => TextResult('{"temp": 21}')},
      ),
      TextSkillExecutor(),
    ],
    modelType: ModelType.gemma4,
    supportImage: true,
    supportAudio: true,
    systemPromptTemplate: 'Skills: __SKILLS__',
  );

  test('the agent loads a skill, runs a tool and answers on Gemini', () async {
    final gemini = FakeGemini([
      calls([
        const fb.FunctionCall('loadSkill', {'skillName': 'weather'}),
      ]),
      calls([
        const fb.FunctionCall('runIntent', {
          'intent': 'get_weather',
          'parameters': '{}',
        }),
      ]),
      says(['It is ', '21 degrees.']),
    ]);
    final agent = await agentOn(gemini);

    final events = await agentToChatEvents(agent.ask('Weather?')).toList();

    final tool = events.whereType<ToolExecuted>().single;
    expect(tool.toolName, 'get_weather');
    expect((tool.result as ToolSuccess).data, {'temp': 21});
    expect(
      events.whereType<TextChunk>().map((e) => e.text).join(),
      'It is 21 degrees.',
    );
    expect(gemini.requests.single.systemInstruction, contains('weather'));
    expect(gemini.requests.single.tools, isNotEmpty);
    await agent.close();
  });

  test('a cloud error reaches the chat with its reason', () async {
    final agent = await agentOn(FakeGemini([fails(fb.QuotaExceeded('limit'))]));
    await expectLater(
      agentToChatEvents(agent.ask('Hi')).toList(),
      throwsA(
        isA<CloudModelException>().having(
          (e) => e.kind,
          'kind',
          CloudErrorKind.limitReached,
        ),
      ),
    );
  });

  test('tool schemas keep types, choices and what is required', () {
    final json = toDeclaration(
      const Tool(
        name: 'set',
        description: 'Sets it',
        parameters: {
          'type': 'object',
          'properties': {
            'mode': {
              'type': 'string',
              'enum': ['a', 'b'],
            },
            'count': {'type': 'integer', 'description': 'How many'},
          },
          'required': ['mode'],
        },
      ),
    ).toJson();
    final parameters = json['parameters']! as Map;
    expect(parameters['required'], ['mode']);
    final properties = parameters['properties'] as Map;
    expect((properties['mode'] as Map)['enum'], ['a', 'b']);
    expect((properties['count'] as Map)['type'], 'INTEGER');
  });
}
