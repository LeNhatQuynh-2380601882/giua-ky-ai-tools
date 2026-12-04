/// Categorized error types produced by the AI service layer.
enum AiErrorType {
  missingConfiguration,
  network,
  serviceUnavailable,
  emptyResponse,
  cancelled,
  unknown,
}

/// Domain exception decoupling presentation from specific AI SDK exceptions.
class AiException implements Exception {
  const AiException({
    required this.type,
    required this.message,
    this.cause,
  });

  final AiErrorType type;
  final String message;
  final Object? cause;

  @override
  String toString() => message;
}
