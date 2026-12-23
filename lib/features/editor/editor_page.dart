import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:webview_flutter_android/webview_flutter_android.dart';

import '../../core/site_config.dart';
import '../export/export_hook.dart';
import '../export/export_service.dart';
import '../upload/media_picker.dart';
import 'boot_hook.dart';
import 'theme_hook.dart';
import 'widgets/launch_view.dart';
import 'widgets/load_error_view.dart';

class EditorPage extends StatefulWidget {
  const EditorPage({super.key});

  @override
  State<EditorPage> createState() => _EditorPageState();
}

class _EditorPageState extends State<EditorPage> {
  final controller = WebViewController();
  final exportService = ExportService();
  final mediaPicker = MediaPicker();
  int pageProgress = 0;
  int bootProgress = 0;
  bool isReady = false;
  bool hasLoadError = false;
  bool isDarkTheme = true;

  @override
  void initState() {
    super.initState();
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    initWebView();
  }

  Future<void> initWebView() async {
    await controller.setJavaScriptMode(JavaScriptMode.unrestricted);
    await controller.addJavaScriptChannel(
      'ExportChannel',
      onMessageReceived: (m) => onExport(m.message),
    );
    await controller.addJavaScriptChannel(
      'ThemeChannel',
      onMessageReceived: (m) => onThemeChanged(m.message),
    );
    await controller.addJavaScriptChannel(
      'BootChannel',
      onMessageReceived: (m) => onBootChanged(m.message),
    );
    await controller.setNavigationDelegate(
      NavigationDelegate(
        onProgress: (p) {
          if (mounted) setState(() => pageProgress = p);
        },
        onPageFinished: (_) {
          if (hasLoadError) return;
          controller.runJavaScript(exportHook);
          controller.runJavaScript(themeHook);
          controller.runJavaScript(bootHook);
        },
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
      pageProgress = 0;
      bootProgress = 0;
      isReady = false;
    });
    await controller.loadRequest(homeUrl);
  }

  Future<List<String>> pickFiles(FileSelectorParams params) async {
    try {
      return await mediaPicker.pick(params);
    } catch (e) {
      info('Gagal memilih file: $e');
      return [];
    }
  }

  Future<void> onExport(String message) async =>
      info(await exportService.handle(message));

  void onThemeChanged(String theme) {
    if (mounted) setState(() => isDarkTheme = theme != 'light');
  }

  void onBootChanged(String value) {
    if (!mounted) return;
    setState(() {
      if (value == bootReady) {
        isReady = true;
      } else {
        bootProgress = int.tryParse(value) ?? bootProgress;
      }
    });
  }

  void info(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  @override
  Widget build(BuildContext context) {
    final hasDarkBackground = (isDarkTheme || !isReady) && !hasLoadError;
    final iconBrightness = hasDarkBackground
        ? Brightness.light
        : Brightness.dark;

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
      child: AnnotatedRegion(
        value: SystemUiOverlayStyle(
          statusBarColor: Colors.transparent,
          statusBarIconBrightness: iconBrightness,
          statusBarBrightness: hasDarkBackground
              ? Brightness.dark
              : Brightness.light,
          systemNavigationBarColor: Colors.transparent,
          systemNavigationBarIconBrightness: iconBrightness,
          systemNavigationBarContrastEnforced: false,
        ),
        child: Scaffold(
          body: Stack(
            children: [
              WebViewWidget(controller: controller),
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 300),
                child: hasLoadError
                    ? LoadErrorView(onRetry: retry)
                    : isReady
                    ? null
                    : LaunchView(progress: (pageProgress + bootProgress) / 200),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
