import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../widgets/image_with_overlay.dart';

/// Nhận diện khuôn mặt bằng google_mlkit_face_detection.
class FaceDetectionScreen extends StatefulWidget {
  const FaceDetectionScreen({super.key});

  @override
  State<FaceDetectionScreen> createState() => _FaceDetectionScreenState();
}

class _FaceDetectionScreenState extends State<FaceDetectionScreen> {
  // enableClassification: tính xác suất cười và mắt mở.
  // accurate: chậm hơn fast nhưng chính xác hơn, hợp với ảnh tĩnh.
  final _detector = FaceDetector(
    options: FaceDetectorOptions(
      enableClassification: true,
      performanceMode: FaceDetectorMode.accurate,
    ),
  );

  PickedImage? _image;
  List<Face>? _faces;
  bool _busy = false;

  @override
  void dispose() {
    _detector.close();
    super.dispose();
  }

  Future<void> _process(ImageSource source) async {
    final picked = await pickImage(source);
    if (picked == null) return;
    setState(() {
      _image = picked;
      _faces = null;
      _busy = true;
    });
    try {
      final faces =
          await _detector.processImage(InputImage.fromFilePath(picked.file.path));
      if (mounted) setState(() => _faces = faces);
    } catch (e) {
      if (mounted) showError(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  static String _percent(double? p) =>
      p == null ? '–' : '${(p * 100).toStringAsFixed(0)}%';

  @override
  Widget build(BuildContext context) {
    final image = _image;
    final faces = _faces;
    final boxes = [
      for (final (i, f) in (faces ?? const <Face>[]).indexed)
        OverlayBox(f.boundingBox, label: 'Mặt ${i + 1}', color: Colors.cyanAccent),
    ];

    return Scaffold(
      appBar: AppBar(title: const Text('Nhận diện khuôn mặt')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          PickImageButtons(onPick: _process, enabled: !_busy),
          const SizedBox(height: 16),
          if (image == null)
            const EmptyImageHint(text: 'Chụp hoặc chọn ảnh có người (selfie, ảnh nhóm…)')
          else
            ImageWithOverlay(image: image, boxes: boxes),
          const SizedBox(height: 16),
          if (_busy) const Center(child: CircularProgressIndicator()),
          if (faces != null)
            Text(
              faces.isEmpty
                  ? 'Không tìm thấy khuôn mặt nào.'
                  : 'Tìm thấy ${faces.length} khuôn mặt',
              style: Theme.of(context).textTheme.titleMedium,
            ),
          for (final (i, f) in (faces ?? const <Face>[]).indexed)
            Card(
              child: ListTile(
                leading: CircleAvatar(child: Text('${i + 1}')),
                title: Text('Cười: ${_percent(f.smilingProbability)}'),
                subtitle: Text(
                  'Mắt trái mở: ${_percent(f.leftEyeOpenProbability)} · '
                  'Mắt phải mở: ${_percent(f.rightEyeOpenProbability)}\n'
                  'Góc quay đầu: ${f.headEulerAngleY?.toStringAsFixed(0) ?? '–'}°',
                ),
                isThreeLine: true,
              ),
            ),
        ],
      ),
    );
  }
}
