import '../core/config/ai_config.dart';
import '../models/ai_generation_config.dart';
import '../models/ai_message.dart';
import '../models/ai_response.dart';
import 'ai_client.dart';
import 'google_ai_sdk_client.dart';

/// Feature-scoped Gemini service delegating execution to an [AiClient].
class GeminiFeatureService {
  GeminiFeatureService({AiClient? client})
    : _client = client ?? GoogleAiSdkClient(config: AiConfig.fromEnvironment());

  final AiClient _client;

  AiClient get client => _client;

  /// Single-prompt generation returning plain text.
  Future<String> generateContent(String prompt) async {
    final response = await sendConversation(
      messages: [AiMessage(role: AiRole.user, text: prompt)],
    );
    return response.text;
  }

  /// Sends a full conversation with optional generation settings.
  Future<AiResponse> sendConversation({
    required List<AiMessage> messages,
    AiGenerationConfig? config,
  }) {
    return _client.generateContent(messages: messages, config: config);
  }

  /// Streams responses when supported by the active [AiClient].
  Stream<AiResponse> streamConversation({
    required List<AiMessage> messages,
    AiGenerationConfig? config,
  }) {
    return _client.streamContent(messages: messages, config: config);
  }

  void dispose() {
    _client.dispose();
  }
}
