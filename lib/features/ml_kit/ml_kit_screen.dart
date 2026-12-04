import 'package:material_ui/material_ui.dart';

import 'screens/barcode_screen.dart';
import 'screens/face_detection_screen.dart';
import 'screens/labeling_translate_screen.dart';
import 'screens/text_recognition_screen.dart';

/// Thông tin 1 tính năng hiển thị ở màn hình chính.
class _Feature {
  const _Feature(this.title, this.subtitle, this.icon, this.builder);

  final String title;
  final String subtitle;
  final IconData icon;
  final WidgetBuilder builder;
}

class MlKitScreen extends StatelessWidget {
  const MlKitScreen({super.key});

  static final _features = <_Feature>[
    _Feature(
      'Nhận dạng chữ (OCR)',
      'Trích xuất văn bản từ ảnh',
      Icons.text_fields,
      (_) => const TextRecognitionScreen(),
    ),
    _Feature(
      'Quét QR / mã vạch',
      'Đọc nội dung QR, EAN, Code128…',
      Icons.qr_code_scanner,
      (_) => const BarcodeScreen(),
    ),
    _Feature(
      'Nhận diện khuôn mặt',
      'Khung mặt, nụ cười, mắt mở/nhắm',
      Icons.face,
      (_) => const FaceDetectionScreen(),
    ),
    _Feature(
      'Gắn nhãn ảnh + Dịch',
      'Nhận biết vật thể, dịch Anh ↔ Việt offline',
      Icons.translate,
      (_) => const LabelingTranslateScreen(),
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Google ML Kit'),
        backgroundColor: scheme.primaryContainer,
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Chủ đề 12 – AI/Tools · Google ML Kit\nMọi xử lý chạy trên máy, không cần server.',
            style: Theme.of(context).textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          for (final f in _features)
            Card(
              margin: const EdgeInsets.only(bottom: 12),
              child: ListTile(
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                leading: CircleAvatar(
                  backgroundColor: scheme.primary,
                  foregroundColor: scheme.onPrimary,
                  child: Icon(f.icon),
                ),
                title: Text(f.title),
                subtitle: Text(f.subtitle),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => Navigator.of(context)
                    .push(MaterialPageRoute(builder: f.builder)),
              ),
            ),
        ],
      ),
    );
  }
}
