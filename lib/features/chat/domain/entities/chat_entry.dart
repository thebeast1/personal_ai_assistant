import 'package:flutter_edge_ai/flutter_edge_ai.dart';

/// One item in the chat list.
sealed class ChatEntry {
  const ChatEntry();
}

/// A user or assistant message. Wraps flutter_edge_ai's [Message] on purpose:
/// the bubbles already render its text, images and audio.
final class MessageEntry extends ChatEntry {
  const MessageEntry(this.message, {this.thinking, this.responseTime});

  final Message message;

  /// The reasoning that led to an assistant reply, when thinking mode was
  /// on. Null for user messages and for replies without reasoning.
  final String? thinking;

  /// How long the assistant took, from sending the user's message to the
  /// end of this reply (tool calls and thinking included). Null for user
  /// messages.
  final Duration? responseTime;
}

/// The card for a tool that succeeded, for example the weather card.
final class ToolResultEntry extends ChatEntry {
  const ToolResultEntry(this.toolName, this.data);

  final String toolName;
  final Map<String, dynamic> data;
}
