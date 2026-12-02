import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:giua_ky_ai_tools/main.dart';

void main() {
  testWidgets('Menu chính hiển thị 5 chức năng, mở màn hình con và quay lại',
      (WidgetTester tester) async {
    await tester.pumpWidget(const MyApp());

    const titles = [
      'Google ML Kit',
      'Google Generative AI (Gemini)',
      'Dart OpenAI',
      'Speech to Text & Flutter TTS',
      'OpenCV Dart',
    ];

    for (final title in titles) {
      expect(find.text(title), findsOneWidget);
    }

    for (final title in titles) {
      await tester.tap(find.text(title));
      await tester.pumpAndSettle();

      expect(find.text(title), findsOneWidget);
      if (title == 'Dart OpenAI') {
        expect(find.text('Chat AI'), findsOneWidget);
        expect(find.text('Tạo ảnh'), findsOneWidget);
      } else {
        expect(find.text('Đang phát triển'), findsOneWidget);
      }

      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
    }
  });
}
