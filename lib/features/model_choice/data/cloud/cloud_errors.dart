import 'dart:async';
import 'dart:io';

import 'package:firebase_ai/firebase_ai.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:http/http.dart' show ClientException;

import '../../domain/cloud_model_exception.dart';

/// Sorts any error from Firebase AI into a [CloudErrorKind].
CloudModelException toCloudException(Object error) {
  if (error is CloudModelException) return error;
  final message = error.toString();
  final text = message.toLowerCase();
  final kind = switch (error) {
    SocketException() || ClientException() => CloudErrorKind.offline,
    // Google reports this as a quota error too, but waiting is all it needs.
    TimeoutException() => CloudErrorKind.busy,
    _ when text.contains('overloaded') => CloudErrorKind.busy,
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
