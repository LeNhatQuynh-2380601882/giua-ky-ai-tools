import '../../models/ai_generation_config.dart';
import '../../models/ai_message.dart';
import '../../models/ai_response.dart';
import '../../services/ai_client.dart';

/// Data-layer repository coordinating conversation state and [AiClient] calls.
class AiChatRepository {
  AiChatRepository({required this._client});

  final AiClient _client;
  final List<AiMessage> _messages = [];

  List<AiMessage> get messages => List.unmodifiable(_messages);
  String get providerName => _client.providerName;

  /// Appends [prompt] as a user turn, calls [_client], and records the reply.
  Future<AiResponse> sendMessage(
    String prompt, {
    AiGenerationConfig? config,
  }) async {
    final userMessage = AiMessage(
      role: AiRole.user,
      text: prompt,
      createdAt: DateTime.now(),
    );
    _messages.add(userMessage);

    final response = await _client.generateContent(
      messages: [userMessage],
      config: config,
    );
    _messages.add(
      AiMessage(
        role: AiRole.model,
        text: response.text,
        createdAt: DateTime.now(),
      ),
    );
    return response;
  }

  void clear() {
    _messages.clear();
  }

  void dispose() {
    _client.dispose();
  }
}
