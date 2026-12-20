import 'dart:math' as math;

/// How close two vectors point, from -1 to 1. A zero vector scores 0.
double cosineSimilarity(List<double> a, List<double> b) {
  if (a.length != b.length) {
    throw ArgumentError('Vectors differ in length: ${a.length} vs ${b.length}');
  }
  var dot = 0.0, normA = 0.0, normB = 0.0;
  for (var i = 0; i < a.length; i++) {
    dot += a[i] * b[i];
    normA += a[i] * a[i];
    normB += b[i] * b[i];
  }
  if (normA == 0 || normB == 0) return 0;
  return dot / (math.sqrt(normA) * math.sqrt(normB));
}

/// The keys of [vectors] closest to [query], closest first, at most [k].
List<K> topKBySimilarity<K>(
  List<double> query,
  Map<K, List<double>> vectors, {
  required int k,
}) {
  final scored = [
    for (final MapEntry(:key, :value) in vectors.entries)
      (key, cosineSimilarity(query, value)),
  ]..sort((a, b) => b.$2.compareTo(a.$2));
  return [for (final (key, _) in scored.take(k)) key];
}
