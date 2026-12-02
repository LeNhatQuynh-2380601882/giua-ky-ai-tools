import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../openai_service.dart';

/// Interactive multi-turn chat tab powered by OpenAI Chat Completions streaming.
class OpenAiChatTab extends StatefulWidget {
  const OpenAiChatTab({
    super.key,
    required this.config,
    required this.service,
    required this.onOpenSettings,
  });

  final OpenAiConfig config;
  final OpenAiService service;
  final VoidCallback onOpenSettings;

  @override
  State<OpenAiChatTab> createState() => _OpenAiChatTabState();
}

class _OpenAiChatTabState extends State<OpenAiChatTab>
    with AutomaticKeepAliveClientMixin {
  final TextEditingController _promptController = TextEditingController();
  final TextEditingController _systemPromptController = TextEditingController(
    text: 'Bạn là trợ lý AI hữu ích, trả lời ngắn gọn, rõ ràng bằng tiếng Việt.',
  );
  final ScrollController _scrollController = ScrollController();

  final List<OpenAiChatMessage> _messages = [];
  StreamSubscription<String>? _streamSub;

  String _selectedModel = OpenAiService.defaultChatModels.first;
  double _temperature = 0.7;
  bool _showAdvanced = false;
  bool _isStreaming = false;
  int _idCounter = 0;

  static const List<String> _quickPrompts = [
    'Giải thích StatefulWidget và StatelessWidget trong Flutter',
    'Viết hàm Dart kiểm tra số nguyên tố kèm ví dụ',
    'Tóm tắt lợi ích của REST API streaming (SSE)',
    'Dịch câu sau sang tiếng Anh tự nhiên: "Hôm nay nhóm mình hoàn thành app AI Tools"',
  ];

  static const Map<String, String> _systemPresets = {
    'Mặc định':
        'Bạn là trợ lý AI hữu ích, trả lời ngắn gọn, rõ ràng bằng tiếng Việt.',
    'Lập trình Flutter':
        'Bạn là kỹ sư Flutter/Dart giàu kinh nghiệm. Hãy giải thích ngắn gọn và đưa ví dụ code sạch, dễ hiểu.',
    'Dịch Anh - Việt':
        'Bạn là biên dịch viên chuyên nghiệp. Hãy dịch chính xác, tự nhiên giữa tiếng Việt và tiếng Anh.',
    'Tóm tắt':
        'Hãy tóm tắt nội dung người dùng cung cấp thành các gạch đầu dòng súc tích.',
  };

  @override
  bool get wantKeepAlive => true;

  @override
  void dispose() {
    _streamSub?.cancel();
    _promptController.dispose();
    _systemPromptController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  String _nextId() => 'msg_${++_idCounter}';

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scrollController.hasClients) return;
      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOut,
      );
    });
  }

  Future<void> _sendMessage([String? presetText]) async {
    final text = (presetText ?? _promptController.text).trim();
    if (text.isEmpty || _isStreaming) return;

    if (!widget.config.hasApiKey) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Chưa có OPENAI_API_KEY. Hãy cấu hình trước khi chat.'),
          action: SnackBarAction(
            label: 'Cài đặt',
            onPressed: widget.onOpenSettings,
          ),
        ),
      );
      return;
    }

    if (presetText == null) {
      _promptController.clear();
    }

    final userMessage = OpenAiChatMessage(
      id: _nextId(),
      role: OpenAiChatRole.user,
      content: text,
      createdAt: DateTime.now(),
    );

    final historySnapshot = [..._messages, userMessage];
    final assistantId = _nextId();
    final assistantPlaceholder = OpenAiChatMessage(
      id: assistantId,
      role: OpenAiChatRole.assistant,
      content: '',
      createdAt: DateTime.now(),
      isStreaming: true,
    );

    setState(() {
      _messages
        ..add(userMessage)
        ..add(assistantPlaceholder);
      _isStreaming = true;
    });
    _scrollToBottom();

    final buffer = StringBuffer();
    final stream = widget.service.streamChat(
      config: widget.config,
      model: _selectedModel,
      history: historySnapshot,
      systemPrompt: _systemPromptController.text,
      temperature: _temperature,
    );

    _streamSub = stream.listen(
      (delta) {
        if (!mounted) return;
        buffer.write(delta);
        setState(() {
          final index = _messages.indexWhere((m) => m.id == assistantId);
          if (index != -1) {
            _messages[index] = _messages[index].copyWith(
              content: buffer.toString(),
            );
          }
        });
        _scrollToBottom();
      },
      onError: (Object error) {
        if (!mounted) return;
        final errText = OpenAiService.formatError(error);
        setState(() {
          final index = _messages.indexWhere((m) => m.id == assistantId);
          if (index != -1) {
            _messages[index] = _messages[index].copyWith(
              content: buffer.isEmpty ? errText : '${buffer.toString()}\n\n[$errText]',
              isStreaming: false,
              isError: true,
            );
          }
          _isStreaming = false;
        });
      },
      onDone: () {
        if (!mounted) return;
        setState(() {
          final index = _messages.indexWhere((m) => m.id == assistantId);
          if (index != -1) {
            final finalText = buffer.toString().trim();
            _messages[index] = _messages[index].copyWith(
              content: finalText.isEmpty ? '(Không có nội dung trả về)' : buffer.toString(),
              isStreaming: false,
            );
          }
          _isStreaming = false;
        });
      },
      cancelOnError: true,
    );
  }

  Future<void> _stopStreaming() async {
    await _streamSub?.cancel();
    _streamSub = null;
    if (!mounted) return;
    setState(() {
      _isStreaming = false;
      for (var i = 0; i < _messages.length; i++) {
        if (_messages[i].isStreaming) {
          _messages[i] = _messages[i].copyWith(
            content: _messages[i].content.isEmpty
                ? '(Đã dừng phản hồi)'
                : _messages[i].content,
            isStreaming: false,
          );
        }
      }
    });
  }

  void _clearConversation() {
    if (_isStreaming) return;
    setState(() {
      _messages.clear();
    });
  }

  Future<void> _copyText(String text) async {
    await Clipboard.setData(ClipboardData(text: text));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Đã sao chép nội dung')),
    );
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final colorScheme = Theme.of(context).colorScheme;

    return Column(
      children: [
        _buildToolbar(colorScheme),
        if (_showAdvanced) _buildAdvancedPanel(colorScheme),
        Expanded(
          child: _messages.isEmpty
              ? _buildEmptyState(context)
              : ListView.builder(
                  controller: _scrollController,
                  padding: const EdgeInsets.all(16),
                  itemCount: _messages.length,
                  itemBuilder: (context, index) {
                    return _buildMessageBubble(context, _messages[index]);
                  },
                ),
        ),
        _buildComposer(colorScheme),
      ],
    );
  }

  Widget _buildToolbar(ColorScheme colorScheme) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerLow,
        border: Border(bottom: BorderSide(color: colorScheme.outlineVariant)),
      ),
      child: Row(
        children: [
          Expanded(
            child: DropdownButtonFormField<String>(
              initialValue: _selectedModel,
              isDense: true,
              decoration: const InputDecoration(
                labelText: 'Model',
                border: OutlineInputBorder(),
                contentPadding:
                    EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              ),
              items: OpenAiService.defaultChatModels
                  .map(
                    (model) => DropdownMenuItem<String>(
                      value: model,
                      child: Text(model),
                    ),
                  )
                  .toList(),
              onChanged: _isStreaming
                  ? null
                  : (value) {
                      if (value != null) {
                        setState(() => _selectedModel = value);
                      }
                    },
            ),
          ),
          const SizedBox(width: 8),
          IconButton(
            onPressed: () => setState(() => _showAdvanced = !_showAdvanced),
            icon: Icon(_showAdvanced ? Icons.tune : Icons.tune_outlined),
            tooltip: 'System prompt & Temperature',
          ),
          IconButton(
            onPressed: _messages.isEmpty || _isStreaming
                ? null
                : _clearConversation,
            icon: const Icon(Icons.delete_outline),
            tooltip: 'Xóa hội thoại',
          ),
        ],
      ),
    );
  }

  Widget _buildAdvancedPanel(ColorScheme colorScheme) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerLowest,
        border: Border(bottom: BorderSide(color: colorScheme.outlineVariant)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: _systemPresets.entries.map((entry) {
              return ActionChip(
                label: Text(entry.key),
                onPressed: () {
                  _systemPromptController.text = entry.value;
                },
              );
            }).toList(),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _systemPromptController,
            maxLines: 2,
            decoration: const InputDecoration(
              labelText: 'System Prompt',
              border: OutlineInputBorder(),
              isDense: true,
            ),
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              Text('Temperature: ${_temperature.toStringAsFixed(1)}'),
              Expanded(
                child: Slider(
                  value: _temperature,
                  min: 0.0,
                  max: 1.5,
                  divisions: 15,
                  label: _temperature.toStringAsFixed(1),
                  onChanged: (value) => setState(() => _temperature = value),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Icon(Icons.smart_toy_outlined, size: 52, color: colorScheme.primary),
        const SizedBox(height: 12),
        Text(
          'Trò chuyện với OpenAI',
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 6),
        Text(
          widget.config.hasApiKey
              ? 'Nhập câu hỏi bên dưới hoặc chọn một gợi ý nhanh.'
              : 'Chưa có API key. Nhấn nút cài đặt ở góc trên để thêm khóa OpenAI.',
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
        ),
        if (!widget.config.hasApiKey) ...[
          const SizedBox(height: 12),
          Center(
            child: FilledButton.tonalIcon(
              onPressed: widget.onOpenSettings,
              icon: const Icon(Icons.key),
              label: const Text('Cấu hình API Key'),
            ),
          ),
        ],
        const SizedBox(height: 20),
        Text(
          'Gợi ý nhanh',
          style: Theme.of(context).textTheme.labelLarge,
        ),
        const SizedBox(height: 8),
        ..._quickPrompts.map(
          (prompt) => Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: OutlinedButton(
              onPressed: () => _sendMessage(prompt),
              style: OutlinedButton.styleFrom(
                alignment: Alignment.centerLeft,
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
              ),
              child: Text(prompt),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildMessageBubble(BuildContext context, OpenAiChatMessage message) {
    final colorScheme = Theme.of(context).colorScheme;
    final isUser = message.role == OpenAiChatRole.user;

    final backgroundColor = message.isError
        ? colorScheme.errorContainer
        : isUser
            ? colorScheme.primaryContainer
            : colorScheme.surfaceContainerHighest;

    final foregroundColor = message.isError
        ? colorScheme.onErrorContainer
        : isUser
            ? colorScheme.onPrimaryContainer
            : colorScheme.onSurface;

    return Align(
      alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.84,
        ),
        child: Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: backgroundColor,
            borderRadius: BorderRadius.only(
              topLeft: const Radius.circular(16),
              topRight: const Radius.circular(16),
              bottomLeft: Radius.circular(isUser ? 16 : 4),
              bottomRight: Radius.circular(isUser ? 4 : 16),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    isUser ? 'Bạn' : _selectedModel,
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          color: foregroundColor.withValues(alpha: 0.75),
                          fontWeight: FontWeight.w600,
                        ),
                  ),
                  if (!isUser &&
                      !message.isStreaming &&
                      message.content.isNotEmpty) ...[
                    const SizedBox(width: 8),
                    InkWell(
                      onTap: () => _copyText(message.content),
                      child: Icon(
                        Icons.copy,
                        size: 14,
                        color: foregroundColor.withValues(alpha: 0.75),
                      ),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 4),
              if (message.content.isEmpty && message.isStreaming)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 4),
                  child: SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                )
              else
                SelectableText(
                  message.content,
                  style: TextStyle(color: foregroundColor, height: 1.4),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildComposer(ColorScheme colorScheme) {
    return SafeArea(
      top: false,
      child: Container(
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
        decoration: BoxDecoration(
          color: colorScheme.surface,
          border: Border(top: BorderSide(color: colorScheme.outlineVariant)),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(
              child: TextField(
                controller: _promptController,
                minLines: 1,
                maxLines: 4,
                textInputAction: TextInputAction.send,
                onSubmitted: (_) => _sendMessage(),
                decoration: const InputDecoration(
                  hintText: 'Nhập tin nhắn cho OpenAI...',
                  border: OutlineInputBorder(),
                  contentPadding:
                      EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                ),
              ),
            ),
            const SizedBox(width: 8),
            if (_isStreaming)
              FilledButton.tonalIcon(
                onPressed: _stopStreaming,
                icon: const Icon(Icons.stop),
                label: const Text('Dừng'),
              )
            else
              IconButton.filled(
                onPressed: () => _sendMessage(),
                icon: const Icon(Icons.send),
                tooltip: 'Gửi',
              ),
          ],
        ),
      ),
    );
  }
}
