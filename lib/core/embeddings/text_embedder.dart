import 'package:flutter_edge_ai/flutter_edge_ai.dart';
import 'package:flutter_edge_ai_litertlm/flutter_edge_ai_litertlm.dart';

/// Turns text into vectors whose closeness follows meaning.
///
/// Queries and documents are embedded differently: the model adds a
/// different task prefix to each, so a short question lands near the
/// longer text that answers it.
abstract class TextEmbedder {
  Future<List<double>> embedQuery(String text);

  Future<List<List<double>>> embedDocuments(List<String> texts);
}

/// [TextEmbedder] on the phone: EmbeddingGemma 2 Text 270M (165 MB, 768
/// dimensions), downloaded and loaded on first use.
///
/// Needs `LiteRtEmbeddingBackend` in `FlutterEdgeAi.initialize` (main.dart).
class EdgeTextEmbedder implements TextEmbedder {
  Future<EmbeddingModel>? _model;

  /// Installs (a no-op once installed) and loads the model, once. A failed
  /// attempt is forgotten so the next call tries again.
  Future<EmbeddingModel> _load() => _model ??= () async {
    try {
      await FlutterEdgeAi.installEmbedder()
          .fromCatalog(LiteRtEmbedders.embeddinggemma2Text270m.generic)
          .install();
      return await FlutterEdgeAi.getActiveEmbedder();
    } catch (_) {
      _model = null;
      rethrow;
    }
  }();

  @override
  Future<List<double>> embedQuery(String text) async {
    final model = await _load();
    return model.embed(
      EmbeddingInput.text(text),
      taskType: TaskType.retrievalQuery,
    );
  }

  @override
  Future<List<List<double>>> embedDocuments(List<String> texts) async {
    final model = await _load();
    return model.embedAll(
      [for (final text in texts) EmbeddingInput.text(text)],
      taskType: TaskType.retrievalDocument,
    );
  }
}
