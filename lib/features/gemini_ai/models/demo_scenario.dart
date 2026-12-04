import 'package:material_ui/material_ui.dart';

/// Quick demo prompt preset displayed on the Gemini AI screen.
class DemoScenario {
  const DemoScenario({
    required this.title,
    required this.icon,
    required this.prompt,
  });

  final String title;
  final IconData icon;
  final String prompt;
}
