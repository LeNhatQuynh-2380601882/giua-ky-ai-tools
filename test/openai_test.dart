import 'dart:async';
import 'dart:typed_data';

import 'package:dart_openai/dart_openai.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:giua_ky_ai_tools/features/openai/openai_screen.dart';
import 'package:giua_ky_ai_tools/features/openai/openai_service.dart';
import 'package:material_ui/material_ui.dart';

class _FakeOpenAiService extends OpenAiService {
  final List<String> models = const ['gpt-4o-mini', 'gpt-4o', 'dall-e-3'];
  String? lastChatModel;
  String? lastImagePrompt;

  @override
  Future<OpenAiConfig> loadConfigFromEnv() async {
    return const OpenAiConfig();
  }

  @override
  Stream<String> streamChat({
    required OpenAiConfig config,
    required String model,
    required List<OpenAiChatMessage> history,
    String? systemPrompt,
    double temperature = 0.7,
  }) async* {
    lastChatModel = model;
    yield 'Xin chào ';
    await Future<void>.delayed(const Duration(milliseconds: 10));
    yield 'từ OpenAI!';
  }

  @override
  Future<OpenAiImageResult> generateImage({
    required OpenAiConfig config,
    required String prompt,
    String model = 'dall-e-3',
    OpenAIImageSize size = OpenAIImageSize.size1024,
    OpenAIImageStyle style = OpenAIImageStyle.vivid,
  }) async {
    lastImagePrompt = prompt;
    // 1x1 transparent PNG bytes so Image.memory renders cleanly in widget tests.
    final pngBytes = Uint8List.fromList(const [
      0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A,
      0x00, 0x00, 0x00, 0x0D, 0x49, 0x48, 0x44, 0x52,
      0x00, 0x00, 0x00, 0x01, 0x00, 0x00, 0x00, 0x01,
      0x08, 0x06, 0x00, 0x00, 0x00, 0x1F, 0x15, 0xC4,
      0x89, 0x00, 0x00, 0x00, 0x0A, 0x49, 0x44, 0x41,
      0x54, 0x78, 0x9C, 0x63, 0x00, 0x01, 0x00, 0x00,
      0x05, 0x00, 0x01, 0x0D, 0x0A, 0x2D, 0xB4, 0x00,
      0x00, 0x00, 0x00, 0x49, 0x45, 0x4E, 0x44, 0xAE,
      0x42, 0x60, 0x82,
    ]);
    return OpenAiImageResult(
      prompt: prompt,
      bytes: pngBytes,
      revisedPrompt: 'Prompt tối ưu: $prompt',
    );
  }

  @override
  Future<List<String>> testConnectionAndListModels(OpenAiConfig config) async {
    return models;
  }
}

void main() {
  group('OpenAiConfig', () {
    test('normalizes base URLs without duplicating /v1', () {
      const c1 = OpenAiConfig(baseUrl: 'https://api.openai.com/v1/');
      expect(c1.normalizedBaseUrl, 'https://api.openai.com');

      const c2 = OpenAiConfig(baseUrl: 'https://api.groq.com/openai/v1');
      expect(c2.normalizedBaseUrl, 'https://api.groq.com/openai');

      const c3 = OpenAiConfig(baseUrl: '   ');
      expect(c3.normalizedBaseUrl, OpenAiConfig.defaultBaseUrl);
    });
  });

  group('OpenAiService.formatError', () {
    test('formats common OpenAI SDK and timeout errors in Vietnamese', () {
      expect(
        OpenAiService.formatError(MissingApiKeyException('missing')),
        contains('Thiếu khóa API'),
      );
      expect(
        OpenAiService.formatError(RequestFailedException('Unauthorized', 401)),
        contains('HTTP 401'),
      );
      expect(
        OpenAiService.formatError(RequestFailedException('Rate limit', 429)),
        contains('HTTP 429'),
      );
      expect(
        OpenAiService.formatError(TimeoutException('timed out')),
        contains('quá thời gian chờ'),
      );
    });
  });

  group('OpenAiScreen widget tests', () {
    testWidgets('streams chat reply when user sends a message', (tester) async {
      final fakeService = _FakeOpenAiService();
      await tester.pumpWidget(
        MaterialApp(
          home: OpenAiScreen(
            service: fakeService,
            initialConfig: const OpenAiConfig(apiKey: 'sk-test-123'),
          ),
        ),
      );

      expect(find.text('Đã có key'), findsOneWidget);
      await tester.enterText(
        find.widgetWithText(TextField, 'Nhập tin nhắn cho OpenAI...'),
        'Xin chào',
      );
      await tester.tap(find.byIcon(Icons.send));
      await tester.pumpAndSettle();

      expect(fakeService.lastChatModel, 'gpt-4o-mini');
      expect(find.text('Xin chào từ OpenAI!'), findsOneWidget);
    });

    testWidgets('generates image on Tạo ảnh tab', (tester) async {
      final fakeService = _FakeOpenAiService();
      await tester.pumpWidget(
        MaterialApp(
          home: OpenAiScreen(
            service: fakeService,
            initialConfig: const OpenAiConfig(apiKey: 'sk-test-123'),
          ),
        ),
      );

      await tester.tap(find.text('Tạo ảnh'));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byType(TextField).first,
        'Mèo phi hành gia',
      );
      await tester.tap(find.text('Tạo ảnh AI'));
      await tester.pumpAndSettle();

      expect(fakeService.lastImagePrompt, 'Mèo phi hành gia');
      expect(find.textContaining('Prompt tối ưu: Mèo phi hành gia'), findsOneWidget);
      expect(find.byType(Image), findsOneWidget);
    });

    testWidgets('updates API key via settings bottom sheet', (tester) async {
      final fakeService = _FakeOpenAiService();
      await tester.pumpWidget(
        MaterialApp(
          home: OpenAiScreen(
            service: fakeService,
            initialConfig: const OpenAiConfig(),
          ),
        ),
      );

      expect(find.text('Chưa có key'), findsOneWidget);

      await tester.tap(find.byIcon(Icons.settings));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.widgetWithText(TextField, 'OpenAI API Key'),
        'sk-new-key',
      );
      await tester.tap(find.text('Kiểm tra'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Tìm thấy 3 model'), findsOneWidget);

      await tester.tap(find.text('Lưu cấu hình'));
      await tester.pumpAndSettle();

      expect(find.text('Đã có key'), findsOneWidget);
    });
  });
}
