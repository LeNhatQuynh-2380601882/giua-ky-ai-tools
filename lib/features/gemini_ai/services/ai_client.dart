import '../models/ai_generation_config.dart';
import '../models/ai_message.dart';
import '../models/ai_response.dart';

/// Backend-agnostic interface for calling Generative AI models.
///
/// Both the current `google_cloud_ai_generativelanguage_v1beta` SDK client
/// and the future Firebase AI Logic (`firebase_ai`) client implement this
/// contract so data and presentation layers remain decoupled from any SDK.
abstract interface class AiClient {
  /// Human-readable backend identifier (for diagnostics/settings).
  String get providerName;

  /// Whether this backend supports incremental response streaming.
  bool get supportsStreaming;

  /// Sends [messages] and returns a single aggregated [AiResponse].
  Future<AiResponse> generateContent({
    required List<AiMessage> messages,
    AiGenerationConfig? config,
  });

  /// Streams partial/complete [AiResponse] chunks for [messages].
  Stream<AiResponse> streamContent({
    required List<AiMessage> messages,
    AiGenerationConfig? config,
  });

  /// Releases underlying HTTP or SDK resources.
  void dispose();
}
