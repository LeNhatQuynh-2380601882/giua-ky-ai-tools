import 'package:flutter/services.dart';
import 'package:google_mlkit_barcode_scanning/google_mlkit_barcode_scanning.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../widgets/image_with_overlay.dart';

/// Quét QR / mã vạch bằng google_mlkit_barcode_scanning.
class BarcodeScreen extends StatefulWidget {
  const BarcodeScreen({super.key});

  @override
  State<BarcodeScreen> createState() => _BarcodeScreenState();
}

class _BarcodeScreenState extends State<BarcodeScreen> {
  final _scanner = BarcodeScanner(formats: [BarcodeFormat.all]);

  PickedImage? _image;
  List<Barcode>? _barcodes;
  bool _busy = false;

  @override
  void dispose() {
    _scanner.close();
    super.dispose();
  }

  Future<void> _process(ImageSource source) async {
    final picked = await pickImage(source);
    if (picked == null) return;
    setState(() {
      _image = picked;
      _barcodes = null;
      _busy = true;
    });
    try {
      final barcodes =
          await _scanner.processImage(InputImage.fromFilePath(picked.file.path));
      if (mounted) setState(() => _barcodes = barcodes);
    } catch (e) {
      if (mounted) showError(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  /// Mô tả dễ đọc cho từng loại nội dung mã (URL, Wi-Fi, SĐT…).
  String _describe(Barcode b) {
    final v = b.value;
    if (v is BarcodeUrl) return 'Link: ${v.url ?? ''}';
    if (v is BarcodeWifi) {
      return 'Wi-Fi: ${v.ssid ?? ''}\nMật khẩu: ${v.password ?? '(không có)'}';
    }
    if (v is BarcodePhone) return 'Số điện thoại: ${v.number ?? ''}';
    if (v is BarcodeEmail) return 'Email: ${v.address ?? ''}';
    if (v is BarcodeSMS) return 'SMS tới ${v.phoneNumber ?? ''}: ${v.message ?? ''}';
    if (v is BarcodeGeoPoint) return 'Toạ độ: ${v.latitude}, ${v.longitude}';
    if (v is BarcodeContactInfo) {
      return 'Danh bạ: ${v.formattedName ?? ''} '
          '${v.phoneNumbers.map((p) => p.number).join(', ')}';
    }
    return b.displayValue ?? b.rawValue ?? '';
  }

  void _copy(String text) {
    Clipboard.setData(ClipboardData(text: text));
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('Đã copy nội dung mã')));
  }

  @override
  Widget build(BuildContext context) {
    final image = _image;
    final barcodes = _barcodes;
    final boxes = [
      for (final (i, b) in (barcodes ?? const <Barcode>[]).indexed)
        OverlayBox(b.boundingBox, label: '#${i + 1}', color: Colors.orangeAccent),
    ];

    return Scaffold(
      appBar: AppBar(title: const Text('Quét QR / mã vạch')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          PickImageButtons(onPick: _process, enabled: !_busy),
          const SizedBox(height: 16),
          if (image == null)
            const EmptyImageHint(text: 'Chụp hoặc chọn ảnh có mã QR / mã vạch')
          else
            ImageWithOverlay(image: image, boxes: boxes),
          const SizedBox(height: 16),
          if (_busy) const Center(child: CircularProgressIndicator()),
          if (barcodes != null && barcodes.isEmpty)
            const Text('Không tìm thấy mã nào trong ảnh.'),
          for (final (i, b) in (barcodes ?? const <Barcode>[]).indexed)
            Card(
              child: ListTile(
                leading: CircleAvatar(child: Text('${i + 1}')),
                title: Text(_describe(b)),
                subtitle: Text('Định dạng: ${b.format.name} · Loại: ${b.type.name}'),
                trailing: IconButton(
                  icon: const Icon(Icons.copy),
                  tooltip: 'Copy',
                  onPressed: () => _copy(b.rawValue ?? b.displayValue ?? ''),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
