import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:gal/gal.dart';
import 'package:image_picker/image_picker.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:webview_flutter_android/webview_flutter_android.dart';

import 'export_hook.dart';

final homeUrl = Uri.parse('https://app.mokapin.com/');

bool isAllowedUrl(String url) {
  final uri = Uri.tryParse(url);
  return uri != null &&
      uri.scheme == 'https' &&
      (uri.host == 'mokapin.com' || uri.host.endsWith('.mokapin.com'));
}

void main() => runApp(
  const MaterialApp(debugShowCheckedModeBanner: false, home: MokapinPage()),
);

class MokapinPage extends StatefulWidget {
  const MokapinPage({super.key});

  @override
  State<MokapinPage> createState() => _MokapinPageState();
}

class _MokapinPageState extends State<MokapinPage> {
  final controller = WebViewController();
  int progress = 0;
  bool hasLoadError = false;

  @override
  void initState() {
    super.initState();
    initWebView();
  }

  Future<void> initWebView() async {
    await controller.setJavaScriptMode(JavaScriptMode.unrestricted);
    await controller.addJavaScriptChannel(
      'ExportChannel',
      onMessageReceived: (m) => onExport(m.message),
    );
    await controller.setNavigationDelegate(
      NavigationDelegate(
        onProgress: (p) {
          if (mounted) setState(() => progress = p);
        },
        onPageFinished: (_) => controller.runJavaScript(exportHook),
        onNavigationRequest: (r) => !r.isMainFrame || isAllowedUrl(r.url)
            ? NavigationDecision.navigate
            : NavigationDecision.prevent,
        onWebResourceError: onWebError,
      ),
    );

    final platform = controller.platform;
    if (platform is AndroidWebViewController) {
      await platform.setOnShowFileSelector(pickFiles);
    }
    await controller.loadRequest(homeUrl);
  }

  void onWebError(WebResourceError e) {
    const cancelledCodes = [-999, 102];
    if (e.isForMainFrame != true || cancelledCodes.contains(e.errorCode)) {
      return;
    }
    if (mounted) setState(() => hasLoadError = true);
  }

  Future<void> retry() async {
    setState(() {
      hasLoadError = false;
      progress = 0;
    });
    await controller.loadRequest(homeUrl);
  }

  Future<List<String>> pickFiles(FileSelectorParams params) async {
    final types = params.acceptTypes.where((t) => t.isNotEmpty);
    final imagesOnly =
        types.isNotEmpty && types.every((t) => t.startsWith('image/'));
    final videosOnly =
        types.isNotEmpty && types.every((t) => t.startsWith('video/'));
    final picker = ImagePicker();
    try {
      final List<XFile?> files;
      if (params.mode == FileSelectorMode.openMultiple) {
        files = imagesOnly
            ? await picker.pickMultiImage()
            : videosOnly
            ? await picker.pickMultiVideo()
            : await picker.pickMultipleMedia();
      } else {
        files = [
          imagesOnly
              ? await picker.pickImage(source: ImageSource.gallery)
              : videosOnly
              ? await picker.pickVideo(source: ImageSource.gallery)
              : await picker.pickMedia(),
        ];
      }
      return [for (final f in files.nonNulls) Uri.file(f.path).toString()];
    } catch (e) {
      info('Gagal memilih file: $e');
      return [];
    }
  }

  Future<void> onExport(String message) async {
    try {
      final d = jsonDecode(message) as Map<String, dynamic>;
      if (d['error'] != null) {
        info('Export gagal: ${d['error']}');
        return;
      }
      final mime = d['mime'] as String;
      if (!mime.startsWith('image/')) {
        info(
          mime.startsWith('video/')
              ? 'Export video belum didukung'
              : 'Jenis file ini belum didukung',
        );
        return;
      }
      final name = (d['name'] as String).replaceAll(RegExp(r'\.\w+$'), '');
      await Gal.putImageBytes(base64Decode(d['data'] as String), name: name);
      info('Tersimpan di galeri');
    } catch (e) {
      info('Gagal menyimpan: $e');
    }
  }

  void info(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        if (await controller.canGoBack()) {
          await controller.goBack();
        } else {
          await SystemNavigator.pop();
        }
      },
      child: Scaffold(
        body: Stack(
          children: [
            WebViewWidget(controller: controller),
            if (hasLoadError)
              LoadErrorView(onRetry: retry)
            else if (progress < 100)
              LinearProgressIndicator(value: progress / 100),
          ],
        ),
      ),
    );
  }
}

class LoadErrorView extends StatelessWidget {
  const LoadErrorView({super.key, required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: Theme.of(context).colorScheme.surface,
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.wifi_off, size: 48),
            const SizedBox(height: 16),
            const Text('Mokapin tidak bisa dimuat'),
            const Text('Periksa koneksi internet Anda.'),
            const SizedBox(height: 16),
            FilledButton(onPressed: onRetry, child: const Text('Coba lagi')),
          ],
        ),
      ),
    );
  }
}
