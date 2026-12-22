import 'dart:convert';

import 'package:firebase_ai/firebase_ai.dart' as fb;
import 'package:flutter_edge_ai/engine.dart';

/// Between flutter_edge_ai's messages and tools and Gemini's.

/// [message] as Gemini parts. Empty text is left out.
List<fb.Part> toParts(Message message) {
  if (message.type == MessageType.toolResponse) {
    return [
      fb.FunctionResponse(
        message.toolName ?? '',
        _jsonObject(message.text),
        id: message.toolCallId,
      ),
    ];
  }
  final images = message.images.isNotEmpty
      ? message.images
      : [?message.imageBytes];
  return [
    for (final image in images)
      fb.InlineDataPart(detectImageMimeType(image), image),
    // The app only records WAV.
    if (message.audioBytes case final audio?)
      fb.InlineDataPart('audio/wav', audio),
    if (message.text.isNotEmpty) fb.TextPart(message.text),
  ];
}

Map<String, Object?> _jsonObject(String text) {
  try {
    final decoded = jsonDecode(text);
    if (decoded is Map<String, dynamic>) return decoded;
    return {'result': decoded};
  } on FormatException {
    return {'result': text};
  }
}

fb.FunctionDeclaration toDeclaration(Tool tool) {
  final properties = _properties(tool.parameters);
  return fb.FunctionDeclaration(
    tool.name,
    tool.description,
    parameters: properties,
    optionalParameters: _optional(tool.parameters, properties),
  );
}

Map<String, fb.Schema> _properties(Map<String, dynamic> schema) => {
  for (final MapEntry(:key, :value)
      in ((schema['properties'] as Map?) ?? const {}).entries)
    key as String: toSchema(Map<String, dynamic>.from(value as Map)),
};

/// JSON Schema lists what is required; Gemini's builder what is optional.
List<String> _optional(
  Map<String, dynamic> schema,
  Map<String, fb.Schema> properties,
) {
  final required = (schema['required'] as List?) ?? const [];
  return [
    for (final name in properties.keys)
      if (!required.contains(name)) name,
  ];
}

/// The parts of JSON Schema the app's tools use.
fb.Schema toSchema(Map<String, dynamic> schema) {
  final description = schema['description'] as String?;
  switch (schema['type']) {
    case 'object':
      final properties = _properties(schema);
      return fb.Schema.object(
        properties: properties,
        optionalProperties: _optional(schema, properties),
        description: description,
      );
    case 'array':
      return fb.Schema.array(
        items: toSchema(
          Map<String, dynamic>.from(
            (schema['items'] as Map?) ?? const {'type': 'string'},
          ),
        ),
        description: description,
      );
    case 'integer':
      return fb.Schema.integer(description: description);
    case 'number':
      return fb.Schema.number(description: description);
    case 'boolean':
      return fb.Schema.boolean(description: description);
    default:
      final values = schema['enum'] as List?;
      return values == null
          ? fb.Schema.string(description: description)
          : fb.Schema.enumString(
              enumValues: values.cast<String>(),
              description: description,
            );
  }
}

/// The turn as the OpenAI-style JSON flutter_edge_ai reads tool calls from.
String toRawResponse(String text, Iterable<fb.FunctionCall> calls) =>
    jsonEncode({
      'role': 'assistant',
      'content': [
        if (text.isNotEmpty) {'type': 'text', 'text': text},
      ],
      if (calls.isNotEmpty)
        'tool_calls': [
          for (final call in calls)
            {
              'type': 'function',
              'id': ?call.id,
              'function': {'name': call.name, 'arguments': call.args},
            },
        ],
    });
