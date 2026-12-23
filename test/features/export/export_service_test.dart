import 'package:flutter_test/flutter_test.dart';
import 'package:mokapin_app/features/export/export_service.dart';

void main() {
  test('saves an image without its file extension', () async {
    String? savedName;
    final service = ExportService(
      saveImage: (bytes, name) async => savedName = name,
    );

    final result = await service.handle(
      '{"name":"mockup.png","mime":"image/png","data":"AAAA"}',
    );

    expect(savedName, 'mockup');
    expect(result, 'Tersimpan di galeri');
  });
}
