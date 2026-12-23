import 'dart:convert';
import 'dart:typed_data';

import 'package:gal/gal.dart';

typedef SaveImage = Future<void> Function(Uint8List bytes, String name);

class ExportService {
  ExportService({this.saveImage = _saveToGallery});

  final SaveImage saveImage;

  static Future<void> _saveToGallery(Uint8List bytes, String name) =>
      Gal.putImageBytes(bytes, name: name);

  Future<String> handle(String message) async {
    try {
      final data = jsonDecode(message) as Map<String, dynamic>;
      if (data['error'] != null) return 'Export gagal: ${data['error']}';

      final mime = data['mime'] as String;
      if (mime.startsWith('video/')) return 'Export video belum didukung';
      if (!mime.startsWith('image/')) return 'Jenis file ini belum didukung';

      final name = (data['name'] as String).replaceAll(RegExp(r'\.\w+$'), '');
      await saveImage(base64Decode(data['data'] as String), name);
      return 'Tersimpan di galeri';
    } catch (e) {
      return 'Gagal menyimpan: $e';
    }
  }
}
