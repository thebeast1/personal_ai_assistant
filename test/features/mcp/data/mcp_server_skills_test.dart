import 'package:flutter_edge_ai_agent/flutter_edge_ai_agent.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:personal_ai_assistant/features/mcp/data/mcp_server_skills.dart';

void main() {
  const lights = McpTool(
    name: 'turn_on_light',
    description: 'Turns on a light.',
    inputSchema: {
      'type': 'object',
      'properties': {
        'room': {
          'type': 'string',
          'description': 'The room.',
          'enum': ['kitchen', 'bedroom'],
        },
        'brightness': {'type': 'integer'},
      },
      'required': ['room'],
    },
  );
  const status = McpTool(name: 'get_status');
  const hidden = McpTool(name: 'factory_reset', enabled: false);

  const home = McpServerConfig(
    url: 'https://home.example/mcp',
    name: 'Home Assistant',
    tools: [lights, status, hidden],
  );

  group('mcpSkillName', () {
    test('is mcp- and the server name in kebab case', () {
      expect(mcpSkillName(home), 'mcp-home-assistant');
    });

    test('falls back to the host when the server has no name', () {
      expect(
        mcpSkillName(const McpServerConfig(url: 'https://api.example.com/mcp')),
        'mcp-api-example-com',
      );
    });
  });

  group('mcpServerSkills', () {
    test('skips disabled servers and servers with no enabled tool', () {
      final skills = mcpServerSkills([
        home,
        home.copyWith(url: 'https://off/mcp', name: 'Off', enabled: false),
        const McpServerConfig(
          url: 'https://empty/mcp',
          name: 'Empty',
          tools: [hidden],
        ),
      ]);

      expect(skills.map((s) => s.name), ['mcp-home-assistant']);
    });

    test('gives servers with the same name different skill names', () {
      final skills = mcpServerSkills([
        home,
        home.copyWith(url: 'https://other/mcp'),
      ]);

      expect(skills.map((s) => s.name), [
        'mcp-home-assistant',
        'mcp-home-assistant-2',
      ]);
    });
  });

  group('mcpServerSkill', () {
    final skill = mcpServerSkill(home);

    test('is an MCP skill that tells the model to call run_mcp', () {
      expect(skill.type, SkillType.mcp);
      expect(skill.instructions, contains('`run_mcp`'));
      // Parsing the same text again must also give an MCP skill.
      expect(inferSkillType(skill.instructions), SkillType.mcp);
    });

    test('points the model at allowed values and away from counting', () {
      final skill = mcpServerSkill(home);
      expect(skill.instructions, contains('allowed values'));
      expect(skill.instructions, contains('open, closed or all'));
      expect(skill.instructions, contains('"how many"'));
    });

    test('has no notes section without a note', () {
      final skill = mcpServerSkill(home);
      expect(skill.instructions, isNot(contains('Notes from the user')));
      expect(skill.instructions, contains('ask the user for it'));
    });

    test('puts the user\'s note in the skill and points the model at it', () {
      final skill = mcpServerSkill(
        home,
        note: ' My GitHub username is octocat. ',
      );
      expect(skill.instructions, contains('## Notes from the user'));
      expect(
        skill.instructions,
        contains('\nMy GitHub username is octocat.\n'),
      );
      expect(skill.instructions, contains('take it from the notes'));
    });

    test('mcpServerSkills gives each server its own note', () {
      const other = McpServerConfig(
        url: 'https://other.example/mcp',
        name: 'Other',
        tools: [status],
      );
      final skills = mcpServerSkills(
        [home, other],
        notes: {home.url: 'Home note'},
      );
      expect(skills.first.instructions, contains('Home note'));
      expect(skills.last.instructions, isNot(contains('Home note')));
    });

    test('lists only enabled tools, in the description too', () {
      expect(skill.description, contains('turn_on_light, get_status'));
      expect(skill.description, isNot(contains('factory_reset')));
      expect(skill.instructions, contains('### turn_on_light'));
      expect(skill.instructions, contains('### get_status'));
      expect(skill.instructions, isNot(contains('factory_reset')));
    });

    test('onlyTools narrows the instructions but not the description', () {
      final narrowed = mcpServerSkill(home, onlyTools: {'get_status'});

      // The description is in the system prompt: it must not change.
      expect(narrowed.description, skill.description);
      expect(narrowed.instructions, contains('### get_status'));
      expect(narrowed.instructions, isNot(contains('### turn_on_light')));
      expect(narrowed.instructions, contains('turn_on_light'));
    });

    test('mcpServerSkills narrows each server by its URL', () {
      final skills = mcpServerSkills(
        [home],
        onlyTools: {home.url: {'turn_on_light'}},
      );

      expect(skills.single.instructions, isNot(contains('### get_status')));
    });

    test('describes each argument from the input schema', () {
      expect(
        skill.instructions,
        contains(
          '- `room` (string, required): The room. '
          'One of: `kitchen`, `bedroom`.',
        ),
      );
      expect(
        skill.instructions,
        contains('- `brightness` (integer, optional)'),
      );
      expect(skill.instructions, contains('Arguments: none.'));
    });

    test('cuts long descriptions to keep the skill small', () {
      final long = mcpServerSkill(
        McpServerConfig(
          url: 'https://github.example/mcp',
          name: 'GitHub',
          tools: [
            McpTool(
              name: 'list_issues',
              description:
                  'List issues in a repository.\n\nPagination: ${'x' * 500}',
              inputSchema: {
                'properties': {
                  'owner': {'type': 'string', 'description': 'y' * 300},
                },
              },
            ),
          ],
        ),
      );

      expect(long.instructions, contains('List issues in a repository.\n'));
      expect(long.instructions, isNot(contains('Pagination')));
      expect(long.instructions, contains('${'y' * 97}...'));
      expect(long.instructions, isNot(contains('y' * 98)));
    });
  });
}
