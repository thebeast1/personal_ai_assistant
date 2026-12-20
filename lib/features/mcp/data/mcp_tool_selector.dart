import 'package:flutter/foundation.dart';
import 'package:flutter_edge_ai_agent/flutter_edge_ai_agent.dart';

import '../../../core/embeddings/semantic_ranker.dart';
import '../../../core/embeddings/text_embedder.dart';

/// Picks, by meaning, the MCP tools that fit a request, so a loaded MCP
/// skill lists those few instead of every tool on the server. A server like
/// GitHub's has dozens, and each tool's description and arguments take room
/// in the on-device model's 4096-token context.
///
/// Every failure keeps all tools (a null pick): narrowing is an optimization,
/// never a reason for a request to fail.
class McpToolSelector {
  McpToolSelector(this._embedder, {this.maxTools = 5});

  final TextEmbedder _embedder;

  /// How many tools a narrowed skill lists.
  final int maxTools;

  /// Vectors by the text they were made from ([_textOf]), so a tool whose
  /// description changes is embedded again and a renamed one is not lost.
  final Map<String, List<double>> _vectors = {};

  /// Whether [tools] are too many to list in full.
  bool needsSelection(List<McpTool> tools) => tools.length > maxTools;

  /// Embeds the tools not embedded yet. Call it ahead of [pick], in the
  /// background: indexing dozens of tools takes seconds on a phone.
  Future<void> index(List<McpTool> tools) async {
    final missing = {
      for (final tool in tools)
        if (!_vectors.containsKey(_textOf(tool))) _textOf(tool),
    }.toList();
    if (missing.isEmpty) return;
    final vectors = await _embedder.embedDocuments(missing);
    for (var i = 0; i < missing.length; i++) {
      _vectors[missing[i]] = vectors[i];
    }
  }

  /// The names of the [maxTools] tools closest to [request], or null to keep
  /// them all: when they already fit, when one is not indexed yet, or when
  /// the embedder fails.
  Future<Set<String>?> pick(
    List<McpTool> tools, {
    required String request,
  }) async {
    if (!needsSelection(tools)) return null;
    final byName = <String, List<double>>{};
    for (final tool in tools) {
      final vector = _vectors[_textOf(tool)];
      if (vector == null) return null;
      byName[tool.name] = vector;
    }
    try {
      final query = await _embedder.embedQuery(request);
      return topKBySimilarity(query, byName, k: maxTools).toSet();
    } catch (e) {
      debugPrint('MCP tool selection skipped: $e');
      return null;
    }
  }

  /// What a tool is embedded as: its name in words and the start of its
  /// description, well under the model's 1024-token input limit.
  static String _textOf(McpTool tool) {
    final name = tool.name.replaceAll(RegExp('[_-]+'), ' ');
    final description = tool.description.trim();
    final short = description.length <= 400
        ? description
        : description.substring(0, 400);
    return short.isEmpty ? name : '$name: $short';
  }
}
