import 'package:image_picker/image_picker.dart';
import 'package:webview_flutter_android/webview_flutter_android.dart';

class MediaPicker {
  final _picker = ImagePicker();

  Future<List<String>> pick(FileSelectorParams params) async {
    final types = params.acceptTypes.where((t) => t.isNotEmpty);
    bool only(String prefix) =>
        types.isNotEmpty && types.every((t) => t.startsWith(prefix));
    final imagesOnly = only('image/');
    final videosOnly = only('video/');

    final List<XFile?> files;
    if (params.mode == FileSelectorMode.openMultiple) {
      files = imagesOnly
          ? await _picker.pickMultiImage()
          : videosOnly
          ? await _picker.pickMultiVideo()
          : await _picker.pickMultipleMedia();
    } else {
      files = [
        imagesOnly
            ? await _picker.pickImage(source: ImageSource.gallery)
            : videosOnly
            ? await _picker.pickVideo(source: ImageSource.gallery)
            : await _picker.pickMedia(),
      ];
    }
    return [for (final f in files.nonNulls) Uri.file(f.path).toString()];
  }
}
