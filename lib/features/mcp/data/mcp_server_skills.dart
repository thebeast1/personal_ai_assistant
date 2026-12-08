import 'package:flutter_edge_ai_agent/flutter_edge_ai_agent.dart';

/// Every skill name made from an MCP server starts with this.
const mcpSkillPrefix = 'mcp-';

/// One skill per enabled MCP server that has at least one enabled tool.
///
/// The agent only shows the model skill names and descriptions, so an MCP
/// server's tools are unknown to it until they become a skill: loading the
/// skill gives the model each tool's name, description and arguments, and
/// tells it to call `run_mcp`.
List<Skill> mcpServerSkills(List<McpServerConfig> servers) {
  final used = <String>{};
  return [
    for (final server in servers)
      if (server.enabled && server.tools.any((t) => t.enabled))
        mcpServerSkill(server, name: _unique(mcpSkillName(server), used)),
  ];
}

/// `mcp-` and the server's name (or host) in kebab case, e.g.
/// `mcp-home-assistant`.
String mcpSkillName(McpServerConfig server) {
  final source = server.name.trim().isNotEmpty
      ? server.name
      : Uri.tryParse(server.url)?.host ?? server.url;
  final slug = source
      .toLowerCase()
      .replaceAll(RegExp('[^a-z0-9]+'), '-')
      .replaceAll(RegExp('^-+|-+\$'), '');
  return '$mcpSkillPrefix${slug.isEmpty ? 'server' : slug}';
}

String _unique(String name, Set<String> used) {
  var candidate = name;
  for (var i = 2; !used.add(candidate); i++) {
    candidate = '$name-$i';
  }
  return candidate;
}

/// The skill for one [server], listing only its enabled tools.
Skill mcpServerSkill(McpServerConfig server, {String? name}) {
  final tools = [
    for (final tool in server.tools)
      if (tool.enabled) tool,
  ];
  final title = server.name.trim().isNotEmpty ? server.name.trim() : server.url;
  return Skill(
    name: name ?? mcpSkillName(server),
    description: _description(title, tools),
    instructions: _instructions(title, tools),
    type: SkillType.mcp,
  );
}

/// Kept short: it is the only text of the skill in every system prompt.
String _description(String title, List<McpTool> tools) {
  final names = tools.map((t) => t.name).join(', ');
  final summary = 'Online tools from the $title MCP server: $names.';
  return summary.length <= 240 ? summary : '${summary.substring(0, 237)}...';
}

String _instructions(String title, List<McpTool> tools) {
  final buffer = StringBuffer()
    ..writeln('# $title')
    ..writeln()
    ..writeln('## Instructions')
    ..writeln()
    ..writeln(
      'Pick the tool below that fits the request and call the `run_mcp` '
      'tool with:',
    )
    ..writeln('- **toolName**: the tool name exactly as written below.')
    ..writeln(
      '- **input**: a JSON string with its arguments, for example '
      '`{"name": "value"}`. Use `{}` when it takes none.',
    )
    ..writeln()
    ..writeln('## Tools');
  for (final tool in tools) {
    buffer
      ..writeln()
      ..writeln('### ${tool.name}');
    final description = tool.description.trim();
    if (description.isNotEmpty) buffer.writeln(description);
    final arguments = _arguments(tool.inputSchema);
    buffer.writeln();
    if (arguments.isEmpty) {
      buffer.writeln('Arguments: none.');
    } else {
      buffer.writeln('Arguments:');
      arguments.forEach(buffer.writeln);
    }
  }
  buffer
    ..writeln()
    ..writeln('## Answering')
    ..writeln()
    ..writeln('- Answer from the result, in the user\'s language.')
    ..writeln(
      '- If the result is an error, tell the user briefly what went wrong.',
    )
    ..writeln(
      '- If the user denied permission, say so and do not call the tool '
      'again.',
    );
  return buffer.toString();
}

/// One line per property of a JSON-schema object: name, type, whether it is
/// required, its description and its allowed values.
List<String> _arguments(Map<String, dynamic> schema) {
  final properties = schema['properties'];
  if (properties is! Map || properties.isEmpty) return const [];
  final required = {...?(schema['required'] as List?)?.cast<String>()};
  return [
    for (final MapEntry(:key, :value) in properties.entries)
      _argument(key as String, value, required: required.contains(key)),
  ];
}

String _argument(String name, Object? spec, {required bool required}) {
  final map = spec is Map ? spec : const {};
  final type = map['type'];
  final parts = [
    if (type is String) type else if (type is List) type.join(' or '),
    required ? 'required' : 'optional',
  ];
  final line = StringBuffer('- `$name` (${parts.join(', ')})');
  final description = (map['description'] as String?)?.trim();
  if (description != null && description.isNotEmpty) {
    line.write(': $description');
  }
  final allowed = map['enum'];
  if (allowed is List && allowed.isNotEmpty) {
    line.write(' One of: ${allowed.map((v) => '`$v`').join(', ')}.');
  }
  return line.toString();
}
