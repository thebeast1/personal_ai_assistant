import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:personal_ai_assistant/features/mcp/data/mcp_result_compactor.dart';

void main() {
  group('compactMcpResult', () {
    test('text that is not JSON comes back as is', () {
      expect(
        compactMcpResult('No pull requests found.'),
        'No pull requests found.',
      );
      expect(compactMcpResult('{not json'), '{not json');
    });

    test('a pull request list keeps what the model needs', () {
      final pr = {
        'number': 42,
        'title': 'Add MCP skills',
        'state': 'closed',
        'merged': true,
        'draft': false,
        'body': 'Line one.\n\n${'word ' * 100}',
        'html_url': 'https://github.com/o/r/pull/42',
        'url': 'https://api.github.com/repos/o/r/pulls/42',
        'diff_url': 'https://github.com/o/r/pull/42.diff',
        'node_id': 'PR_kwDO',
        'user': {
          'login': 'octocat',
          'id': 1,
          'avatar_url': 'https://avatars.githubusercontent.com/u/1',
        },
        'head': {
          'ref': 'feature',
          'sha': 'abc123',
          'repo': {'id': 7},
        },
        'base': {'ref': 'master', 'sha': 'def456'},
        'labels': [
          {'name': 'enhancement', 'color': 'a2eeef', 'id': 3},
        ],
        'assignees': <dynamic>[],
        'milestone': null,
        'merge_commit_sha': 'fff',
        'merged_at': '2026-12-01T10:00:00Z',
      };
      final original = jsonEncode([pr]);

      final compacted = compactMcpResult(original);
      final list = jsonDecode(compacted) as List<dynamic>;
      final kept = list.single as Map<String, dynamic>;

      expect(kept['number'], 42);
      expect(kept['title'], 'Add MCP skills');
      expect(kept['state'], 'closed');
      expect(kept['merged'], true);
      expect(kept['draft'], false);
      expect(kept['html_url'], 'https://github.com/o/r/pull/42');
      expect(kept['user'], 'octocat');
      expect(kept['head'], 'feature');
      expect(kept['base'], 'master');
      expect(kept['labels'], ['enhancement']);
      expect(kept['merged_at'], '2026-12-01T10:00:00Z');
      for (final dropped in [
        'url',
        'diff_url',
        'node_id',
        'assignees',
        'milestone',
        'merge_commit_sha',
      ]) {
        expect(kept.containsKey(dropped), isFalse, reason: dropped);
      }
      final body = kept['body'] as String;
      expect(body, startsWith('Line one. word'));
      expect(body, endsWith('…'));
      expect(body.length, mcpMaxTextChars + 1);
      expect(compacted.length, lessThan(original.length ~/ 2));
    });

    test('a short text keeps its line breaks', () {
      final compacted = compactMcpResult(jsonEncode({'body': 'a\nb'}));
      expect(jsonDecode(compacted), {'body': 'a\nb'});
    });
  });
}
