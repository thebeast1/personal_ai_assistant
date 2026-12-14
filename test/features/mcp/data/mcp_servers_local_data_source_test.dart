import 'dart:convert';

import 'package:flutter_edge_ai_agent/flutter_edge_ai_agent.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:personal_ai_assistant/features/mcp/data/data_sources/mcp_servers_local_data_source.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _MockPrefs extends Mock implements SharedPreferencesWithCache {}

/// Keeps secrets in a map.
class _FakeSecureStorage extends Fake implements FlutterSecureStorage {
  final values = <String, String>{};

  @override
  Future<String?> read({
    required String key,
    Object? iOptions,
    Object? aOptions,
    Object? lOptions,
    Object? webOptions,
    Object? mOptions,
    Object? wOptions,
  }) async => values[key];

  @override
  Future<void> write({
    required String key,
    required String? value,
    Object? iOptions,
    Object? aOptions,
    Object? lOptions,
    Object? webOptions,
    Object? mOptions,
    Object? wOptions,
  }) async {
    if (value == null) {
      values.remove(key);
    } else {
      values[key] = value;
    }
  }

  @override
  Future<void> delete({
    required String key,
    Object? iOptions,
    Object? aOptions,
    Object? lOptions,
    Object? webOptions,
    Object? mOptions,
    Object? wOptions,
  }) async => values.remove(key);
}

void main() {
  late _MockPrefs prefs;
  late _FakeSecureStorage secure;
  late McpServersLocalDataSourceImpl dataSource;
  String? savedJson;

  const url = 'https://home.example/mcp';
  final tokenKey = McpServersLocalDataSourceImpl.headerValueKey(url);

  const server = McpServerConfig(
    url: url,
    name: 'Home',
    headerName: 'Authorization',
    headerValue: 'Bearer secret-token',
    tools: [
      McpTool(
        name: 'turn_on',
        description: 'Turns on.',
        inputSchema: {'type': 'object'},
        alwaysAllow: true,
      ),
      McpTool(name: 'reset', enabled: false),
    ],
  );

  setUp(() {
    prefs = _MockPrefs();
    secure = _FakeSecureStorage();
    dataSource = McpServersLocalDataSourceImpl(prefs, secure);
    savedJson = null;
    when(() => prefs.getString(McpServersLocalDataSourceImpl.serversKey))
        .thenAnswer((_) => savedJson);
    when(() => prefs.setString(McpServersLocalDataSourceImpl.serversKey, any()))
        .thenAnswer((invocation) async {
          savedJson = invocation.positionalArguments[1] as String;
        });
  });

  test('nothing saved reads as no servers', () async {
    expect(await dataSource.read(), isEmpty);
  });

  test('broken JSON reads as no servers', () async {
    savedJson = 'not json';
    expect(await dataSource.read(), isEmpty);
  });

  test('saves the token in secure storage, not in preferences', () async {
    await dataSource.save([server]);

    expect(savedJson, isNot(contains('secret-token')));
    expect(secure.values[tokenKey], 'Bearer secret-token');
  });

  test('reads back what it saved, token and tool switches included', () async {
    await dataSource.save([server]);
    final [read] = await dataSource.read();

    expect(read.url, url);
    expect(read.name, 'Home');
    expect(read.headerName, 'Authorization');
    expect(read.headerValue, 'Bearer secret-token');
    expect(read.tools.map((t) => (t.name, t.enabled, t.alwaysAllow)), [
      ('turn_on', true, true),
      ('reset', false, false),
    ]);
    expect(read.tools.first.inputSchema, {'type': 'object'});
  });

  test('removing a server deletes its token', () async {
    await dataSource.save([server]);
    await dataSource.save([]);

    expect(secure.values, isEmpty);
    expect(jsonDecode(savedJson!), isEmpty);
  });

  group('notes', () {
    String? notesJson;

    setUp(() {
      notesJson = null;
      when(() => prefs.getString(McpServersLocalDataSourceImpl.notesKey))
          .thenAnswer((_) => notesJson);
      when(() => prefs.setString(McpServersLocalDataSourceImpl.notesKey, any()))
          .thenAnswer((invocation) async {
            notesJson = invocation.positionalArguments[1] as String;
          });
    });

    test('nothing saved or broken JSON reads as no notes', () async {
      expect(await dataSource.readNotes(), isEmpty);
      notesJson = 'not json';
      expect(await dataSource.readNotes(), isEmpty);
    });

    test('reads back the notes it saved', () async {
      await dataSource.saveNotes({url: 'My username is octocat.'});
      expect(await dataSource.readNotes(), {url: 'My username is octocat.'});
    });
  });
}
