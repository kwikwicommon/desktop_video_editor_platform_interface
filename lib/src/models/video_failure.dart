enum AppFailureCode {
  cancelled,
  invalidInput,
  notFound,
  permissionDenied,
  requiresRestart,
  unsupportedPlatform,
  unsupported,
  notConfigured,
  unavailable,
  fileSystem,
  ioFailure,
  platform,
  nativeFailure,
  serialization,
  unknown,
}

class AppFailure {
  final AppFailureCode code;
  final String message;
  final String recoverySuggestion;
  final String nativeCode;
  final String domain;
  final Object? cause;
  final StackTrace? stackTrace;

  const AppFailure({
    required this.code,
    required this.message,
    this.recoverySuggestion = '',
    this.nativeCode = '',
    this.domain = '',
    this.cause,
    this.stackTrace,
  });

  @override
  String toString() {
    return recoverySuggestion.isEmpty
        ? message
        : '$message $recoverySuggestion';
  }
}
