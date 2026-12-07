import 'dart:convert';

import 'package:flutter_edge_ai/flutter_edge_ai.dart';
import 'package:flutter_edge_ai_agent/flutter_edge_ai_agent.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:personal_ai_assistant/core/skills/tool_intent_bridge.dart';
import 'package:personal_ai_assistant/core/tools/app_tool.dart';
import 'package:personal_ai_assistant/core/tools/tool_registry.dart';
import 'package:personal_ai_assistant/core/tools/tool_result.dart';

class _EchoTool extends AppTool {
  @override
  Tool get definition => const Tool(name: 'echo', description: 'Echoes args');

  @override
  Future<ToolResult> execute(Map<String, dynamic> args) async =>
      ToolSuccess(args);
}

class _FailingTool extends AppTool {
  @override
  Tool get definition => const Tool(name: 'fail', description: 'Fails');

  @override
  Future<ToolResult> execute(Map<String, dynamic> args) async =>
      const ToolFailure(code: 'city_not_found', message: 'No such city.');
}

/// How the agent loop hands a `runIntent(intent, parameters)` call to the
/// executor: a stand-in skill named after the intent.
Skill _intent(String name) => Skill(
  name: name,
  description: '',
  instructions: '',
  type: SkillType.intent,
);

void main() {
  final registry = ToolRegistry([_EchoTool(), _FailingTool()]);

  group('toolIntentHandlers', () {
    test('has one handler per tool, under the tool name', () {
      expect(toolIntentHandlers(registry).keys, ['echo', 'fail']);
    });

    test('runIntent reaches the tool and returns its JSON', () async {
      final executor = NativeIntentExecutor(
        handlers: toolIntentHandlers(registry),
      );

      final result = await executor.execute(_intent('echo'), '{"x": 1}');

      expect(result, isA<TextResult>());
      expect(jsonDecode((result as TextResult).text), {'x': 1});
    });

    test('a failing tool becomes an ErrorResult with its code', () async {
      final executor = NativeIntentExecutor(
        handlers: toolIntentHandlers(registry),
      );

      final result = await executor.execute(_intent('fail'), '{}');

      expect(result, isA<ErrorResult>());
      expect((result as ErrorResult).message, contains('city_not_found'));
    });
  });

  group('toToolResult', () {
    test('round-trips a success', () {
      final back = toToolResult(toSkillResult(const ToolSuccess({'a': 'b'})));
      expect(back, isA<ToolSuccess>());
      expect((back as ToolSuccess).data, {'a': 'b'});
    });

    test('round-trips a failure', () {
      final back = toToolResult(
        toSkillResult(const ToolFailure(code: 'no_internet', message: 'Off')),
      );
      expect(back, isA<ToolFailure>());
      expect((back as ToolFailure).code, 'no_internet');
      expect(back.message, 'Off');
    });

    test('plain text becomes a result field', () {
      final back = toToolResult(const TextResult('hello'));
      expect((back as ToolSuccess).data, {'result': 'hello'});
    });

    test('an error from the executor itself keeps its message', () {
      final back = toToolResult(const ErrorResult('Intent "x" failed'));
      expect((back as ToolFailure).code, 'skill_error');
      expect(back.message, 'Intent "x" failed');
    });
  });
}
