import 'package:flutter_edge_ai_agent/flutter_edge_ai_agent.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:personal_ai_assistant/core/embeddings/text_embedder.dart';
import 'package:personal_ai_assistant/features/mcp/data/mcp_tool_selector.dart';

/// Puts each text on an axis by its first keyword, so tests read like the
/// real thing without a model.
class _KeywordEmbedder implements TextEmbedder {
  static const _axes = ['issue', 'pull', 'repo', 'user', 'release'];

  int documentCalls = 0;
  bool fail = false;

  List<double> _vector(String text) {
    final lower = text.toLowerCase();
    return [for (final axis in _axes) lower.contains(axis) ? 1.0 : 0.0];
  }

  @override
  Future<List<double>> embedQuery(String text) async {
    if (fail) throw StateError('no embedder');
    return _vector(text);
  }

  @override
  Future<List<List<double>>> embedDocuments(List<String> texts) async {
    if (fail) throw StateError('no embedder');
    documentCalls++;
    return [for (final text in texts) _vector(text)];
  }
}

void main() {
  const tools = [
    McpTool(name: 'list_issues', description: 'Lists issues.'),
    McpTool(name: 'create_issue', description: 'Opens an issue.'),
    McpTool(name: 'list_pull_requests', description: 'Lists pull requests.'),
    McpTool(name: 'get_repo', description: 'Reads a repo.'),
    McpTool(name: 'get_user', description: 'Reads a user.'),
    McpTool(name: 'list_releases', description: 'Lists releases.'),
  ];

  late _KeywordEmbedder embedder;
  late McpToolSelector selector;

  setUp(() {
    embedder = _KeywordEmbedder();
    selector = McpToolSelector(embedder, maxTools: 2);
  });

  test('needs no selection when the tools already fit', () async {
    expect(selector.needsSelection(tools.take(2).toList()), isFalse);
    expect(selector.needsSelection(tools), isTrue);
  });

  test('keeps every tool before the tools are indexed', () async {
    expect(await selector.pick(tools, request: 'open an issue'), isNull);
  });

  test('picks the tools closest to the request once indexed', () async {
    await selector.index(tools);

    final picked = await selector.pick(tools, request: 'show my open issues');

    expect(picked, {'list_issues', 'create_issue'});
  });

  test('indexes each tool once', () async {
    await selector.index(tools);
    await selector.index(tools);

    expect(embedder.documentCalls, 1);
  });

  test('keeps every tool when the embedder fails', () async {
    await selector.index(tools);
    embedder.fail = true;

    expect(await selector.pick(tools, request: 'issues'), isNull);
  });

  test('keeps every tool when a tool is not indexed yet', () async {
    await selector.index(tools);
    final more = [...tools, const McpTool(name: 'star_repo')];

    expect(await selector.pick(more, request: 'issues'), isNull);
  });
}
