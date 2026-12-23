import 'package:firebase_ai/firebase_ai.dart' as fb;
import 'package:flutter_edge_ai/engine.dart';

/// Answers from a list of scripted turns and records what it was sent.
class FakeGemini {
  FakeGemini(this.turns);

  final List<Stream<fb.GenerateContentResponse> Function()> turns;
  final conversations = <List<fb.Content>>[];
  final requests = <SessionRequest>[];

  Stream<fb.GenerateContentResponse> Function(List<fb.Content>) call(
    SessionRequest request,
  ) {
    requests.add(request);
    return (conversation) {
      conversations.add(conversation);
      return turns[conversations.length - 1]();
    };
  }
}

fb.GenerateContentResponse reply(List<fb.Part> parts) =>
    fb.GenerateContentResponse([
      fb.Candidate(fb.Content.model(parts), null, null, null, null),
    ], null);

Stream<fb.GenerateContentResponse> Function() says(List<String> chunks) =>
    () => Stream.fromIterable([
      for (final chunk in chunks) reply([fb.TextPart(chunk)]),
    ]);

Stream<fb.GenerateContentResponse> Function() calls(
  List<fb.FunctionCall> calls,
) =>
    () => Stream.value(reply(calls));

Stream<fb.GenerateContentResponse> Function() fails(Object error) =>
    () => Stream.error(error);
