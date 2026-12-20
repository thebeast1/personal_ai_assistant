import 'package:flutter_edge_ai_agent/flutter_edge_ai_agent.dart';

/// Every skill name made from an MCP server starts with this.
const mcpSkillPrefix = 'mcp-';

/// One skill per enabled MCP server that has at least one enabled tool.
///
/// The agent only shows the model skill names and descriptions, so an MCP
/// server's tools are unknown to it until they become a skill: loading the
/// skill gives the model each tool's name, description and arguments, and
/// tells it to call `run_mcp`.
///
/// [notes] are the user's notes for the assistant, by server URL; a server's
/// note goes into its skill. [onlyTools], also by URL, narrows a server's
/// skill to those tools (see [mcpServerSkill]).
List<Skill> mcpServerSkills(
  List<McpServerConfig> servers, {
  Map<String, String> notes = const {},
  Map<String, Set<String>> onlyTools = const {},
}) {
  final used = <String>{};
  return [
    for (final server in servers)
      if (server.enabled && server.tools.any((t) => t.enabled))
        mcpServerSkill(
          server,
          name: _unique(mcpSkillName(server), used),
          note: notes[server.url],
          onlyTools: onlyTools[server.url],
        ),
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

/// The skill for one [server], listing only its enabled tools. [note] is the
/// user's note for the assistant about this server, such as their username.
///
/// [onlyTools] narrows the instructions (what `loadSkill` returns) to those
/// tools, picked for the request by `McpToolSelector`; the others are named
/// in one line. The description keeps every tool: it is in the system
/// prompt, which is fixed for the whole session.
Skill mcpServerSkill(
  McpServerConfig server, {
  String? name,
  String? note,
  Set<String>? onlyTools,
}) {
  final tools = [
    for (final tool in server.tools)
      if (tool.enabled) tool,
  ];
  final shown = onlyTools == null
      ? tools
      : [
          for (final tool in tools)
            if (onlyTools.contains(tool.name)) tool,
        ];
  final others = [
    for (final tool in tools)
      if (!shown.contains(tool)) tool.name,
  ];
  final title = server.name.trim().isNotEmpty ? server.name.trim() : server.url;
  return Skill(
    name: name ?? mcpSkillName(server),
    description: _description(title, tools),
    instructions: _instructions(
      title,
      shown,
      note: note?.trim() ?? '',
      others: others,
    ),
    type: SkillType.mcp,
  );
}

/// Kept short: it is the only text of the skill in every system prompt.
String _description(String title, List<McpTool> tools) {
  final names = tools.map((t) => t.name).join(', ');
  final summary = 'Online tools from the $title MCP server: $names.';
  return summary.length <= 240 ? summary : '${summary.substring(0, 237)}...';
}

String _instructions(
  String title,
  List<McpTool> tools, {
  required String note,
  List<String> others = const [],
}) {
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
    ..writeln(
      '- If the tool takes `perPage` or a similar limit, ask for at most 5 '
      'results.',
    )
    ..writeln(
      '- Read each argument\'s allowed values: one tool often covers several '
      'cases, such as a `state` of open, closed or all.',
    )
    ..writeln(
      '- You only see the first results, so do not count them to answer '
      '"how many". Use a search tool that returns a total count if there is '
      'one; otherwise say you can only see some of them.',
    )
    ..writeln(
      note.isEmpty
          ? '- If a required argument is missing from the request (an owner '
                'or repository name, say), ask the user for it instead of '
                'guessing.'
          : '- If a required argument is missing from the request (an owner '
                'or repository name, say), take it from the notes from the '
                'user below. Only if they do not have it, ask the user.',
    );
  if (note.isNotEmpty) {
    buffer
      ..writeln()
      ..writeln('## Notes from the user')
      ..writeln()
      ..writeln(
        'When the user says "my" or "mine", they mean what these notes say.',
      )
      ..writeln()
      ..writeln(note);
  }
  buffer
    ..writeln()
    ..writeln('## Tools');
  for (final tool in tools) {
    buffer
      ..writeln()
      ..writeln('### ${tool.name}');
    final description = _shorten(tool.description, _maxToolDescription);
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
  if (others.isNotEmpty) {
    buffer
      ..writeln()
      ..writeln(
        'These are the tools that best fit the request. The server also has: '
        '${others.join(', ')}. If one of those fits better, call it with '
        'the arguments its name suggests.',
      );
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
  final description = _shorten(
    map['description'] as String? ?? '',
    _maxArgumentDescription,
  );
  if (description.isNotEmpty) {
    line.write(': $description');
  }
  final allowed = map['enum'];
  if (allowed is List && allowed.isNotEmpty) {
    line.write(' One of: ${allowed.map((v) => '`$v`').join(', ')}.');
  }
  return line.toString();
}

/// Servers like GitHub's write long tool descriptions; the whole skill must
/// fit in the on-device model's small context, so each one is cut down.
const _maxToolDescription = 200;
const _maxArgumentDescription = 100;

/// The first paragraph of [text], on one line, at most [max] characters.
String _shorten(String text, int max) {
  final paragraph = text.trim().split(RegExp(r'\n\s*\n')).first;
  final line = paragraph.replaceAll(RegExp(r'\s+'), ' ').trim();
  if (line.length <= max) return line;
  return '${line.substring(0, max - 3).trimRight()}...';
}
