/// Supported AI backend implementations behind [AiClient].
enum AiBackendType {
  /// Direct Gemini API via `google_cloud_ai_generativelanguage_v1beta`.
  googleAiSdk,

  /// Planned Firebase AI Logic backend (`firebase_ai` + `firebase_app_check`).
  firebaseAiLogic,
}

/// Immutable configuration for AI model execution and fallback behavior.
class AiConfig {
  const AiConfig({
    required this.apiKey,
    this.backend = AiBackendType.googleAiSdk,
    this.fallbackModels = defaultFallbackModels,
  });

  /// Creates configuration reading `GEMINI_API_KEY` from `--dart-define`.
  factory AiConfig.fromEnvironment() {
    return const AiConfig(
      apiKey: String.fromEnvironment('GEMINI_API_KEY'),
    );
  }

  /// Verified model IDs preserved from the initial working implementation.
  static const List<String> defaultFallbackModels = [
    'models/gemini-3.8-flash',
    'models/gemini-3.5-flash-lite',
  ];

  final String apiKey;
  final AiBackendType backend;
  final List<String> fallbackModels;

  String get defaultModel => fallbackModels.first;
  bool get hasApiKey => apiKey.trim().isNotEmpty;
}
