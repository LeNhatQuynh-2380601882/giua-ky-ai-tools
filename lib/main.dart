import 'package:material_ui/material_ui.dart';

import 'features/gemini_ai/gemini_ai_screen.dart';
import 'features/ml_kit/ml_kit_screen.dart';
import 'features/opencv/opencv_screen.dart';
import 'features/openai/openai_screen.dart';
import 'features/speech_tts/speech_tts_screen.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'AI Tools',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorSchemeSeed: Colors.indigo,
        useMaterial3: true,
      ),
      home: const HomeMenu(),
    );
  }
}

class _MenuItem {
  const _MenuItem({
    required this.title,
    required this.icon,
    required this.builder,
  });

  final String title;
  final IconData icon;
  final WidgetBuilder builder;
}

class HomeMenu extends StatelessWidget {
  const HomeMenu({super.key});

  static final List<_MenuItem> _items = [
    _MenuItem(
      title: 'Google ML Kit',
      icon: Icons.document_scanner,
      builder: (_) => const MlKitScreen(),
    ),
    _MenuItem(
      title: 'Google Generative AI (Gemini)',
      icon: Icons.auto_awesome,
      builder: (_) => const GeminiAiScreen(),
    ),
    _MenuItem(
      title: 'Dart OpenAI',
      icon: Icons.chat,
      builder: (_) => const OpenAiScreen(),
    ),
    _MenuItem(
      title: 'Speech to Text & Flutter TTS',
      icon: Icons.record_voice_over,
      builder: (_) => const SpeechTtsScreen(),
    ),
    _MenuItem(
      title: 'OpenCV Dart',
      icon: Icons.camera_enhance,
      builder: (_) => const OpenCvScreen(),
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('AI Tools - Nhóm 5')),
      body: ListView.separated(
        padding: const EdgeInsets.all(16),
        itemCount: _items.length,
        separatorBuilder: (_, _) => const SizedBox(height: 12),
        itemBuilder: (context, index) {
          final item = _items[index];
          return FilledButton.icon(
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(builder: item.builder),
              );
            },
            icon: Icon(item.icon),
            label: Text(item.title),
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(56),
              alignment: Alignment.centerLeft,
            ),
          );
        },
      ),
    );
  }
}
