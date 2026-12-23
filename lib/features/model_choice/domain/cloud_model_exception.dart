/// Why the cloud model couldn't answer, so the chat can say something useful.
enum CloudErrorKind { offline, limitReached, busy, notVerified, other }

class CloudModelException implements Exception {
  const CloudModelException(this.kind, this.message);

  final CloudErrorKind kind;

  /// For the console, not the user.
  final String message;

  @override
  String toString() => 'CloudModelException(${kind.name}): $message';
}
