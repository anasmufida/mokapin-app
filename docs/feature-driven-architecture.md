# Arsitektur Feature-Driven

Referensi struktur kode untuk Mokapin App. Kode di `lib/` dan `test/` sudah mengikuti struktur ini.

## Inti

Kode dikelompokkan berdasarkan **apa yang dilakukan pengguna** (mengedit, mengekspor, mengunggah), bukan berdasarkan jenis file (`screens/`, `services/`, `models/`). Semua yang dibutuhkan satu fitur ada di satu folder, sehingga perubahan pada fitur itu jarang menyentuh folder lain.

## Struktur

```text
lib/
├── main.dart                      # hanya runApp
├── app/
│   └── app.dart                   # MaterialApp, tema, halaman awal
├── core/
│   ├── brand_colors.dart          # warna merek
│   └── site_config.dart           # homeUrl, isAllowedUrl
└── features/
    ├── editor/                    # menampilkan situs Mokapin
    │   ├── boot_hook.dart
    │   ├── editor_page.dart
    │   ├── theme_hook.dart
    │   └── widgets/
    │       ├── launch_view.dart
    │       └── load_error_view.dart
    ├── export/                    # menyimpan hasil ke galeri
    │   ├── export_hook.dart
    │   └── export_service.dart
    └── upload/                    # memilih gambar atau video
        └── media_picker.dart

test/
└── features/                      # mengikuti susunan lib/features
    ├── editor/editor_page_test.dart
    └── export/export_service_test.dart
```

| Folder | Isi | Yang tidak boleh masuk |
|---|---|---|
| `app/` | Perakitan aplikasi: tema, routing, halaman awal | Logika fitur |
| `core/` | Kode tanpa pengetahuan tentang fitur, dipakai lintas fitur | Kode yang hanya dipakai satu fitur |
| `features/` | Satu folder per kemampuan pengguna | Fitur lain |

## Aturan dependensi

```text
main → app → editor → export
                    → upload

semua folder boleh memakai core
```

1. **Impor langsung file yang dibutuhkan**, misalnya `export/export_service.dart`. Jangan membuat file yang isinya hanya `export`. Isi folder `widgets/` hanya dipakai oleh fiturnya sendiri.
2. **Arah impor antarfitur hanya satu.** `editor` boleh memakai `export`, tetapi `export` tidak boleh memakai `editor`.
3. **`core` tidak boleh mengimpor `features` atau `app`.**
4. **Fitur pendukung tidak menampilkan UI milik fitur lain.** `ExportService` mengembalikan teks, lalu `EditorPage` yang menampilkan snackbar.

Dart tidak menegakkan aturan ini secara otomatis, jadi periksa impor saat code review.

## Contoh

### Logika fitur, tanpa widget

Akses ke galeri bisa diganti lewat constructor, sehingga logikanya bisa diuji tanpa perangkat.

```dart
// lib/features/export/export_service.dart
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
```

### Halaman yang merangkai fitur

```dart
// lib/features/editor/editor_page.dart (potongan)
import '../../core/site_config.dart';
import '../export/export_hook.dart';
import '../export/export_service.dart';
import '../upload/media_picker.dart';
import 'widgets/load_error_view.dart';

class _EditorPageState extends State<EditorPage> {
  final controller = WebViewController();
  final exportService = ExportService();
  final mediaPicker = MediaPicker();

  Future<void> onExport(String message) async =>
      info(await exportService.handle(message));

  // ...
}
```

### Test fitur

```dart
// test/features/export/export_service_test.dart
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
```

## Di mana kode baru diletakkan?

1. Hanya dipakai satu fitur → folder fitur itu.
2. Dipakai beberapa fitur dan tidak tahu soal fitur mana pun → `core/`.
3. Kemampuan baru bagi pengguna → folder baru di `features/`.
4. Masih ragu → simpan di fitur yang memakainya. Pindahkan ke `core/` saat fitur kedua benar-benar membutuhkannya.

**Contoh, export video:** tetap di `features/export/`, karena masih kemampuan yang sama. Yang berubah hanya `export_hook.dart` dan `export_service.dart`.

## Kapan menambah lapisan

Mulai dengan folder datar. Pecah hanya saat ada kebutuhan nyata:

| Tanda | Tambahkan |
|---|---|
| Fitur punya beberapa widget sendiri | `widgets/` |
| Fitur punya banyak file, dan UI serta akses data mulai bercampur | `presentation/` dan `data/` |
| Aturan bisnis rumit atau punya lebih dari satu sumber data | `domain/` |
| State dipakai bersama oleh beberapa halaman | State management, misalnya Riverpod atau Bloc |

Mokapin App saat ini belum membutuhkan `domain/`, state management, maupun dependency injection. `setState` dan constructor sudah cukup.

## Konvensi

- Nama file `snake_case`, nama class `PascalCase`, method dan variabel `camelCase`.
- Semua identifier memakai bahasa Inggris. Teks untuk pengguna memakai bahasa Indonesia.
- Nama folder fitur berupa kemampuan (`export`), bukan nama halaman atau teknologi (`webview`).
- Impor relatif di dalam `lib/`, impor `package:mokapin_app/...` di `test/`.
