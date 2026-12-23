import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:firebase_ai/firebase_ai.dart' as fb;
import 'package:flutter_edge_ai/engine.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:personal_ai_assistant/features/model_choice/domain/cloud_model_exception.dart';
import 'package:personal_ai_assistant/features/model_choice/data/cloud/cloud_errors.dart';
import 'package:personal_ai_assistant/features/model_choice/data/cloud/cloud_session.dart';

import 'fake_gemini.dart';

void main() {
  CloudSession open(FakeGemini gemini) =>
      CloudSession(gemini(SessionRequest()));

  Future<void> ask(CloudSession session, String text) =>
      session.addQueryChunk(Message.text(text: text, isUser: true));

  List<String?> roles(List<fb.Content> contents) => [
    for (final content in contents) content.role,
  ];

  test('streams the reply and remembers the conversation', () async {
    final gemini = FakeGemini([
      says(['Hel', 'lo']),
      says(['Again']),
    ]);
    final session = open(gemini);

    await ask(session, 'Hi');
    expect(await session.getResponseAsync().toList(), ['Hel', 'lo']);
    await ask(session, 'More');
    expect(await session.getResponse(), 'Again');

    expect(roles(gemini.conversations.last), ['user', 'model', 'user']);
  });

  test('sends photos and recordings with their types', () async {
    final gemini = FakeGemini([
      says(['ok']),
    ]);
    final session = open(gemini);
    final jpeg = Uint8List.fromList([0xFF, 0xD8, 0xFF, 0xE0, 0, 0, 0, 0]);
    await session.addQueryChunk(
      Message.withImage(text: 'What?', imageBytes: jpeg, isUser: true),
    );
    await session.addQueryChunk(
      Message.audioOnly(audioBytes: Uint8List(4), isUser: true),
    );
    await session.getResponse();

    final parts = gemini.conversations.single.single.parts;
    expect(
      [for (final part in parts.whereType<fb.InlineDataPart>()) part.mimeType],
      ['image/jpeg', 'audio/wav'],
    );
    expect(parts.whereType<fb.TextPart>().single.text, 'What?');
  });

  test('tool calls are reported, and their results go back together', () async {
    final callParts = [
      const fb.FunctionCall('a', {'x': 1}, id: '1'),
      const fb.FunctionCall('b', {}, id: '2'),
    ];
    final gemini = FakeGemini([
      calls(callParts),
      says(['Done']),
    ]);
    final session = open(gemini);

    await ask(session, 'Do it');
    await session.getResponse();
    final found = SdkResponseParser.extractToolCalls(session.lastRawResponse!);
    expect([for (final call in found) call.name], ['a', 'b']);
    expect(found.first.args, {'x': 1});
    expect(found.first.id, '1');

    for (final name in ['a', 'b']) {
      await session.addQueryChunk(
        Message.toolResponse(toolName: name, response: {'ok': name}),
      );
    }
    expect(await session.getResponse(), 'Done');
    final sent = gemini.conversations.last;
    expect(roles(sent), ['user', 'model', 'user']);
    // The very same parts, so thought signatures survive.
    expect(sent[1].parts, callParts);
    expect(sent.last.parts.whereType<fb.FunctionResponse>(), hasLength(2));
  });

  test('a failed turn is taken back with its tool calls', () async {
    final gemini = FakeGemini([
      calls([const fb.FunctionCall('a', {})]),
      fails(const SocketException('no network')),
      says(['Hi']),
    ]);
    final session = open(gemini);

    await ask(session, 'Do it');
    await session.getResponse();
    await session.addQueryChunk(
      Message.toolResponse(toolName: 'a', response: {}),
    );
    await expectLater(
      session.getResponse(),
      throwsA(
        isA<CloudModelException>().having(
          (e) => e.kind,
          'kind',
          CloudErrorKind.offline,
        ),
      ),
    );

    await ask(session, 'Hello');
    await session.getResponse();
    expect(roles(gemini.conversations.last), ['user']);
  });

  test('a tool call left without a result is dropped', () async {
    final gemini = FakeGemini([
      calls([const fb.FunctionCall('a', {})]),
      says(['Hi']),
    ]);
    final session = open(gemini);
    await ask(session, 'Do it');
    await session.getResponse();
    await ask(session, 'Never mind');
    await session.getResponse();
    expect(roles(gemini.conversations.last), ['user']);
  });

  test('stopping keeps the text so far, or drops an unstarted turn', () async {
    final live = StreamController<fb.GenerateContentResponse>();
    final silent = StreamController<fb.GenerateContentResponse>();
    final gemini = FakeGemini([
      () => live.stream,
      () => silent.stream,
      says(['Hi']),
    ]);
    final session = open(gemini);

    await ask(session, 'One');
    final first = session.getResponseAsync().toList();
    live.add(reply([const fb.TextPart('Par')]));
    await pumpEventQueue();
    await session.stopGeneration();
    expect(await first, ['Par']);

    await ask(session, 'Two');
    final second = session.getResponseAsync().toList();
    await pumpEventQueue();
    await session.stopGeneration();
    expect(await second, isEmpty);

    await ask(session, 'Three');
    await session.getResponse();
    final sent = gemini.conversations.last;
    expect(roles(sent), ['user', 'model', 'user']);
    expect(jsonEncode(sent.last.toJson()), contains('Three'));
  });

  test('a silent Gemini counts as busy, and the turn is taken back', () async {
    final silent = StreamController<fb.GenerateContentResponse>();
    addTearDown(silent.close);
    final gemini = FakeGemini([
      () => silent.stream,
      says(['Hi']),
    ]);
    final session = CloudSession(
      gemini(SessionRequest()),
      replyTimeout: const Duration(milliseconds: 20),
    );

    await ask(session, 'Lost');
    await expectLater(
      session.getResponse(),
      throwsA(
        isA<CloudModelException>().having(
          (e) => e.kind,
          'kind',
          CloudErrorKind.busy,
        ),
      ),
    );
    await ask(session, 'Again');
    expect(await session.getResponse(), 'Hi');
    expect(roles(gemini.conversations.last), ['user']);
  });

  test('a session closes even when its reply was never read', () async {
    final session = open(FakeGemini([says([])]));
    session.getResponseAsync();
    await session.close();
    expect(session.isClosed, isTrue);
  });

  test('errors are sorted by what the user can do about them', () {
    CloudErrorKind kind(Object error) => toCloudException(error).kind;
    expect(kind(const SocketException('x')), CloudErrorKind.offline);
    expect(kind(TimeoutException('x')), CloudErrorKind.busy);
    expect(
      kind(fb.QuotaExceeded('Gemini Developer API is overloaded.')),
      CloudErrorKind.busy,
    );
    expect(kind(fb.QuotaExceeded('x')), CloudErrorKind.limitReached);
    expect(
      kind(fb.ServerException('Firebase App Check token is invalid.')),
      CloudErrorKind.notVerified,
    );
    expect(kind(fb.ServerException('boom')), CloudErrorKind.other);
  });
}
