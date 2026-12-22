import 'package:flutter_edge_ai/flutter_edge_ai.dart' show CancelToken;
import 'package:flutter_test/flutter_test.dart';
import 'package:personal_ai_assistant/features/chat/data/data_sources/chat_data_source.dart';

void main() {
  late StartQueue queue;
  late List<String> order;

  /// Runs until cancelled, like a download.
  Future<void> download(CancelToken token) async {
    order.add('download starts');
    try {
      await token.whenCancelled;
      token.throwIfCancelled();
    } finally {
      order.add('download ends');
    }
  }

  setUp(() {
    queue = StartQueue();
    order = [];
  });

  test('a new start cancels the one before and waits for it to end', () async {
    final first = expectLater(queue.run(download), throwsA(anything));
    await pumpEventQueue();
    await queue.run((_) async => order.add('second starts'));
    await first;
    expect(order, ['download starts', 'download ends', 'second starts']);
  });

  test('a start replaced while it was waiting never begins', () async {
    final first = expectLater(queue.run(download), throwsA(anything));
    final second = expectLater(
      queue.run((_) async => order.add('second starts')),
      throwsA(anything),
    );
    await queue.run((_) async => order.add('third starts'));
    await Future.wait([first, second]);
    expect(order, ['third starts']);
  });

  test('a failed start does not block the next one', () async {
    await expectLater(
      queue.run((_) async => throw StateError('no space')),
      throwsStateError,
    );
    await queue.run((_) async => order.add('starts'));
    expect(order, ['starts']);
  });
}
