import 'package:flutter/services.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../widgets/image_with_overlay.dart';

/// Nhận dạng chữ (OCR) bằng google_mlkit_text_recognition.
class TextRecognitionScreen extends StatefulWidget {
  const TextRecognitionScreen({super.key});

  @override
  State<TextRecognitionScreen> createState() => _TextRecognitionScreenState();
}

class _TextRecognitionScreenState extends State<TextRecognitionScreen> {
  // Bộ nhận dạng chữ Latin: đọc được cả tiếng Việt có dấu.
  final _recognizer = TextRecognizer(script: TextRecognitionScript.latin);

  PickedImage? _image;
  RecognizedText? _result;
  bool _busy = false;

  @override
  void dispose() {
    _recognizer.close();
    super.dispose();
  }

  Future<void> _process(ImageSource source) async {
    final picked = await pickImage(source);
    if (picked == null) return;
    setState(() {
      _image = picked;
      _result = null;
      _busy = true;
    });
    try {
      final result = await _recognizer
          .processImage(InputImage.fromFilePath(picked.file.path));
      if (mounted) setState(() => _result = result);
    } catch (e) {
      if (mounted) showError(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _copy(String text) {
    Clipboard.setData(ClipboardData(text: text));
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('Đã copy văn bản')));
  }

  @override
  Widget build(BuildContext context) {
    final image = _image;
    final result = _result;
    final boxes = [
      for (final block in result?.blocks ?? const <TextBlock>[])
        OverlayBox(block.boundingBox),
    ];

    return Scaffold(
      appBar: AppBar(title: const Text('Nhận dạng chữ (OCR)')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          PickImageButtons(onPick: _process, enabled: !_busy),
          const SizedBox(height: 16),
          if (image == null)
            const EmptyImageHint(
                text: 'Chụp hoặc chọn ảnh có chữ (trang sách, biển hiệu, hoá đơn…)')
          else
            ImageWithOverlay(image: image, boxes: boxes),
          const SizedBox(height: 16),
          if (_busy) const Center(child: CircularProgressIndicator()),
          if (result != null && result.text.trim().isEmpty)
            const Text('Không tìm thấy chữ trong ảnh.'),
          if (result != null && result.text.trim().isNotEmpty) ...[
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Kết quả: ${result.blocks.length} khối, '
                    '${result.blocks.fold<int>(0, (n, b) => n + b.lines.length)} dòng',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                TextButton.icon(
                  onPressed: () => _copy(result.text),
                  icon: const Icon(Icons.copy),
                  label: const Text('Copy'),
                ),
              ],
            ),
            const SizedBox(height: 8),
            SelectableText(result.text),
          ],
        ],
      ),
    );
  }
}
