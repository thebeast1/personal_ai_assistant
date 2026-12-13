import 'package:flutter_edge_ai_agent/flutter_edge_ai_agent.dart';

/// JSON for a saved [McpServerConfig], without its auth header value: that
/// is a secret and is kept in secure storage, never in this JSON.
Map<String, dynamic> mcpServerToJson(McpServerConfig server) => {
  'url': server.url,
  'name': server.name,
  'version': server.version,
  if (server.headerName != null) 'headerName': server.headerName,
  'enabled': server.enabled,
  'tools': [for (final tool in server.tools) _toolToJson(tool)],
};

/// The reverse of [mcpServerToJson]. [headerValue] comes from secure storage.
McpServerConfig mcpServerFromJson(
  Map<String, dynamic> json, {
  String? headerValue,
}) => McpServerConfig(
  url: json['url'] as String,
  name: json['name'] as String? ?? '',
  version: json['version'] as String? ?? '',
  headerName: json['headerName'] as String?,
  headerValue: headerValue,
  enabled: json['enabled'] as bool? ?? true,
  tools: [
    for (final tool in json['tools'] as List? ?? const [])
      _toolFromJson(Map<String, dynamic>.from(tool as Map)),
  ],
);

Map<String, dynamic> _toolToJson(McpTool tool) => {
  'name': tool.name,
  'description': tool.description,
  'inputSchema': tool.inputSchema,
  'enabled': tool.enabled,
  'alwaysAllow': tool.alwaysAllow,
};

McpTool _toolFromJson(Map<String, dynamic> json) => McpTool(
  name: json['name'] as String,
  description: json['description'] as String? ?? '',
  inputSchema: Map<String, dynamic>.from(json['inputSchema'] as Map? ?? {}),
  enabled: json['enabled'] as bool? ?? true,
  alwaysAllow: json['alwaysAllow'] as bool? ?? false,
);
