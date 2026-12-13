import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_edge_ai_agent/flutter_edge_ai_agent.dart';
import 'package:injectable/injectable.dart';

import 'data_sources/mcp_servers_local_data_source.dart';
import 'mcp_result_compactor.dart';
import 'mcp_server_skills.dart';

/// Asks the user whether a model's MCP tool call may run. The chat screen
/// sets it (see [McpHub.permissionPrompt]) with [McpToolCallPermissionDialog].
typedef McpPermissionPrompt = Future<McpPermissionResult> Function(
  McpPermissionRequest request, {
  String? serverName,
});

/// The app's MCP servers: the saved list, a connected [McpClient] for each
/// enabled server, the skills that tell the model about their tools, and the
/// [executor] that runs the model's `run_mcp` calls.
///
/// A tool's switches (enabled, always allow) are read from [servers] at call
/// time, so flipping one takes effect on the next call. A client is only
/// rebuilt when its connection changes (URL, auth header, server on/off).
@lazySingleton
class McpHub extends ChangeNotifier {
  McpHub(
    this._local, {
    @ignoreParam McpClient Function(McpServerConfig config)? clientFactory,
  }) : _clientFactory =
           clientFactory ?? ((config) => McpClient(config: config));

  final McpServersLocalDataSource _local;
  final McpClient Function(McpServerConfig config) _clientFactory;

  /// How long a call waits for a server that is still connecting.
  static const connectTimeout = Duration(seconds: 15);

  List<McpServerConfig> _servers = const [];
  Map<String, String> _notes = const {};
  final Map<String, McpClient> _clients = {};
  final Map<String, String> _connectionKeys = {};
  final Set<Future<void>> _connecting = {};
  Future<void>? _loading;

  /// Set by the screen that can show a dialog; while it is null every call
  /// that is not "always allow" is denied.
  McpPermissionPrompt? permissionPrompt;

  /// Runs the model's `run_mcp` calls. Give it to the agent session.
  late final SkillExecutor executor = _McpHubExecutor(this);

  /// The saved servers, with their tools.
  List<McpServerConfig> get servers => List.unmodifiable(_servers);

  /// One skill per enabled server with enabled tools, for the agent's
  /// registry. Names start with [mcpSkillPrefix].
  List<Skill> get skills => mcpServerSkills(_servers, notes: _notes);

  /// The user's notes for the assistant, by server URL (e.g. "My GitHub
  /// username is octocat"). Each goes into its server's skill.
  Map<String, String> get notes => Map.unmodifiable(_notes);

  /// Saves the note for the server at [url]; an empty note removes it.
  Future<void> setNote(String url, String note) async {
    final trimmed = note.trim();
    _notes = {
      for (final MapEntry(:key, :value) in _notes.entries)
        if (key != url) key: value,
      if (trimmed.isNotEmpty) url: trimmed,
    };
    notifyListeners();
    await _local.saveNotes(_notes);
  }

  /// Reads the saved servers and starts connecting them. Safe to call more
  /// than once: later calls wait for the first.
  Future<void> load() => _loading ??= () async {
    _servers = await _local.read();
    _notes = await _local.readNotes();
    _syncClients();
    notifyListeners();
  }();

  /// Replaces the server list (from the MCP manager), saves it and
  /// reconnects the servers whose connection changed.
  Future<void> update(List<McpServerConfig> servers) async {
    _servers = List.of(servers);
    _syncClients();
    // A removed server's note goes with it.
    final urls = {for (final server in _servers) server.url};
    final notesBefore = _notes.length;
    _notes = {
      for (final MapEntry(:key, :value) in _notes.entries)
        if (urls.contains(key)) key: value,
    };
    notifyListeners();
    await _local.save(_servers);
    if (_notes.length != notesBefore) await _local.saveNotes(_notes);
  }

  /// Waits for servers still connecting, at most [connectTimeout].
  Future<void> settled() =>
      Future.wait(List.of(_connecting))
          .timeout(connectTimeout, onTimeout: () => const []);

  static String _connectionKey(McpServerConfig s) =>
      jsonEncode([s.url, s.headerName, s.headerValue, s.enabled]);

  void _syncClients() {
    final wanted = {
      for (final server in _servers)
        if (server.enabled) server.url: server,
    };
    for (final url in _clients.keys.toList()) {
      if (!wanted.containsKey(url)) _dropClient(url);
    }
    for (final MapEntry(key: url, value: server) in wanted.entries) {
      final key = _connectionKey(server);
      if (_clients.containsKey(url) && _connectionKeys[url] == key) continue;
      _dropClient(url);
      final client = _clientFactory(server);
      _clients[url] = client;
      _connectionKeys[url] = key;
      late final Future<void> connecting;
      connecting = _connect(client)
          .whenComplete(() => _connecting.remove(connecting));
      _connecting.add(connecting);
    }
  }

  void _dropClient(String url) {
    _connectionKeys.remove(url);
    _clients.remove(url)?.close();
  }

  Future<void> _connect(McpClient client) async {
    final url = client.config.url;
    try {
      final connected = await client.connect();
      final index = _servers.indexWhere((s) => s.url == url);
      // Replaced or removed while it connected: that newer state wins.
      if (index == -1 || !identical(_clients[url], client)) return;
      final current = _servers[index];
      _servers = [..._servers]
        ..[index] = current.copyWith(
          name: connected.name,
          version: connected.version,
          tools: _keepSwitches(connected.tools, current.tools),
        );
      notifyListeners();
      await _local.save(_servers);
    } catch (e) {
      debugPrint('MCP server $url did not connect: $e');
    }
  }

  /// The server's fresh tool list, with the user's current switches.
  static List<McpTool> _keepSwitches(
    List<McpTool> fresh,
    List<McpTool> current,
  ) {
    final byName = {for (final tool in current) tool.name: tool};
    return [
      for (final tool in fresh)
        if (byName[tool.name] case final saved?)
          tool.copyWith(enabled: saved.enabled, alwaysAllow: saved.alwaysAllow)
        else
          tool,
    ];
  }

  /// The enabled server and tool named [toolName], with its connected client.
  (McpServerConfig, McpTool, McpClient)? _find(String toolName) {
    for (final server in _servers) {
      if (!server.enabled) continue;
      final tool = server.findEnabledTool(toolName);
      final client = _clients[server.url];
      if (tool != null && client != null) return (server, tool, client);
    }
    return null;
  }

  Future<bool> _askPermission(
    McpServerConfig server,
    McpPermissionRequest request,
  ) async {
    final prompt = permissionPrompt;
    if (prompt == null) return false;
    final McpPermissionResult result;
    try {
      result = await prompt(
        request,
        serverName: server.name.isNotEmpty ? server.name : server.url,
      );
    } catch (e) {
      debugPrint('MCP permission prompt failed: $e');
      return false;
    }
    if (result == McpPermissionResult.alwaysAllow) {
      await _setAlwaysAllow(server.url, request.toolName);
    }
    return result != McpPermissionResult.deny;
  }

  Future<void> _setAlwaysAllow(String url, String toolName) => update([
    for (final server in _servers)
      if (server.url != url)
        server
      else
        server.copyWith(
          tools: [
            for (final tool in server.tools)
              tool.name == toolName ? tool.copyWith(alwaysAllow: true) : tool,
          ],
        ),
  ]);

  @override
  void dispose() {
    for (final url in _clients.keys.toList()) {
      _dropClient(url);
    }
    super.dispose();
  }
}

/// The agent's executor for `run_mcp` calls. Like the package's
/// [McpSkillExecutor], but it reads the tool switches from the hub's current
/// server list rather than from the client, so a switch the user flips takes
/// effect without reconnecting.
class _McpHubExecutor extends SkillExecutor {
  _McpHubExecutor(this._hub);

  final McpHub _hub;

  @override
  String get name => 'McpHubExecutor';

  @override
  bool canExecuteSkill(Skill skill) => skill.type == SkillType.mcp;

  /// The agent passes the MCP tool name as [skill]'s name and the model's
  /// `input` JSON as [dataJson].
  @override
  Future<SkillResult> execute(
    Skill skill,
    String dataJson, {
    String? secret,
  }) async {
    final toolName = skill.name;
    await _hub.settled();
    final match = _hub._find(toolName);
    if (match == null) {
      return ErrorResult(
        'MCP tool "$toolName" is not on any connected server. Use a tool name '
        'from the skill exactly as written.',
      );
    }
    final (server, tool, client) = match;

    final Map<String, dynamic> arguments;
    try {
      arguments = _parseArguments(dataJson);
    } on FormatException {
      return ErrorResult(
        'Invalid input for MCP tool "$toolName": expected a JSON object.',
      );
    }

    if (!tool.alwaysAllow) {
      final allowed = await _hub._askPermission(
        server,
        McpPermissionRequest(toolName: toolName, input: dataJson),
      );
      if (!allowed) return const ErrorResult('Permission denied by user');
    }

    try {
      final result = await client.callTool(toolName, arguments);
      if (result.isError) {
        debugPrint('MCP $toolName failed: ${result.text.length} chars');
        return ErrorResult(
          result.text.isEmpty
              ? 'MCP tool "$toolName" failed.'
              : _cap(result.text, maxResultChars),
        );
      }
      final compact = compactMcpResult(result.text);
      debugPrint(
        'MCP $toolName returned ${result.text.length} chars, '
        '${compact.length} after compacting',
      );
      return TextResult(_cap(compact, maxResultChars));
    } on McpException catch (e) {
      debugPrint('MCP $toolName failed: ${e.message}');
      return ErrorResult(_cap(e.message, maxResultChars));
    }
  }

  /// The most of a result the model is given. The on-device model's whole
  /// context is 4096 tokens, and a server can return far more than that
  /// (GitHub lists 30 pull requests by default).
  static const maxResultChars = 3000;

  static String _cap(String text, int max) {
    if (text.length <= max) return text;
    return '${text.substring(0, max)}\n[Cut: ${text.length - max} more '
        'characters not shown. If the tool takes perPage or a limit, call it '
        'again asking for fewer results.]';
  }

  static Map<String, dynamic> _parseArguments(String dataJson) {
    final trimmed = dataJson.trim();
    if (trimmed.isEmpty) return const {};
    final decoded = jsonDecode(trimmed);
    if (decoded is! Map) throw const FormatException('not a JSON object');
    return Map<String, dynamic>.from(decoded);
  }
}
