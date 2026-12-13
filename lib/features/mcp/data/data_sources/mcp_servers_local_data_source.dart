import 'dart:convert';

import 'package:flutter_edge_ai_agent/flutter_edge_ai_agent.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:injectable/injectable.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/mcp_server_json.dart';

/// Saves the MCP servers the user added. Their URLs, tools and switches go in
/// shared preferences; each server's auth header value (a token) goes in
/// secure storage.
abstract class McpServersLocalDataSource {
  Future<List<McpServerConfig>> read();

  Future<void> save(List<McpServerConfig> servers);

  /// The user's notes for the assistant, by server URL.
  Future<Map<String, String>> readNotes();

  Future<void> saveNotes(Map<String, String> notes);
}

@LazySingleton(as: McpServersLocalDataSource)
class McpServersLocalDataSourceImpl implements McpServersLocalDataSource {
  McpServersLocalDataSourceImpl(this._prefs, this._secure);

  static const serversKey = 'mcp_servers';

  /// The user's notes for the assistant, a JSON object by server URL.
  static const notesKey = 'mcp_server_notes';

  /// Secure-storage key of a server's header value.
  static String headerValueKey(String url) => 'mcp_header_value:$url';

  final SharedPreferencesWithCache _prefs;
  final FlutterSecureStorage _secure;

  @override
  Future<List<McpServerConfig>> read() async {
    final raw = _prefs.getString(serversKey);
    if (raw == null || raw.isEmpty) return [];
    final List<dynamic> list;
    try {
      list = jsonDecode(raw) as List<dynamic>;
    } on FormatException {
      return [];
    }
    return [
      for (final item in list)
        await _withSecret(Map<String, dynamic>.from(item as Map)),
    ];
  }

  Future<McpServerConfig> _withSecret(Map<String, dynamic> json) async {
    final headerValue = json['headerName'] == null
        ? null
        : await _secure.read(key: headerValueKey(json['url'] as String));
    return mcpServerFromJson(json, headerValue: headerValue);
  }

  @override
  Future<void> save(List<McpServerConfig> servers) async {
    final before = await _savedUrls();
    for (final server in servers) {
      final value = server.headerValue;
      if (value != null && value.isNotEmpty) {
        await _secure.write(key: headerValueKey(server.url), value: value);
      } else {
        await _secure.delete(key: headerValueKey(server.url));
      }
    }
    // A removed server's token goes with it.
    final now = {for (final server in servers) server.url};
    for (final url in before.difference(now)) {
      await _secure.delete(key: headerValueKey(url));
    }
    await _prefs.setString(
      serversKey,
      jsonEncode([for (final server in servers) mcpServerToJson(server)]),
    );
  }

  @override
  Future<Map<String, String>> readNotes() async {
    final raw = _prefs.getString(notesKey);
    if (raw == null || raw.isEmpty) return {};
    try {
      final map = jsonDecode(raw) as Map<String, dynamic>;
      return {
        for (final MapEntry(:key, :value) in map.entries)
          if (value is String) key: value,
      };
    } on Object {
      return {};
    }
  }

  @override
  Future<void> saveNotes(Map<String, String> notes) =>
      _prefs.setString(notesKey, jsonEncode(notes));

  Future<Set<String>> _savedUrls() async {
    final raw = _prefs.getString(serversKey);
    if (raw == null || raw.isEmpty) return {};
    try {
      return {
        for (final item in jsonDecode(raw) as List<dynamic>)
          (item as Map)['url'] as String,
      };
    } on FormatException {
      return {};
    }
  }
}
