import 'package:google_cloud_ai_generativelanguage_v1beta/generativelanguage.dart';

import '../core/config/ai_config.dart';
import '../core/errors/ai_exception.dart';
import '../models/ai_generation_config.dart';
import '../models/ai_message.dart';
import '../models/ai_response.dart';
import 'ai_client.dart';

typedef GenerativeServiceFactory = GenerativeService Function(String apiKey);

/// [AiClient] implementation backed by `google_cloud_ai_generativelanguage_v1beta`.
class GoogleAiSdkClient implements AiClient {
  GoogleAiSdkClient({
    required this._config,
    GenerativeServiceFactory? serviceFactory,
  }) : _serviceFactory = serviceFactory ?? GenerativeService.fromApiKey;

  final AiConfig _config;
  final GenerativeServiceFactory _serviceFactory;

  @override
  String get providerName => 'Google Generative Language SDK (v1beta)';

  @override
  bool get supportsStreaming => true;

  @override
  Future<AiResponse> generateContent({
    required List<AiMessage> messages,
    AiGenerationConfig? config,
  }) async {
    _ensureConfigured();
    final service = _serviceFactory(_config.apiKey.trim());
    final stopwatch = Stopwatch()..start();

    try {
      final models = _resolveModelOrder(config?.model);
      GenerateContentResponse? response;
      String? modelUsed;
      Object? lastError;

      for (final modelName in models) {
        try {
          response = await service.generateContent(
            _buildRequest(
              modelName: modelName,
              messages: messages,
              config: config,
            ),
          );
          modelUsed = modelName;
          lastError = null;
          break;
        } catch (error) {
          lastError = error;
          if (!_isTemporaryOverload(error)) {
            throw _mapException(error);
          }
        }
      }

      if (response == null || modelUsed == null) {
        throw AiException(
          type: AiErrorType.serviceUnavailable,
          message: 'Tất cả model dự phòng đều đang quá tải tạm thời.',
          cause: lastError,
        );
      }

      stopwatch.stop();
      final text = _extractText(response);
      return AiResponse(
        text: text,
        modelUsed: modelUsed,
        latency: stopwatch.elapsed,
        tokenUsage: _mapUsage(response.usageMetadata),
      );
    } finally {
      service.close();
    }
  }

  @override
  Stream<AiResponse> streamContent({
    required List<AiMessage> messages,
    AiGenerationConfig? config,
  }) async* {
    _ensureConfigured();
    final service = _serviceFactory(_config.apiKey.trim());
    final stopwatch = Stopwatch()..start();
    final buffer = StringBuffer();

    try {
      final modelName = _resolveModelOrder(config?.model).first;
      final stream = service.streamGenerateContent(
        _buildRequest(
          modelName: modelName,
          messages: messages,
          config: config,
        ),
      );

      await for (final chunk in stream) {
        final piece = _extractOptionalText(chunk);
        if (piece.isNotEmpty) {
          buffer.write(piece);
        }
        if (buffer.isEmpty) continue;
        yield AiResponse(
          text: buffer.toString(),
          modelUsed: modelName,
          latency: stopwatch.elapsed,
          tokenUsage: _mapUsage(chunk.usageMetadata),
        );
      }

      if (buffer.isEmpty) {
        throw const AiException(
          type: AiErrorType.emptyResponse,
          message: 'Gemini không trả về nội dung văn bản.',
        );
      }
    } catch (error) {
      if (error is AiException) rethrow;
      throw _mapException(error);
    } finally {
      stopwatch.stop();
      service.close();
    }
  }

  @override
  void dispose() {
    // Each call closes its own GenerativeService instance in finally.
  }

  void _ensureConfigured() {
    if (!_config.hasApiKey) {
      throw const AiException(
        type: AiErrorType.missingConfiguration,
        message:
            'Chưa cấu hình GEMINI_API_KEY. Hãy chạy ứng dụng với '
            '--dart-define=GEMINI_API_KEY=API_KEY_CUA_BAN.',
      );
    }
  }

  List<String> _resolveModelOrder(String? requestedModel) {
    if (requestedModel == null || requestedModel.trim().isEmpty) {
      return _config.fallbackModels;
    }
    return [
      requestedModel.trim(),
      ..._config.fallbackModels.where((m) => m != requestedModel.trim()),
    ];
  }

  GenerateContentRequest _buildRequest({
    required String modelName,
    required List<AiMessage> messages,
    AiGenerationConfig? config,
  }) {
    final instruction = config?.systemInstruction?.trim();
    final hasGenerationConfig =
        config?.temperature != null || config?.maxOutputTokens != null;

    return GenerateContentRequest(
      model: modelName,
      systemInstruction: instruction != null && instruction.isNotEmpty
          ? Content(role: 'user', parts: [Part(text: instruction)])
          : null,
      contents: [
        for (final message in messages)
          Content(
            role: message.isUser ? 'user' : 'model',
            parts: [
              if (message.text.isNotEmpty) Part(text: message.text),
              for (final attachment in message.attachments)
                Part(
                  inlineData: Blob(
                    mimeType: attachment.mimeType,
                    data: attachment.bytes,
                  ),
                ),
            ],
          ),
      ],
      generationConfig: hasGenerationConfig
          ? GenerationConfig(
              temperature: config?.temperature,
              maxOutputTokens: config?.maxOutputTokens,
            )
          : null,
    );
  }

  bool _isTemporaryOverload(Object error) {
    final message = error.toString().toLowerCase();
    return message.contains('serviceunavailable') ||
        message.contains('high demand') ||
        message.contains('503') ||
        message.contains('unavailable');
  }

  String _extractText(GenerateContentResponse response) {
    final candidates = response.candidates;
    if (candidates.isEmpty) {
      throw const AiException(
        type: AiErrorType.emptyResponse,
        message: 'Gemini không trả về câu trả lời. Hãy thử viết lại prompt.',
      );
    }

    final text = _extractOptionalText(response);
    if (text.isEmpty) {
      throw const AiException(
        type: AiErrorType.emptyResponse,
        message: 'Gemini không trả về nội dung văn bản.',
      );
    }
    return text;
  }

  String _extractOptionalText(GenerateContentResponse response) {
    if (response.candidates.isEmpty) return '';
    final parts = response.candidates.first.content?.parts ?? const <Part>[];
    return parts
        .map((part) => part.text)
        .whereType<String>()
        .where((part) => part.isNotEmpty)
        .join('\n');
  }

  AiTokenUsage? _mapUsage(GenerateContentResponse_UsageMetadata? metadata) {
    if (metadata == null) return null;
    return AiTokenUsage(
      promptTokens: metadata.promptTokenCount,
      responseTokens: metadata.candidatesTokenCount,
      totalTokens: metadata.totalTokenCount,
    );
  }

  AiException _mapException(Object error) {
    if (error is AiException) return error;
    final raw = error
        .toString()
        .replaceFirst('Exception: ', '')
        .replaceFirst('Bad state: ', '');
    if (raw.contains('SocketException') || raw.contains('ClientException')) {
      return AiException(
        type: AiErrorType.network,
        message:
            'Không thể kết nối đến Gemini. Hãy kiểm tra mạng rồi thử lại.',
        cause: error,
      );
    }
    return AiException(
      type: AiErrorType.unknown,
      message: raw,
      cause: error,
    );
  }
}
