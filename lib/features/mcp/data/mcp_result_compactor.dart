import 'dart:convert';

/// The longest text value kept whole in a compacted result. A pull request's
/// or an issue's body is cut to this, on one line.
const mcpMaxTextChars = 200;

/// Makes an MCP tool's JSON result small enough for the on-device model,
/// whose whole context is 4096 tokens. Text that is not JSON comes back as is.
///
/// It keeps what the model needs to answer and drops what it cannot use:
/// - API links (`url`, `*_url` other than `html_url`), `node_id` and `sha`
///   values, and empty values (null, "", [], {}).
/// - A user (`{login: ...}`) becomes its login, a branch (`{ref: ...}`) its
///   ref name and a label (`{name, color}`) its name.
/// - Text longer than [mcpMaxTextChars] is put on one line and cut.
///
/// The JSON is written back without spaces.
String compactMcpResult(String text) {
  final trimmed = text.trimLeft();
  if (!trimmed.startsWith('{') && !trimmed.startsWith('[')) return text;
  final Object? decoded;
  try {
    decoded = jsonDecode(trimmed);
  } on FormatException {
    return text;
  }
  return jsonEncode(_compact(decoded));
}

Object? _compact(Object? value) => switch (value) {
  final Map<String, dynamic> map => _compactMap(map),
  final List<dynamic> list => [
    for (final item in list)
      if (_compact(item) case final kept? when !_isEmpty(kept)) kept,
  ],
  final String text => _shorten(text),
  _ => value,
};

Object? _compactMap(Map<String, dynamic> map) {
  if (map['login'] case final String login) return login;
  if (map['ref'] case final String ref) return ref;
  if (map case {'name': final String name, 'color': String _}) return name;
  return {
    for (final MapEntry(:key, :value) in map.entries)
      if (!_dropKey(key))
        if (_compact(value) case final kept? when !_isEmpty(kept)) key: kept,
  };
}

bool _dropKey(String key) =>
    key == 'url' ||
    (key.endsWith('_url') && key != 'html_url') ||
    key == 'node_id' ||
    key == 'sha' ||
    key.endsWith('_sha');

bool _isEmpty(Object value) => switch (value) {
  final String text => text.isEmpty,
  final List<dynamic> list => list.isEmpty,
  final Map<dynamic, dynamic> map => map.isEmpty,
  _ => false,
};

String _shorten(String text) {
  if (text.length <= mcpMaxTextChars) return text;
  final oneLine = text.replaceAll(RegExp(r'\s+'), ' ').trim();
  if (oneLine.length <= mcpMaxTextChars) return oneLine;
  return '${oneLine.substring(0, mcpMaxTextChars)}…';
}
