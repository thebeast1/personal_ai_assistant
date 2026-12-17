import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:personal_ai_assistant/features/voice/data/data_sources/utterance_buffer.dart';

/// [from]..[to] (exclusive) as 16-bit samples whose value is their index.
Uint8List samples(int from, int to) {
  final data = ByteData((to - from) * 2);
  for (var i = from; i < to; i++) {
    data.setInt16((i - from) * 2, i, Endian.little);
  }
  return data.buffer.asUint8List();
}

List<int> values(Uint8List pcm) => [
  for (var i = 0; i < pcm.length; i += 2)
    ByteData.sublistView(pcm).getInt16(i, Endian.little),
];

void main() {
  test('take returns the samples between two positions', () {
    final buffer = UtteranceBuffer()
      ..add(samples(0, 10))
      ..add(samples(10, 20));
    expect(values(buffer.take(3, 12)), [3, 4, 5, 6, 7, 8, 9, 10, 11]);
  });

  test('positions stay absolute after a take', () {
    final buffer = UtteranceBuffer()..add(samples(0, 20));
    buffer.take(3, 12);
    expect(values(buffer.take(15, 18)), [15, 16, 17]);
  });

  test('take past what was received is clamped', () {
    final buffer = UtteranceBuffer()..add(samples(0, 10));
    expect(values(buffer.take(8, 50)), [8, 9]);
  });
}
