import 'dart:io';
import 'dart:ui' as ui;

import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

/// Ảnh người dùng đã chọn, kèm kích thước gốc (pixel) để vẽ khung đúng vị trí.
class PickedImage {
  const PickedImage(this.file, this.size);

  final File file;
  final Size size;
}

/// Mở camera hoặc thư viện ảnh. Trả về null nếu người dùng huỷ.
Future<PickedImage?> pickImage(ImageSource source) async {
  final xfile = await ImagePicker().pickImage(
    source: source,
    maxWidth: 1600,
    maxHeight: 1600,
  );
  if (xfile == null) return null;
  final file = File(xfile.path);
  final image = await decodeImageFromList(await file.readAsBytes());
  final size = Size(image.width.toDouble(), image.height.toDouble());
  image.dispose();
  return PickedImage(file, size);
}

/// Một khung chữ nhật cần vẽ lên ảnh (toạ độ theo pixel của ảnh gốc).
class OverlayBox {
  const OverlayBox(this.rect, {this.label, this.color = Colors.greenAccent});

  final Rect rect;
  final String? label;
  final Color color;
}

/// Hiển thị ảnh và vẽ các khung lên trên. Ảnh và lớp vẽ cùng được co giãn
/// bằng FittedBox nên không cần tự tính tỉ lệ.
class ImageWithOverlay extends StatelessWidget {
  const ImageWithOverlay({super.key, required this.image, this.boxes = const []});

  final PickedImage image;
  final List<OverlayBox> boxes;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: FittedBox(
        child: SizedBox(
          width: image.size.width,
          height: image.size.height,
          child: Stack(
            fit: StackFit.expand,
            children: [
              Image.file(image.file, fit: BoxFit.fill),
              CustomPaint(painter: _BoxPainter(boxes, image.size)),
            ],
          ),
        ),
      ),
    );
  }
}

class _BoxPainter extends CustomPainter {
  _BoxPainter(this.boxes, this.imageSize);

  final List<OverlayBox> boxes;
  final Size imageSize;

  @override
  void paint(Canvas canvas, Size size) {
    // Nét vẽ và cỡ chữ theo kích thước ảnh để trông giống nhau trên mọi ảnh.
    final stroke = imageSize.shortestSide / 150;
    final fontSize = imageSize.shortestSide / 28;
    for (final box in boxes) {
      final paint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..color = box.color;
      canvas.drawRect(box.rect, paint);

      final label = box.label;
      if (label == null || label.isEmpty) continue;
      final builder = ui.ParagraphBuilder(ui.ParagraphStyle(fontSize: fontSize))
        ..pushStyle(ui.TextStyle(
          color: Colors.black,
          background: Paint()..color = box.color,
        ))
        ..addText(' $label ');
      final paragraph = builder.build()
        ..layout(ui.ParagraphConstraints(width: imageSize.width));
      final top = (box.rect.top - paragraph.height).clamp(0.0, imageSize.height);
      canvas.drawParagraph(paragraph, Offset(box.rect.left, top));
    }
  }

  @override
  bool shouldRepaint(_BoxPainter old) =>
      old.boxes != boxes || old.imageSize != imageSize;
}

/// Hai nút Chụp ảnh / Chọn ảnh dùng chung cho mọi màn hình.
class PickImageButtons extends StatelessWidget {
  const PickImageButtons({super.key, required this.onPick, this.enabled = true});

  final void Function(ImageSource source) onPick;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: FilledButton.icon(
            onPressed: enabled ? () => onPick(ImageSource.camera) : null,
            icon: const Icon(Icons.photo_camera),
            label: const Text('Chụp ảnh'),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: OutlinedButton.icon(
            onPressed: enabled ? () => onPick(ImageSource.gallery) : null,
            icon: const Icon(Icons.photo_library),
            label: const Text('Chọn ảnh'),
          ),
        ),
      ],
    );
  }
}

/// Khung giữ chỗ khi chưa có ảnh.
class EmptyImageHint extends StatelessWidget {
  const EmptyImageHint({super.key, required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      height: 200,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(12),
      ),
      padding: const EdgeInsets.all(24),
      child: Text(text, textAlign: TextAlign.center),
    );
  }
}

/// Hiện thông báo lỗi ngắn ở cuối màn hình.
void showError(BuildContext context, Object error) {
  ScaffoldMessenger.of(context)
      .showSnackBar(SnackBar(content: Text('Lỗi: $error')));
}
