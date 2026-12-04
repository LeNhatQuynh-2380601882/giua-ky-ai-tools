import 'package:material_ui/material_ui.dart';

import '../../core/config/ai_config.dart';
import '../../data/repositories/ai_chat_repository.dart';
import '../../data/sources/default_scenarios.dart';
import '../../services/ai_client.dart';
import '../../services/google_ai_sdk_client.dart';
import '../widgets/chat_message_bubble.dart';

/// Main Gemini AI chat screen wired to [AiChatRepository] and [AiClient].
class GeminiDemoPage extends StatefulWidget {
  const GeminiDemoPage({
    super.key,
    this.aiClient,
  });

  final AiClient? aiClient;

  @override
  State<GeminiDemoPage> createState() => _GeminiDemoPageState();
}

class _GeminiDemoPageState extends State<GeminiDemoPage> {
  late final AiChatRepository _repository;
  final _promptController = TextEditingController();
  final _scrollController = ScrollController();
  bool _isLoading = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    final client =
        widget.aiClient ?? GoogleAiSdkClient(config: AiConfig.fromEnvironment());
    _repository = AiChatRepository(client: client);
  }

  @override
  void dispose() {
    _promptController.dispose();
    _scrollController.dispose();
    _repository.dispose();
    super.dispose();
  }

  Future<void> _submitPrompt([String? prompt]) async {
    final text = (prompt ?? _promptController.text).trim();
    if (text.isEmpty || _isLoading) return;

    setState(() {
      _errorMessage = null;
      _isLoading = true;
      _promptController.clear();
    });

    try {
      await _repository.sendMessage(text);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _errorMessage = _readableError(error);
      });
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
        _scrollToBottom();
      }
    }
  }

  String _readableError(Object error) {
    final message = error
        .toString()
        .replaceFirst('Exception: ', '')
        .replaceFirst('Bad state: ', '');
    if (message.contains('SocketException') ||
        message.contains('ClientException')) {
      return 'Không thể kết nối đến Gemini. Hãy kiểm tra mạng rồi thử lại.';
    }
    return message;
  }

  void _clearHistory() {
    setState(() {
      _repository.clear();
      _errorMessage = null;
    });
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Google Generative AI (Gemini)',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
        centerTitle: false,
        actions: [
          TextButton.icon(
            onPressed: _isLoading ? null : _clearHistory,
            icon: const Icon(Icons.delete_outline),
            label: const Text('Clear'),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: SafeArea(
        top: false,
        child: Column(
          children: [
            _buildScenarioPicker(colorScheme),
            Expanded(child: _buildConversation(colorScheme)),
            _buildComposer(colorScheme),
          ],
        ),
      ),
    );
  }

  Widget _buildScenarioPicker(ColorScheme colorScheme) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Chọn kịch bản demo',
            style: TextStyle(
              color: colorScheme.onSurfaceVariant,
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (final scenario in defaultDemoScenarios)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ActionChip(
                      avatar: Icon(scenario.icon, size: 18),
                      label: Text(scenario.title),
                      onPressed: _isLoading
                          ? null
                          : () => _submitPrompt(scenario.prompt),
                      backgroundColor: colorScheme.surface,
                      side: BorderSide(color: colorScheme.outlineVariant),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildConversation(ColorScheme colorScheme) {
    final messages = _repository.messages;
    if (messages.isEmpty && !_isLoading) {
      return Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: Card(
              elevation: 0,
              color: colorScheme.primaryContainer.withValues(alpha: 0.55),
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  children: [
                    Icon(
                      Icons.auto_awesome,
                      size: 48,
                      color: colorScheme.primary,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Khám phá Gemini',
                      style: Theme.of(context).textTheme.headlineSmall
                          ?.copyWith(fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Chọn một kịch bản phía trên hoặc nhập câu hỏi của bạn. '
                      'Ứng dụng sẽ gửi prompt đến Gemini và hiển thị câu trả lời '
                      'tại đây.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: colorScheme.onSurfaceVariant),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    }

    return ListView.builder(
      controller: _scrollController,
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
      itemCount: messages.length + (_isLoading ? 1 : 0),
      itemBuilder: (context, index) {
        if (index == messages.length) {
          return const LoadingMessageBubble();
        }
        return ChatMessageBubble(message: messages[index]);
      },
    );
  }

  Widget _buildComposer(ColorScheme colorScheme) {
    return Material(
      color: Theme.of(context).scaffoldBackgroundColor,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (_errorMessage != null)
              Container(
                width: double.infinity,
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: colorScheme.errorContainer,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.error_outline, color: colorScheme.error),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        _errorMessage!,
                        style: TextStyle(color: colorScheme.onErrorContainer),
                      ),
                    ),
                  ],
                ),
              ),
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Expanded(
                  child: TextField(
                    controller: _promptController,
                    minLines: 1,
                    maxLines: 4,
                    textCapitalization: TextCapitalization.sentences,
                    textInputAction: TextInputAction.newline,
                    onSubmitted: (_) => _submitPrompt(),
                    decoration: const InputDecoration(
                      hintText: 'Nhập câu hỏi hoặc yêu cầu cho Gemini...',
                      contentPadding: EdgeInsets.symmetric(
                        horizontal: 18,
                        vertical: 14,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                SizedBox(
                  height: 52,
                  width: 52,
                  child: FilledButton(
                    onPressed: _isLoading ? null : () => _submitPrompt(),
                    style: FilledButton.styleFrom(
                      padding: EdgeInsets.zero,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(18),
                      ),
                    ),
                    child: _isLoading
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.send_rounded),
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
