import 'package:material_ui/material_ui.dart';

import 'core/theme/app_theme.dart';
import 'presentation/pages/gemini_demo_page.dart';
import 'services/ai_client.dart';

/// Public entry widget for the Gemini AI feature (`lib/features/gemini_ai/`).
///
/// Designed with a `const` constructor so the group's `lib/main.dart` can
/// mount `const GeminiAiScreen()` directly without modifying shared files.
class GeminiAiScreen extends StatelessWidget {
  const GeminiAiScreen({
    super.key,
    this.aiClient,
  });

  final AiClient? aiClient;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Theme(
      data: isDark ? AppTheme.dark() : AppTheme.light(),
      child: GeminiDemoPage(aiClient: aiClient),
    );
  }
}
