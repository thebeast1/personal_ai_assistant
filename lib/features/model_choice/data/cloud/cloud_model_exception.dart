import 'dart:async';
import 'dart:io';

import 'package:firebase_ai/firebase_ai.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:http/http.dart' show ClientException;

/// Why the cloud model couldn't answer, so the chat can say something useful.
enum CloudErrorKind { offline, limitReached, notVerified, other }

class CloudModelException implements Exception {
  const CloudModelException(this.kind, this.message);

  /// Sorts any error from Firebase AI into a [CloudErrorKind].
  factory CloudModelException.from(Object error) {
    if (error is CloudModelException) return error;
    final message = error.toString();
    final text = message.toLowerCase();
    final kind = switch (error) {
      SocketException() ||
      TimeoutException() ||
      ClientException() => CloudErrorKind.offline,
      QuotaExceeded() => CloudErrorKind.limitReached,
      FirebaseException(plugin: 'firebase_app_check') =>
        CloudErrorKind.notVerified,
      _ when text.contains('resource_exhausted') || text.contains('quota') =>
        CloudErrorKind.limitReached,
      _ when text.contains('app check') || text.contains('app attestation') =>
        CloudErrorKind.notVerified,
      _ => CloudErrorKind.other,
    };
    return CloudModelException(kind, message);
  }

  final CloudErrorKind kind;

  /// For the console, not the user.
  final String message;

  @override
  String toString() => 'CloudModelException(${kind.name}): $message';
}
