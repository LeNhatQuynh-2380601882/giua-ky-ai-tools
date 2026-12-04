import 'package:google_mlkit_image_labeling/google_mlkit_image_labeling.dart';
import 'package:google_mlkit_language_id/google_mlkit_language_id.dart';
import 'package:google_mlkit_translation/google_mlkit_translation.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../widgets/image_with_overlay.dart';

/// Gắn nhãn ảnh (image labeling) + nhận diện ngôn ngữ + dịch offline.
class LabelingTranslateScreen extends StatelessWidget {
  const LabelingTranslateScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Gắn nhãn ảnh + Dịch'),
          bottom: const TabBar(tabs: [
            Tab(icon: Icon(Icons.label), text: 'Gắn nhãn ảnh'),
            Tab(icon: Icon(Icons.translate), text: 'Dịch văn bản'),
          ]),
        ),
        body: const TabBarView(children: [_LabelingTab(), _TranslateTab()]),
      ),
    );
  }
}

/// Đảm bảo model dịch của 2 ngôn ngữ đã tải về máy (chỉ tải lần đầu, ~30MB/ngôn ngữ).
Future<void> _ensureModels(List<TranslateLanguage> languages) async {
  final manager = OnDeviceTranslatorModelManager();
  for (final lang in languages) {
    if (!await manager.isModelDownloaded(lang.bcpCode)) {
      await manager.downloadModel(lang.bcpCode, isWifiRequired: false);
    }
  }
}

// ---------------------------------------------------------------------------
// Tab 1: Gắn nhãn ảnh
// ---------------------------------------------------------------------------

class _LabelingTab extends StatefulWidget {
  const _LabelingTab();

  @override
  State<_LabelingTab> createState() => _LabelingTabState();
}

class _LabelingTabState extends State<_LabelingTab>
    with AutomaticKeepAliveClientMixin {
  // Model có sẵn trong ML Kit, nhận biết ~400 loại đối tượng (nhãn tiếng Anh).
  final _labeler = ImageLabeler(options: ImageLabelerOptions(confidenceThreshold: 0.5));

  PickedImage? _image;
  List<ImageLabel>? _labels;
  Map<String, String> _vietnamese = {};
  bool _busy = false;

  @override
  bool get wantKeepAlive => true;

  @override
  void dispose() {
    _labeler.close();
    super.dispose();
  }

  Future<void> _process(ImageSource source) async {
    final picked = await pickImage(source);
    if (picked == null) return;
    setState(() {
      _image = picked;
      _labels = null;
      _vietnamese = {};
      _busy = true;
    });
    try {
      final labels =
          await _labeler.processImage(InputImage.fromFilePath(picked.file.path));
      labels.sort((a, b) => b.confidence.compareTo(a.confidence));
      if (mounted) setState(() => _labels = labels);
    } catch (e) {
      if (mounted) showError(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  /// Dịch các nhãn tiếng Anh sang tiếng Việt bằng model offline.
  Future<void> _translateLabels() async {
    final labels = _labels;
    if (labels == null || labels.isEmpty) return;
    setState(() => _busy = true);
    final translator = OnDeviceTranslator(
      sourceLanguage: TranslateLanguage.english,
      targetLanguage: TranslateLanguage.vietnamese,
    );
    try {
      await _ensureModels([TranslateLanguage.english, TranslateLanguage.vietnamese]);
      final result = <String, String>{};
      for (final l in labels) {
        result[l.label] = await translator.translateText(l.label);
      }
      if (mounted) setState(() => _vietnamese = result);
    } catch (e) {
      if (mounted) showError(context, e);
    } finally {
      await translator.close();
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final image = _image;
    final labels = _labels;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        PickImageButtons(onPick: _process, enabled: !_busy),
        const SizedBox(height: 16),
        if (image == null)
          const EmptyImageHint(text: 'Chụp hoặc chọn ảnh bất kỳ (con vật, đồ ăn, phong cảnh…)')
        else
          ImageWithOverlay(image: image),
        const SizedBox(height: 16),
        if (_busy) const Center(child: CircularProgressIndicator()),
        if (labels != null && labels.isEmpty)
          const Text('Không nhận ra đối tượng nào (độ tin cậy < 50%).'),
        if (labels != null && labels.isNotEmpty) ...[
          Row(
            children: [
              Expanded(
                child: Text('Nhãn nhận được',
                    style: Theme.of(context).textTheme.titleMedium),
              ),
              TextButton.icon(
                onPressed: _busy ? null : _translateLabels,
                icon: const Icon(Icons.translate),
                label: const Text('Dịch sang tiếng Việt'),
              ),
            ],
          ),
          for (final l in labels)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _vietnamese.containsKey(l.label)
                        ? '${l.label} → ${_vietnamese[l.label]}'
                        : l.label,
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Expanded(child: LinearProgressIndicator(value: l.confidence)),
                      const SizedBox(width: 8),
                      Text('${(l.confidence * 100).toStringAsFixed(0)}%'),
                    ],
                  ),
                ],
              ),
            ),
        ],
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Tab 2: Nhận diện ngôn ngữ + dịch văn bản
// ---------------------------------------------------------------------------

class _TranslateTab extends StatefulWidget {
  const _TranslateTab();

  @override
  State<_TranslateTab> createState() => _TranslateTabState();
}

class _TranslateTabState extends State<_TranslateTab>
    with AutomaticKeepAliveClientMixin {
  final _input = TextEditingController(text: 'Hello, welcome to Google ML Kit!');
  final _languageId = LanguageIdentifier(confidenceThreshold: 0.5);

  bool _enToVi = true;
  String? _detected;
  String? _output;
  String? _status;
  bool _busy = false;

  @override
  bool get wantKeepAlive => true;

  @override
  void dispose() {
    _input.dispose();
    _languageId.close();
    super.dispose();
  }

  Future<void> _translate() async {
    final text = _input.text.trim();
    if (text.isEmpty) return;
    final source = _enToVi ? TranslateLanguage.english : TranslateLanguage.vietnamese;
    final target = _enToVi ? TranslateLanguage.vietnamese : TranslateLanguage.english;
    final translator =
        OnDeviceTranslator(sourceLanguage: source, targetLanguage: target);
    setState(() {
      _busy = true;
      _output = null;
      _status = 'Đang nhận diện ngôn ngữ…';
    });
    try {
      final code = await _languageId.identifyLanguage(text);
      if (mounted) {
        setState(() {
          _detected = code == _languageId.undeterminedLanguageCode ? 'không xác định' : code;
          _status = 'Đang kiểm tra / tải model dịch (lần đầu cần mạng)…';
        });
      }
      await _ensureModels([source, target]);
      if (mounted) setState(() => _status = 'Đang dịch…');
      final result = await translator.translateText(text);
      if (mounted) setState(() => _output = result);
    } catch (e) {
      if (mounted) showError(context, e);
    } finally {
      await translator.close();
      if (mounted) {
        setState(() {
          _busy = false;
          _status = null;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final theme = Theme.of(context);
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        SegmentedButton<bool>(
          segments: const [
            ButtonSegment(value: true, label: Text('Anh → Việt')),
            ButtonSegment(value: false, label: Text('Việt → Anh')),
          ],
          selected: {_enToVi},
          onSelectionChanged: _busy ? null : (s) => setState(() => _enToVi = s.first),
        ),
        const SizedBox(height: 16),
        TextField(
          controller: _input,
          minLines: 3,
          maxLines: 6,
          decoration: const InputDecoration(
            labelText: 'Văn bản cần dịch',
            border: OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: 12),
        FilledButton.icon(
          onPressed: _busy ? null : _translate,
          icon: const Icon(Icons.translate),
          label: const Text('Nhận diện ngôn ngữ & Dịch'),
        ),
        const SizedBox(height: 16),
        if (_status != null)
          Row(children: [
            const SizedBox(
                width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2)),
            const SizedBox(width: 8),
            Expanded(child: Text(_status!)),
          ]),
        if (_detected != null)
          Text('Ngôn ngữ phát hiện: $_detected', style: theme.textTheme.bodyMedium),
        if (_output != null) ...[
          const SizedBox(height: 12),
          Text('Bản dịch', style: theme.textTheme.titleMedium),
          const SizedBox(height: 4),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: theme.colorScheme.secondaryContainer,
              borderRadius: BorderRadius.circular(8),
            ),
            child: SelectableText(_output!),
          ),
        ],
      ],
    );
  }
}
