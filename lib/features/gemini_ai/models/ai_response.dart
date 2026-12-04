/// Token consumption metadata reported by the model API when available.
class AiTokenUsage {
  const AiTokenUsage({
    this.promptTokens = 0,
    this.responseTokens = 0,
    this.totalTokens = 0,
  });

  final int promptTokens;
  final int responseTokens;
  final int totalTokens;
}

/// Unified response returned by [AiClient].
class AiResponse {
  const AiResponse({
    required this.text,
    required this.modelUsed,
    required this.latency,
    this.tokenUsage,
  });

  final String text;
  final String modelUsed;
  final Duration latency;
  final AiTokenUsage? tokenUsage;
}
