# Arsitektur Feature-Driven

Referensi struktur kode untuk Mokapin App. Dokumen ini menjelaskan struktur tujuan. Saat dokumen ditulis, kode masih berada di `lib/main.dart` dan `lib/export_hook.dart`.

## Inti

Kode dikelompokkan berdasarkan **apa yang dilakukan pengguna** (mengedit, mengekspor, mengunggah), bukan berdasarkan jenis file (`screens/`, `services/`, `models/`). Semua yang dibutuhkan satu fitur ada di satu folder, sehingga perubahan pada fitur itu jarang menyentuh folder lain.

## Struktur

```text
lib/
├── main.dart                      # hanya runApp
├── app/
│   └── app.dart                   # MaterialApp, tema, halaman awal
├── core/
│   └── site_config.dart           # homeUrl, isAllowedUrl
└── features/
    ├── editor/                    # menampilkan situs Mokapin
    │   ├── editor.dart            # API publik
    │   ├── editor_page.dart
    │   └── widgets/
    │       └── load_error_view.dart
    ├── export/                    # menyimpan hasil ke galeri
    │   ├── export.dart            # API publik
    │   ├── export_hook.dart
    │   └── export_service.dart
    └── upload/                    # memilih gambar atau video
        ├── upload.dart            # API publik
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

1. **Impor fitur lain hanya lewat file API publiknya**, misalnya `export/export.dart`. File lain di folder itu dianggap privat.
2. **Arah impor antarfitur hanya satu.** `editor` boleh memakai `export`, tetapi `export` tidak boleh memakai `editor`.
3. **`core` tidak boleh mengimpor `features` atau `app`.**
4. **Fitur pendukung tidak menampilkan UI milik fitur lain.** `ExportService` mengembalikan teks, lalu `EditorPage` yang menampilkan snackbar.

Dart tidak menegakkan aturan ini secara otomatis, jadi periksa impor saat code review.

## Contoh

### API publik fitur

```dart
// lib/features/export/export.dart
export 'export_hook.dart';
export 'export_service.dart';
```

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
import '../export/export.dart';
import '../upload/upload.dart';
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

## Pemindahan dari kode sekarang

| Sekarang | Tujuan |
|---|---|
| `homeUrl`, `isAllowedUrl` | `core/site_config.dart` |
| `MaterialApp` di `main()` | `app/app.dart` |
| `MokapinPage` | `features/editor/editor_page.dart`, menjadi `EditorPage` |
| `LoadErrorView` | `features/editor/widgets/load_error_view.dart` |
| `onExport` | `features/export/export_service.dart` |
| `export_hook.dart` | `features/export/export_hook.dart` |
| `pickFiles` | `features/upload/media_picker.dart` |
| `test/widget_test.dart` | `test/features/editor/editor_page_test.dart` |

Kerjakan satu fitur per langkah, lalu jalankan `flutter analyze` dan `flutter test` sebelum lanjut.

**Catatan test:** setelah `onExport` memanggil `ExportService`, snackbar muncul satu frame lebih lambat. Empat test yang mengirim pesan export perlu satu `await tester.pump()` tambahan.
