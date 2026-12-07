import 'package:flutter_edge_ai_agent/flutter_edge_ai_agent.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:personal_ai_assistant/core/tools/tool_result.dart';
import 'package:personal_ai_assistant/features/chat/data/data_sources/agent_event_mapper.dart';
import 'package:personal_ai_assistant/features/chat/domain/entities/chat_event.dart';

void main() {
  test('a skill turn becomes a tool card then the reply text', () async {
    final events = await agentToChatEvents(
      Stream.fromIterable(const [
        SkillLoadEvent('current-time'),
        ToolCallEvent(
          toolName: AgentToolNames.runIntent,
          args: {'intent': 'get_current_time', 'parameters': '{}'},
        ),
        ToolResultEvent(
          toolName: AgentToolNames.runIntent,
          result: TextResult('{"time": "10:30"}'),
        ),
        TextChunkEvent('It is '),
        TextChunkEvent(''),
        TextChunkEvent('10:30.'),
        DoneEvent('It is 10:30.'),
      ]),
    ).toList();

    expect(events, hasLength(3));
    final tool = events[0] as ToolExecuted;
    expect(tool.toolName, 'get_current_time');
    expect((tool.result as ToolSuccess).data, {'time': '10:30'});
    expect((events[1] as TextChunk).text, 'It is ');
    expect((events[2] as TextChunk).text, '10:30.');
  });

  test('a failed intent becomes a ToolExecuted with a failure', () async {
    final events = await agentToChatEvents(
      Stream.fromIterable(const [
        ToolCallEvent(
          toolName: AgentToolNames.runIntent,
          args: {'intent': 'get_weather', 'parameters': '{}'},
        ),
        ToolResultEvent(
          toolName: AgentToolNames.runIntent,
          result: ErrorResult('{"error":"city_not_found","message":"x"}'),
        ),
        AgentErrorEvent('{"error":"city_not_found"}'),
      ]),
    ).toList();

    expect(events, hasLength(1));
    final tool = events.single as ToolExecuted;
    expect(tool.toolName, 'get_weather');
    expect((tool.result as ToolFailure).code, 'city_not_found');
  });

  test('a JS skill becomes a ToolExecuted under the skill name', () async {
    final events = await agentToChatEvents(
      Stream.fromIterable(const [
        ToolCallEvent(
          toolName: AgentToolNames.runIntent,
          args: {'intent': 'get_current_location', 'parameters': '{}'},
        ),
        ToolResultEvent(
          toolName: AgentToolNames.runIntent,
          result: TextResult('{"latitude": 30.0, "longitude": 31.2}'),
        ),
        ToolCallEvent(
          toolName: AgentToolNames.runSkill,
          args: {'skillName': 'prayer-times', 'data': '{"prayer": "asr"}'},
        ),
        ToolResultEvent(
          toolName: AgentToolNames.runSkill,
          result: TextResult('{"timings": {"asr": "14:37"}}'),
        ),
      ]),
    ).toList();

    expect(events.map((e) => (e as ToolExecuted).toolName), [
      'get_current_location',
      'prayer-times',
    ]);
    final prayer = events.last as ToolExecuted;
    expect((prayer.result as ToolSuccess).data, {
      'timings': {'asr': '14:37'},
    });
  });

  test('loads, errors and the iteration cap add nothing to the chat', () async {
    final events = await agentToChatEvents(
      Stream.fromIterable(const [
        SkillLoadEvent('missing', found: false),
        AgentErrorEvent('Skill "missing" not found.'),
        MaxIterationsEvent(8),
      ]),
    ).toList();

    expect(events, isEmpty);
  });
}
