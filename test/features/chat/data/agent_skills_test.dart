import 'package:flutter_test/flutter_test.dart';
import 'package:personal_ai_assistant/core/utils/app_constants.dart';

void main() {
  test('the agent prompt has the skills placeholder', () {
    expect(AppConstants.agentSystemPrompt, contains('__SKILLS__'));
    expect(AppConstants.systemInstruction, isNot(contains('__SKILLS__')));
  });
}
