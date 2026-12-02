import 'package:material_ui/material_ui.dart';

import '../openai_service.dart';

/// Bottom sheet allowing the user to configure and test OpenAI API settings.
class ApiSettingsSheet extends StatefulWidget {
  const ApiSettingsSheet({
    super.key,
    required this.initialConfig,
    required this.service,
  });

  final OpenAiConfig initialConfig;
  final OpenAiService service;

  @override
  State<ApiSettingsSheet> createState() => _ApiSettingsSheetState();
}

class _ApiSettingsSheetState extends State<ApiSettingsSheet> {
  late final TextEditingController _apiKeyController;
  late final TextEditingController _baseUrlController;
  late final TextEditingController _orgController;

  bool _obscureKey = true;
  bool _testing = false;
  String? _statusMessage;
  bool _statusSuccess = false;
  List<String> _discoveredModels = const [];

  @override
  void initState() {
    super.initState();
    _apiKeyController = TextEditingController(text: widget.initialConfig.apiKey);
    _baseUrlController =
        TextEditingController(text: widget.initialConfig.baseUrl);
    _orgController =
        TextEditingController(text: widget.initialConfig.organization);
  }

  @override
  void dispose() {
    _apiKeyController.dispose();
    _baseUrlController.dispose();
    _orgController.dispose();
    super.dispose();
  }

  OpenAiConfig _buildDraftConfig() {
    return OpenAiConfig(
      apiKey: _apiKeyController.text.trim(),
      baseUrl: _baseUrlController.text.trim().isEmpty
          ? OpenAiConfig.defaultBaseUrl
          : _baseUrlController.text.trim(),
      organization: _orgController.text.trim(),
    );
  }

  Future<void> _testConnection() async {
    setState(() {
      _testing = true;
      _statusMessage = null;
    });

    try {
      final models =
          await widget.service.testConnectionAndListModels(_buildDraftConfig());
      if (!mounted) return;
      setState(() {
        _testing = false;
        _statusSuccess = true;
        _discoveredModels = models;
        _statusMessage =
            'Kết nối thành công! Tìm thấy ${models.length} model.';
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _testing = false;
        _statusSuccess = false;
        _discoveredModels = const [];
        _statusMessage = OpenAiService.formatError(error);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    final colorScheme = Theme.of(context).colorScheme;

    return Padding(
      padding: EdgeInsets.fromLTRB(16, 16, 16, 16 + bottomInset),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                const Icon(Icons.key),
                const SizedBox(width: 8),
                Text(
                  'Cấu hình OpenAI API',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const Spacer(),
                IconButton(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close),
                  tooltip: 'Đóng',
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              'Mặc định đọc từ file .env (OPENAI_API_KEY). Bạn có thể nhập hoặc đổi trực tiếp tại đây.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _apiKeyController,
              obscureText: _obscureKey,
              decoration: InputDecoration(
                labelText: 'OpenAI API Key',
                hintText: 'sk-...',
                border: const OutlineInputBorder(),
                suffixIcon: IconButton(
                  onPressed: () => setState(() => _obscureKey = !_obscureKey),
                  icon: Icon(
                    _obscureKey ? Icons.visibility : Icons.visibility_off,
                  ),
                  tooltip: _obscureKey ? 'Hiện khóa' : 'Ẩn khóa',
                ),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _baseUrlController,
              decoration: const InputDecoration(
                labelText: 'Base URL (tùy chọn)',
                hintText: 'https://api.openai.com',
                border: OutlineInputBorder(),
              ),
              keyboardType: TextInputType.url,
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                ActionChip(
                  label: const Text('OpenAI'),
                  onPressed: () =>
                      _baseUrlController.text = 'https://api.openai.com',
                ),
                ActionChip(
                  label: const Text('Groq'),
                  onPressed: () =>
                      _baseUrlController.text = 'https://api.groq.com/openai',
                ),
                ActionChip(
                  label: const Text('DeepSeek'),
                  onPressed: () =>
                      _baseUrlController.text = 'https://api.deepseek.com',
                ),
                ActionChip(
                  label: const Text('Ollama (Local)'),
                  onPressed: () =>
                      _baseUrlController.text = 'http://10.0.2.2:11434',
                ),
              ],
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _orgController,
              decoration: const InputDecoration(
                labelText: 'Organization ID (tùy chọn)',
                hintText: 'org-...',
                border: OutlineInputBorder(),
              ),
            ),
            if (_statusMessage != null) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: _statusSuccess
                      ? colorScheme.primaryContainer
                      : colorScheme.errorContainer,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _statusMessage!,
                      style: TextStyle(
                        color: _statusSuccess
                            ? colorScheme.onPrimaryContainer
                            : colorScheme.onErrorContainer,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    if (_discoveredModels.isNotEmpty) ...[
                      const SizedBox(height: 6),
                      Text(
                        'Một số model: ${_discoveredModels.take(6).join(', ')}',
                        style: TextStyle(
                          fontSize: 12,
                          color: colorScheme.onPrimaryContainer,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _testing ? null : _testConnection,
                    icon: _testing
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.wifi_tethering),
                    label: const Text('Kiểm tra'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton.icon(
                    onPressed: () =>
                        Navigator.of(context).pop(_buildDraftConfig()),
                    icon: const Icon(Icons.save),
                    label: const Text('Lưu cấu hình'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
