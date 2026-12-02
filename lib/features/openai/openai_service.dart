import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:dart_openai/dart_openai.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

/// Immutable configuration used to connect to OpenAI or an OpenAI-compatible API.
class OpenAiConfig {
  const OpenAiConfig({
    this.apiKey = '',
    this.baseUrl = defaultBaseUrl,
    this.organization = '',
  });

  static const String defaultBaseUrl = 'https://api.openai.com';

  final String apiKey;
  final String baseUrl;
  final String organization;

  bool get hasApiKey => apiKey.trim().isNotEmpty;

  String get normalizedBaseUrl {
    var url = baseUrl.trim();
    if (url.isEmpty) {
      return defaultBaseUrl;
    }
    while (url.endsWith('/')) {
      url = url.substring(0, url.length - 1);
    }
    // BaseApiUrlBuilder in dart_openai appends '/v1' automatically.
    if (url.endsWith('/v1')) {
      url = url.substring(0, url.length - 3);
    }
    return url.isEmpty ? defaultBaseUrl : url;
  }

  OpenAiConfig copyWith({
    String? apiKey,
    String? baseUrl,
    String? organization,
  }) {
    return OpenAiConfig(
      apiKey: apiKey ?? this.apiKey,
      baseUrl: baseUrl ?? this.baseUrl,
      organization: organization ?? this.organization,
    );
  }
}

/// Roles supported in the OpenAI chat UI.
enum OpenAiChatRole {
  user,
  assistant,
}

/// A single chat message shown in the conversation list.
class OpenAiChatMessage {
  const OpenAiChatMessage({
    required this.id,
    required this.role,
    required this.content,
    required this.createdAt,
    this.isStreaming = false,
    this.isError = false,
  });

  final String id;
  final OpenAiChatRole role;
  final String content;
  final DateTime createdAt;
  final bool isStreaming;
  final bool isError;

  OpenAiChatMessage copyWith({
    String? content,
    bool? isStreaming,
    bool? isError,
  }) {
    return OpenAiChatMessage(
      id: id,
      role: role,
      content: content ?? this.content,
      createdAt: createdAt,
      isStreaming: isStreaming ?? this.isStreaming,
      isError: isError ?? this.isError,
    );
  }
}

/// Result returned from OpenAI image generation.
class OpenAiImageResult {
  const OpenAiImageResult({
    required this.prompt,
    this.url,
    this.bytes,
    this.revisedPrompt,
  });

  final String prompt;
  final String? url;
  final Uint8List? bytes;
  final String? revisedPrompt;

  bool get hasImage => (url != null && url!.isNotEmpty) || bytes != null;
}

/// Domain exception with a user-friendly Vietnamese message.
class OpenAiServiceException implements Exception {
  const OpenAiServiceException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Service wrapper around `dart_openai` for chat, image generation, and models.
class OpenAiService {
  OpenAiService({
    OpenAIClient Function(OpenAiConfig config)? clientBuilder,
  }) : _clientBuilder = clientBuilder ?? _defaultClientBuilder;

  final OpenAIClient Function(OpenAiConfig config) _clientBuilder;

  static const List<String> defaultChatModels = [
    'gpt-4o-mini',
    'gpt-4o',
    'gpt-4.1-mini',
    'gpt-4.1',
    'o4-mini',
  ];

  static const List<String> defaultImageModels = [
    'dall-e-3',
    'gpt-image-1',
    'dall-e-2',
  ];

  static OpenAIClient _defaultClientBuilder(OpenAiConfig config) {
    final org = config.organization.trim();
    return OpenAIClient(
      apiKey: config.apiKey.trim(),
      baseUrl: config.normalizedBaseUrl,
      organization: org.isEmpty ? null : org,
      requestsTimeOut: const Duration(seconds: 60),
    );
  }

  /// Loads API key and optional base URL from `.env` or `--dart-define`.
  Future<OpenAiConfig> loadConfigFromEnv() async {
    var envApiKey = '';
    var envBaseUrl = '';
    var envOrg = '';

    try {
      if (!dotenv.isInitialized) {
        await dotenv.load(fileName: '.env');
      }
      envApiKey = dotenv.maybeGet('OPENAI_API_KEY')?.trim() ?? '';
      envBaseUrl = dotenv.maybeGet('OPENAI_BASE_URL')?.trim() ?? '';
      envOrg = dotenv.maybeGet('OPENAI_ORGANIZATION')?.trim() ?? '';
    } catch (_) {
      // Missing or unreadable .env should not crash the feature screen.
    }

    const defineApiKey = String.fromEnvironment('OPENAI_API_KEY');
    const defineBaseUrl = String.fromEnvironment('OPENAI_BASE_URL');
    const defineOrg = String.fromEnvironment('OPENAI_ORGANIZATION');

    return OpenAiConfig(
      apiKey: envApiKey.isNotEmpty ? envApiKey : defineApiKey,
      baseUrl: envBaseUrl.isNotEmpty
          ? envBaseUrl
          : (defineBaseUrl.isNotEmpty
              ? defineBaseUrl
              : OpenAiConfig.defaultBaseUrl),
      organization: envOrg.isNotEmpty ? envOrg : defineOrg,
    );
  }

  /// Streams assistant reply chunks for the given conversation history.
  Stream<String> streamChat({
    required OpenAiConfig config,
    required String model,
    required List<OpenAiChatMessage> history,
    String? systemPrompt,
    double temperature = 0.7,
  }) async* {
    _ensureApiKey(config);

    final client = _clientBuilder(config);
    final messages = _buildChatMessages(
      history: history,
      systemPrompt: systemPrompt,
    );

    try {
      final stream = client.chat.createStream(
        model: model.trim(),
        messages: messages,
        temperature: _supportsTemperature(model) ? temperature : null,
      );

      await for (final chunk in stream) {
        if (chunk.choices.isEmpty) continue;
        final deltaItems = chunk.choices.first.delta.content;
        if (deltaItems == null) continue;
        for (final item in deltaItems) {
          final text = item?.text;
          if (text != null && text.isNotEmpty) {
            yield text;
          }
        }
      }
    } catch (error) {
      throw OpenAiServiceException(formatError(error));
    }
  }

  /// Generates an image from a text prompt using OpenAI Images API.
  Future<OpenAiImageResult> generateImage({
    required OpenAiConfig config,
    required String prompt,
    String model = 'dall-e-3',
    OpenAIImageSize size = OpenAIImageSize.size1024,
    OpenAIImageStyle style = OpenAIImageStyle.vivid,
  }) async {
    _ensureApiKey(config);

    final trimmedPrompt = prompt.trim();
    if (trimmedPrompt.isEmpty) {
      throw const OpenAiServiceException('Vui lòng nhập mô tả hình ảnh.');
    }

    final client = _clientBuilder(config);
    final isGptImage = model.trim().startsWith('gpt-image');
    final isDallE3 = model.trim() == 'dall-e-3';

    try {
      final response = await client.image.create(
        model: model.trim(),
        prompt: trimmedPrompt,
        n: 1,
        size: size,
        style: isDallE3 ? style : null,
        responseFormat: isGptImage ? null : OpenAIImageResponseFormat.url,
      );

      if (!response.haveData) {
        throw const OpenAiServiceException(
          'OpenAI không trả về dữ liệu hình ảnh.',
        );
      }

      final first = response.data.first;
      Uint8List? bytes;
      if (first.haveB64Json && first.b64Json!.isNotEmpty) {
        bytes = base64Decode(first.b64Json!);
      }

      final result = OpenAiImageResult(
        prompt: trimmedPrompt,
        url: first.url,
        bytes: bytes,
        revisedPrompt: first.revisedPrompt,
      );

      if (!result.hasImage) {
        throw const OpenAiServiceException(
          'Không nhận được URL hoặc dữ liệu ảnh hợp lệ.',
        );
      }

      return result;
    } catch (error) {
      if (error is OpenAiServiceException) rethrow;
      throw OpenAiServiceException(formatError(error));
    }
  }

  /// Verifies the API key and returns sorted model IDs from `/models`.
  Future<List<String>> testConnectionAndListModels(OpenAiConfig config) async {
    _ensureApiKey(config);
    final client = _clientBuilder(config);

    try {
      final models = await client.model.list();
      final ids = models.map((m) => m.id).where((id) => id.isNotEmpty).toList()
        ..sort();
      return ids;
    } catch (error) {
      throw OpenAiServiceException(formatError(error));
    }
  }

  List<OpenAIChatCompletionChoiceMessageModel> _buildChatMessages({
    required List<OpenAiChatMessage> history,
    String? systemPrompt,
  }) {
    final messages = <OpenAIChatCompletionChoiceMessageModel>[];
    final trimmedSystem = systemPrompt?.trim() ?? '';
    if (trimmedSystem.isNotEmpty) {
      messages.add(
        OpenAIChatCompletionChoiceMessageModel.textContent(
          role: OpenAIChatMessageRole.system,
          text: trimmedSystem,
        ),
      );
    }

    for (final msg in history) {
      if (msg.isError || msg.content.trim().isEmpty) continue;
      messages.add(
        OpenAIChatCompletionChoiceMessageModel.textContent(
          role: msg.role == OpenAiChatRole.user
              ? OpenAIChatMessageRole.user
              : OpenAIChatMessageRole.assistant,
          text: msg.content,
        ),
      );
    }

    return messages;
  }

  bool _supportsTemperature(String model) {
    final lower = model.trim().toLowerCase();
    return !(lower.startsWith('o1') ||
        lower.startsWith('o3') ||
        lower.startsWith('o4') ||
        lower.startsWith('gpt-5'));
  }

  void _ensureApiKey(OpenAiConfig config) {
    if (!config.hasApiKey) {
      throw const OpenAiServiceException(
        'Chưa có OPENAI_API_KEY. Hãy thêm vào file .env hoặc nhấn biểu tượng cài đặt để nhập khóa API.',
      );
    }
  }

  /// Converts SDK and network errors into readable Vietnamese descriptions.
  static String formatError(Object error) {
    if (error is OpenAiServiceException) {
      return error.message;
    }
    if (error is MissingApiKeyException) {
      return 'Thiếu khóa API OpenAI. Vui lòng kiểm tra cấu hình.';
    }
    if (error is RequestFailedException) {
      if (error.statusCode == 401) {
        return 'Khóa API không hợp lệ hoặc đã hết hạn (HTTP 401): ${error.message}';
      }
      if (error.statusCode == 429) {
        final lower = error.message.toLowerCase();
        if (lower.contains('quota') || lower.contains('billing')) {
          return 'Tài khoản OpenAI đã hết hạn mức / chưa nạp tiền Billing (HTTP 429): ${error.message}';
        }
        return 'Vượt giới hạn tốc độ hoặc hạn mức API (HTTP 429): ${error.message}';
      }
      return 'Lỗi API (HTTP ${error.statusCode}): ${error.message}';
    }
    if (error is OpenAIUnexpectedException) {
      return 'Phản hồi không hợp lệ từ máy chủ: ${error.message}';
    }
    if (error is TimeoutException) {
      return 'Kết nối tới OpenAI bị quá thời gian chờ. Vui lòng thử lại.';
    }
    return 'Đã xảy ra lỗi kết nối: $error';
  }
}
