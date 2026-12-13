import 'package:flutter_edge_ai_agent/flutter_edge_ai_agent.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:personal_ai_assistant/features/mcp/data/data_sources/mcp_servers_local_data_source.dart';
import 'package:personal_ai_assistant/features/mcp/data/mcp_hub.dart';

class _MemoryServers implements McpServersLocalDataSource {
  _MemoryServers(this.saved);

  List<McpServerConfig> saved;

  @override
  Future<List<McpServerConfig>> read() async => saved;

  @override
  Future<void> save(List<McpServerConfig> servers) async => saved = servers;

  Map<String, String> notes = {};

  @override
  Future<Map<String, String>> readNotes() async => notes;

  @override
  Future<void> saveNotes(Map<String, String> notes) async => this.notes = notes;
}

/// An MCP client that needs no server: connect() reports [serverTools] and
/// callTool() records the call and answers [reply].
class _FakeClient extends McpClient {
  _FakeClient(McpServerConfig config, {this.serverTools = const []})
    : super(config: config);

  final List<McpTool> serverTools;
  final calls = <(String, Map<String, dynamic>)>[];
  McpToolResult reply = const McpToolResult(text: 'ok', isError: false);
  bool closed = false;

  @override
  Future<McpServerConfig> connect() async =>
      config.copyWith(name: 'Fake server', tools: serverTools);

  @override
  Future<McpToolResult> callTool(
    String toolName,
    Map<String, dynamic> arguments,
  ) async {
    calls.add((toolName, arguments));
    return reply;
  }

  @override
  void close() => closed = true;
}

Skill _call(String toolName) => Skill(
  name: toolName,
  description: '',
  instructions: '',
  type: SkillType.mcp,
);

void main() {
  const url = 'https://home.example/mcp';
  const lightTool = McpTool(name: 'turn_on_light');
  const server = McpServerConfig(url: url, name: 'Home', tools: [lightTool]);

  late _MemoryServers storage;
  late List<_FakeClient> clients;
  late McpHub hub;
  late List<McpPermissionRequest> asked;

  McpHub makeHub({List<McpTool> serverTools = const [lightTool]}) => McpHub(
    storage,
    clientFactory: (config) {
      final client = _FakeClient(config, serverTools: serverTools);
      clients.add(client);
      return client;
    },
  );

  void answerPermission(McpPermissionResult result) {
    hub.permissionPrompt = (request, {serverName}) async {
      asked.add(request);
      return result;
    };
  }

  setUp(() async {
    storage = _MemoryServers([server]);
    clients = [];
    asked = [];
    hub = makeHub();
    await hub.load();
    await hub.settled();
  });

  test('connects each enabled saved server and makes it a skill', () {
    expect(clients, hasLength(1));
    expect(hub.servers.single.name, 'Fake server');
    expect(hub.skills.single.name, 'mcp-fake-server');
  });

  group('notes', () {
    test('a note is saved and goes into its server\'s skill', () async {
      await hub.setNote(url, '  My GitHub username is octocat.  ');

      expect(hub.notes, {url: 'My GitHub username is octocat.'});
      expect(storage.notes, {url: 'My GitHub username is octocat.'});
      expect(
        hub.skills.single.instructions,
        contains('My GitHub username is octocat.'),
      );
    });

    test('saved notes are read on load', () async {
      storage.notes = {url: 'Saved note'};
      final fresh = makeHub();
      await fresh.load();

      expect(fresh.notes, {url: 'Saved note'});
      expect(fresh.skills.single.instructions, contains('Saved note'));
    });

    test('an empty note removes it', () async {
      await hub.setNote(url, 'Something');
      await hub.setNote(url, '   ');

      expect(hub.notes, isEmpty);
      expect(storage.notes, isEmpty);
    });

    test('removing a server removes its note', () async {
      await hub.setNote(url, 'Something');
      await hub.update([]);

      expect(hub.notes, isEmpty);
      expect(storage.notes, isEmpty);
    });
  });

  test(
    'keeps the user\'s tool switches when the server lists its tools',
    () async {
      storage = _MemoryServers([
        server.copyWith(
          tools: [lightTool.copyWith(enabled: false, alwaysAllow: true)],
        ),
      ]);
      hub = makeHub(
        serverTools: const [
          lightTool,
          McpTool(name: 'new_tool'),
        ],
      );
      await hub.load();
      await hub.settled();

      final tools = hub.servers.single.tools;
      expect(tools.map((t) => (t.name, t.enabled, t.alwaysAllow)), [
        ('turn_on_light', false, true),
        ('new_tool', true, false),
      ]);
      expect(storage.saved.single.tools, hasLength(2));
    },
  );

  group('executor', () {
    test('denies a call when no screen can ask the user', () async {
      final result = await hub.executor.execute(_call('turn_on_light'), '{}');

      expect(result, isA<ErrorResult>());
      expect(clients.single.calls, isEmpty);
    });

    test('runs the call once the user allows it', () async {
      answerPermission(McpPermissionResult.allowOnce);

      final result = await hub.executor.execute(
        _call('turn_on_light'),
        '{"room": "kitchen"}',
      );

      expect((result as TextResult).text, 'ok');
      expect(asked.single.toolName, 'turn_on_light');
      final (name, arguments) = clients.single.calls.single;
      expect(name, 'turn_on_light');
      expect(arguments, {'room': 'kitchen'});
      // Allow once does not stick.
      expect(hub.servers.single.tools.single.alwaysAllow, isFalse);
    });

    test('does not run the call when the user denies it', () async {
      answerPermission(McpPermissionResult.deny);

      final result = await hub.executor.execute(_call('turn_on_light'), '{}');

      expect(result, isA<ErrorResult>());
      expect(clients.single.calls, isEmpty);
    });

    test('always allow is saved and skips the question next time', () async {
      answerPermission(McpPermissionResult.alwaysAllow);

      await hub.executor.execute(_call('turn_on_light'), '{}');
      await hub.executor.execute(_call('turn_on_light'), '{}');

      expect(asked, hasLength(1));
      expect(clients.single.calls, hasLength(2));
      expect(storage.saved.single.tools.single.alwaysAllow, isTrue);
      // A switch is not a new connection.
      expect(clients, hasLength(1));
    });

    test('a tool the user turned off is not found', () async {
      answerPermission(McpPermissionResult.allowOnce);
      await hub.update([
        hub.servers.single.copyWith(
          tools: [lightTool.copyWith(enabled: false)],
        ),
      ]);

      final result = await hub.executor.execute(_call('turn_on_light'), '{}');

      expect(result, isA<ErrorResult>());
      expect(asked, isEmpty);
    });

    test('input that is not a JSON object is an error', () async {
      answerPermission(McpPermissionResult.allowOnce);

      final result = await hub.executor.execute(
        _call('turn_on_light'),
        '[1, 2]',
      );

      expect(result, isA<ErrorResult>());
      expect(asked, isEmpty);
    });

    test('a long result is cut to fit the model', () async {
      answerPermission(McpPermissionResult.allowOnce);
      clients.single.reply = McpToolResult(text: 'x' * 10000, isError: false);

      final result = await hub.executor.execute(_call('turn_on_light'), '{}');

      final text = (result as TextResult).text;
      expect(text, startsWith('x' * 3000));
      expect(text, isNot(contains('x' * 3001)));
      expect(text, contains('7000 more characters'));
      expect(text, contains('perPage'));
    });

    test('a JSON result is compacted before the model sees it', () async {
      answerPermission(McpPermissionResult.allowOnce);
      clients.single.reply = const McpToolResult(
        text:
            '[{"number": 1, "title": "Fix", "node_id": "PR_x", '
            '"user": {"login": "octocat", "id": 9}}]',
        isError: false,
      );

      final result = await hub.executor.execute(_call('turn_on_light'), '{}');

      expect(
        (result as TextResult).text,
        '[{"number":1,"title":"Fix","user":"octocat"}]',
      );
    });

    test('a tool error from the server comes back as an error', () async {
      answerPermission(McpPermissionResult.allowOnce);
      clients.single.reply = const McpToolResult(
        text: 'light offline',
        isError: true,
      );

      final result = await hub.executor.execute(_call('turn_on_light'), '{}');

      expect((result as ErrorResult).message, 'light offline');
    });
  });

  group('update', () {
    test('reconnects a server whose token changed', () async {
      await hub.update([hub.servers.single.copyWith(headerValue: 'Bearer x')]);

      expect(clients, hasLength(2));
      expect(clients.first.closed, isTrue);
    });

    test('closes the client of a removed or disabled server', () async {
      await hub.update([hub.servers.single.copyWith(enabled: false)]);

      expect(clients.single.closed, isTrue);
      expect(hub.skills, isEmpty);
    });
  });
}
