import 'package:dart_openai/dart_openai.dart';
import 'package:material_ui/material_ui.dart';

import '../openai_service.dart';

/// Image generation tab powered by OpenAI Images API (`dall-e-3` / `gpt-image-1`).
class OpenAiImageTab extends StatefulWidget {
  const OpenAiImageTab({
    super.key,
    required this.config,
    required this.service,
    required this.onOpenSettings,
  });

  final OpenAiConfig config;
  final OpenAiService service;
  final VoidCallback onOpenSettings;

  @override
  State<OpenAiImageTab> createState() => _OpenAiImageTabState();
}

class _OpenAiImageTabState extends State<OpenAiImageTab>
    with AutomaticKeepAliveClientMixin {
  final TextEditingController _promptController = TextEditingController();

  String _selectedModel = OpenAiService.defaultImageModels.first;
  OpenAIImageSize _selectedSize = OpenAIImageSize.size1024;
  OpenAIImageStyle _selectedStyle = OpenAIImageStyle.vivid;

  bool _isLoading = false;
  String? _errorMessage;
  OpenAiImageResult? _result;

  static const List<String> _samplePrompts = [
    'Mèo phi hành gia mặc đồ du hành vũ trụ đứng trên sao Hỏa, phong cách điện ảnh',
    'Thành phố tương lai xanh mát với xe bay và cây cối trên cao, ánh sáng hoàng hôn',
    'Biểu tượng app tối giản hình tia sét và bộ não AI, nền gradient xanh tím',
  ];

  @override
  bool get wantKeepAlive => true;

  @override
  void dispose() {
    _promptController.dispose();
    super.dispose();
  }

  List<OpenAIImageSize> _sizesForModel(String model) {
    switch (model) {
      case 'dall-e-2':
        return const [
          OpenAIImageSize.size256,
          OpenAIImageSize.size512,
          OpenAIImageSize.size1024,
        ];
      case 'gpt-image-1':
        return const [
          OpenAIImageSize.size1024,
          OpenAIImageSize.size1536Horizontal,
          OpenAIImageSize.size1536Vertical,
          OpenAIImageSize.auto,
        ];
      case 'dall-e-3':
      default:
        return const [
          OpenAIImageSize.size1024,
          OpenAIImageSize.size1792Horizontal,
          OpenAIImageSize.size1792Vertical,
        ];
    }
  }

  Future<void> _generate() async {
    final prompt = _promptController.text.trim();
    if (prompt.isEmpty) {
      setState(() => _errorMessage = 'Vui lòng nhập mô tả hình ảnh cần tạo.');
      return;
    }

    if (!widget.config.hasApiKey) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Chưa có OPENAI_API_KEY. Hãy cấu hình trước khi tạo ảnh.'),
          action: SnackBarAction(
            label: 'Cài đặt',
            onPressed: widget.onOpenSettings,
          ),
        ),
      );
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final image = await widget.service.generateImage(
        config: widget.config,
        prompt: prompt,
        model: _selectedModel,
        size: _selectedSize,
        style: _selectedStyle,
      );
      if (!mounted) return;
      setState(() {
        _result = image;
        _isLoading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _errorMessage = OpenAiService.formatError(error);
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final colorScheme = Theme.of(context).colorScheme;
    final availableSizes = _sizesForModel(_selectedModel);
    if (!availableSizes.contains(_selectedSize)) {
      _selectedSize = availableSizes.first;
    }

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        TextField(
          controller: _promptController,
          minLines: 2,
          maxLines: 4,
          decoration: const InputDecoration(
            labelText: 'Mô tả hình ảnh (Prompt)',
            hintText: 'Ví dụ: Một chú robot đang uống cà phê ở Sài Gòn...',
            border: OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 6,
          children: [
            for (var i = 0; i < _samplePrompts.length; i++)
              ActionChip(
                label: Text('Mẫu ${i + 1}'),
                onPressed: _isLoading
                    ? null
                    : () => _promptController.text = _samplePrompts[i],
              ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: DropdownButtonFormField<String>(
                initialValue: _selectedModel,
                isDense: true,
                decoration: const InputDecoration(
                  labelText: 'Model',
                  border: OutlineInputBorder(),
                ),
                items: OpenAiService.defaultImageModels
                    .map(
                      (model) => DropdownMenuItem(
                        value: model,
                        child: Text(model),
                      ),
                    )
                    .toList(),
                onChanged: _isLoading
                    ? null
                    : (value) {
                        if (value == null) return;
                        final sizes = _sizesForModel(value);
                        setState(() {
                          _selectedModel = value;
                          if (!sizes.contains(_selectedSize)) {
                            _selectedSize = sizes.first;
                          }
                        });
                      },
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: DropdownButtonFormField<OpenAIImageSize>(
                initialValue: _selectedSize,
                isDense: true,
                decoration: const InputDecoration(
                  labelText: 'Kích thước',
                  border: OutlineInputBorder(),
                ),
                items: availableSizes
                    .map(
                      (size) => DropdownMenuItem(
                        value: size,
                        child: Text(size.value),
                      ),
                    )
                    .toList(),
                onChanged: _isLoading
                    ? null
                    : (value) {
                        if (value != null) {
                          setState(() => _selectedSize = value);
                        }
                      },
              ),
            ),
          ],
        ),
        if (_selectedModel == 'dall-e-3') ...[
          const SizedBox(height: 12),
          SegmentedButton<OpenAIImageStyle>(
            segments: const [
              ButtonSegment(
                value: OpenAIImageStyle.vivid,
                label: Text('Sống động (Vivid)'),
              ),
              ButtonSegment(
                value: OpenAIImageStyle.natural,
                label: Text('Tự nhiên (Natural)'),
              ),
            ],
            selected: {_selectedStyle},
            onSelectionChanged: _isLoading
                ? null
                : (values) => setState(() => _selectedStyle = values.first),
          ),
        ],
        const SizedBox(height: 16),
        FilledButton.icon(
          onPressed: _isLoading ? null : _generate,
          icon: _isLoading
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.auto_awesome),
          label: Text(_isLoading ? 'Đang tạo ảnh...' : 'Tạo ảnh AI'),
          style: FilledButton.styleFrom(
            minimumSize: const Size.fromHeight(48),
          ),
        ),
        if (_errorMessage != null) ...[
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: colorScheme.errorContainer,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              _errorMessage!,
              style: TextStyle(color: colorScheme.onErrorContainer),
            ),
          ),
        ],
        if (_result != null) ...[
          const SizedBox(height: 16),
          Card(
            clipBehavior: Clip.antiAlias,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (_result!.bytes != null)
                  Image.memory(
                    _result!.bytes!,
                    fit: BoxFit.contain,
                  )
                else if (_result!.url != null)
                  Image.network(
                    _result!.url!,
                    fit: BoxFit.contain,
                    loadingBuilder: (context, child, progress) {
                      if (progress == null) return child;
                      return const SizedBox(
                        height: 240,
                        child: Center(child: CircularProgressIndicator()),
                      );
                    },
                    errorBuilder: (context, error, stackTrace) {
                      return const Padding(
                        padding: EdgeInsets.all(24),
                        child: Text('Không thể tải ảnh từ URL trả về.'),
                      );
                    },
                  ),
                if (_result!.revisedPrompt != null &&
                    _result!.revisedPrompt!.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.all(12),
                    child: Text(
                      'Prompt đã tối ưu: ${_result!.revisedPrompt}',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}
