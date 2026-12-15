import 'dart:typed_data';

/// Keeps the microphone's 16-bit samples so a finished utterance can be cut
/// out by the sample positions the voice detector reports. Positions count
/// from the first sample ever added; what was taken (and everything before
/// it) is dropped.
class UtteranceBuffer {
  final _bytes = BytesBuilder(copy: false);
  Uint8List _held = Uint8List(0);

  /// Sample index of the first byte in [_held].
  int _offset = 0;

  void add(Uint8List chunk) => _bytes.add(chunk);

  /// Samples [startSample] to [endSample] (exclusive), clamped to what was
  /// received.
  Uint8List take(int startSample, int endSample) {
    if (_bytes.length > 0) {
      _held = Uint8List.fromList([..._held, ..._bytes.takeBytes()]);
    }
    final received = _offset + _held.length ~/ 2;
    final start = startSample.clamp(_offset, received);
    final end = endSample.clamp(start, received);
    final pcm = Uint8List.fromList(
      _held.sublist((start - _offset) * 2, (end - _offset) * 2),
    );
    _held = _held.sublist((end - _offset) * 2);
    _offset = end;
    return pcm;
  }
}
