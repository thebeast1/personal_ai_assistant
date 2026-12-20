import 'package:flutter_test/flutter_test.dart';
import 'package:personal_ai_assistant/core/embeddings/semantic_ranker.dart';

void main() {
  group('cosineSimilarity', () {
    test('is 1 for the same direction, whatever the length', () {
      expect(cosineSimilarity([1, 2], [2, 4]), closeTo(1, 1e-9));
    });

    test('is 0 for perpendicular vectors', () {
      expect(cosineSimilarity([1, 0], [0, 3]), closeTo(0, 1e-9));
    });

    test('is 0 for a zero vector instead of dividing by zero', () {
      expect(cosineSimilarity([0, 0], [1, 1]), 0);
    });

    test('throws when the lengths differ', () {
      expect(() => cosineSimilarity([1], [1, 2]), throwsArgumentError);
    });
  });

  group('topKBySimilarity', () {
    final vectors = {
      'weather': [1.0, 0.0],
      'time': [0.0, 1.0],
      'rain': [0.9, 0.1],
    };

    test('returns the closest keys first, at most k', () {
      expect(topKBySimilarity([1, 0], vectors, k: 2), ['weather', 'rain']);
    });

    test('returns every key when k is larger than the map', () {
      expect(topKBySimilarity([0, 1], vectors, k: 10), hasLength(3));
    });
  });
}
