import 'package:material_ui/material_ui.dart';

import 'openai_service.dart';
import 'widgets/api_settings_sheet.dart';
import 'widgets/chat_tab.dart';
import 'widgets/image_tab.dart';

/// Main screen for the Dart OpenAI feature (Chat Completions & Image Generation).
class OpenAiScreen extends StatefulWidget {
  const OpenAiScreen({
    super.key,
    this.service,
    this.initialConfig,
  });

  final OpenAiService? service;
  final OpenAiConfig? initialConfig;

  @override
  State<OpenAiScreen> createState() => _OpenAiScreenState();
}

class _OpenAiScreenState extends State<OpenAiScreen> {
  late final OpenAiService _service;
  late OpenAiConfig _config;
  bool _loadingEnv = true;

  @override
  void initState() {
    super.initState();
    _service = widget.service ?? OpenAiService();
    _config = widget.initialConfig ?? const OpenAiConfig();
    if (widget.initialConfig != null) {
      _loadingEnv = false;
    } else {
      _loadEnvConfig();
    }
  }

  Future<void> _loadEnvConfig() async {
    final loaded = await _service.loadConfigFromEnv();
    if (!mounted) return;
    setState(() {
      _config = loaded;
      _loadingEnv = false;
    });
  }

  Future<void> _openSettings() async {
    final updated = await showModalBottomSheet<OpenAiConfig>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (context) => ApiSettingsSheet(
        initialConfig: _config,
        service: _service,
      ),
    );
    if (updated != null && mounted) {
      setState(() => _config = updated);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Dart OpenAI'),
          actions: [
            Padding(
              padding: const EdgeInsets.only(right: 4),
              child: Chip(
                avatar: Icon(
                  _config.hasApiKey ? Icons.check_circle : Icons.warning_amber,
                  size: 16,
                  color: _config.hasApiKey
                      ? colorScheme.primary
                      : colorScheme.error,
                ),
                label: Text(
                  _config.hasApiKey ? 'Đã có key' : 'Chưa có key',
                  style: const TextStyle(fontSize: 12),
                ),
                visualDensity: VisualDensity.compact,
              ),
            ),
            IconButton(
              onPressed: _openSettings,
              icon: const Icon(Icons.settings),
              tooltip: 'Cấu hình API',
            ),
          ],
          bottom: const TabBar(
            tabs: [
              Tab(icon: Icon(Icons.chat_bubble_outline), text: 'Chat AI'),
              Tab(icon: Icon(Icons.image_outlined), text: 'Tạo ảnh'),
            ],
          ),
        ),
        body: _loadingEnv
            ? const Center(child: CircularProgressIndicator())
            : TabBarView(
                children: [
                  OpenAiChatTab(
                    config: _config,
                    service: _service,
                    onOpenSettings: _openSettings,
                  ),
                  OpenAiImageTab(
                    config: _config,
                    service: _service,
                    onOpenSettings: _openSettings,
                  ),
                ],
              ),
      ),
    );
  }
}
