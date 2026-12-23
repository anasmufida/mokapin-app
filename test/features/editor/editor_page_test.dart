import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mokapin_app/core/site_config.dart';
import 'package:mokapin_app/features/editor/boot_hook.dart';
import 'package:mokapin_app/features/editor/editor_page.dart';
import 'package:mokapin_app/features/editor/theme_hook.dart';
import 'package:mokapin_app/features/editor/widgets/launch_view.dart';
import 'package:mokapin_app/features/editor/widgets/load_error_view.dart';
import 'package:mokapin_app/features/export/export_hook.dart';
import 'package:webview_flutter_platform_interface/webview_flutter_platform_interface.dart';

void main() {
  late FakeWebViewPlatform platform;

  setUp(() {
    platform = FakeWebViewPlatform();
    WebViewPlatform.instance = platform;
  });

  Future<void> pumpPage(WidgetTester tester) async {
    await tester.pumpWidget(const MaterialApp(home: EditorPage()));
    await tester.pump();
  }

  testWidgets('memuat situs Mokapin', (tester) async {
    await pumpPage(tester);

    expect(platform.controller.uri, Uri.parse('https://app.mokapin.com/'));
    expect(platform.controller.jsMode, JavaScriptMode.unrestricted);
    expect(platform.controller.channels.keys, [
      'ExportChannel',
      'ThemeChannel',
      'BootChannel',
    ]);
  });

  testWidgets('layar loading bertahan sampai situs siap', (tester) async {
    await pumpPage(tester);
    double? progress() => tester
        .widget<LinearProgressIndicator>(find.byType(LinearProgressIndicator))
        .value;
    expect(progress(), 0);

    platform.delegate.onProgress!(100);
    await tester.pump();
    expect(progress(), 0.5);

    platform.controller.sendMessage('60', channel: 'BootChannel');
    await tester.pump();
    expect(progress(), 0.8);

    platform.controller.sendMessage(bootReady, channel: 'BootChannel');
    await tester.pumpAndSettle();
    expect(find.byType(LaunchView), findsNothing);
  });

  testWidgets('memasang hook export saat halaman selesai dimuat', (
    tester,
  ) async {
    await pumpPage(tester);

    platform.delegate.onPageFinished!('https://app.mokapin.com/');
    await tester.pump();

    expect(platform.controller.scripts, [exportHook, themeHook, bootHook]);
  });

  testWidgets('warna ikon sistem mengikuti latar', (tester) async {
    await pumpPage(tester);
    Brightness? iconBrightness() => tester
        .widget<AnnotatedRegion<SystemUiOverlayStyle>>(
          find.byType(AnnotatedRegion<SystemUiOverlayStyle>).first,
        )
        .value
        .statusBarIconBrightness;
    expect(iconBrightness(), Brightness.light);

    platform.controller.sendMessage('light', channel: 'ThemeChannel');
    await tester.pump();
    expect(iconBrightness(), Brightness.light);

    platform.controller.sendMessage(bootReady, channel: 'BootChannel');
    await tester.pump();
    expect(iconBrightness(), Brightness.dark);

    platform.controller.sendMessage('dark', channel: 'ThemeChannel');
    platform.delegate.onWebResourceError!(webError(-2));
    await tester.pump();
    expect(iconBrightness(), Brightness.dark);
  });

  testWidgets('menampilkan pesan saat export gagal', (tester) async {
    await pumpPage(tester);

    platform.controller.sendMessage('{"error":"rusak"}');
    await tester.pump();
    await tester.pump();

    expect(find.text('Export gagal: rusak'), findsOneWidget);
  });

  testWidgets('menolak export video', (tester) async {
    await pumpPage(tester);

    platform.controller.sendMessage(
      '{"name":"a.mp4","mime":"video/mp4","data":""}',
    );
    await tester.pump();
    await tester.pump();

    expect(find.text('Export video belum didukung'), findsOneWidget);
  });

  testWidgets('menolak file selain gambar', (tester) async {
    await pumpPage(tester);

    platform.controller.sendMessage(
      '{"name":"a.zip","mime":"application/zip"}',
    );
    await tester.pump();
    await tester.pump();

    expect(find.text('Jenis file ini belum didukung'), findsOneWidget);
  });

  testWidgets('pesan export yang rusak tetap diberitahukan', (tester) async {
    await pumpPage(tester);

    platform.controller.sendMessage('bukan json');
    await tester.pump();
    await tester.pump();

    expect(find.textContaining('Gagal menyimpan'), findsOneWidget);
  });

  testWidgets('saat offline bisa mencoba lagi', (tester) async {
    await pumpPage(tester);
    platform.controller.uri = null;

    platform.delegate.onWebResourceError!(webError(-2));
    await tester.pump();
    expect(find.byType(LoadErrorView), findsOneWidget);

    platform.delegate.onPageFinished!('https://app.mokapin.com/');
    expect(platform.controller.scripts, isEmpty);

    await tester.pumpAndSettle();
    await tester.tap(find.text('Coba lagi'));
    await tester.pumpAndSettle();
    expect(find.byType(LoadErrorView), findsNothing);
    expect(find.byType(LaunchView), findsOneWidget);
    expect(platform.controller.uri, homeUrl);
  });

  testWidgets('error sumber daya kecil dan navigasi batal diabaikan', (
    tester,
  ) async {
    await pumpPage(tester);

    platform.delegate.onWebResourceError!(webError(-2, isMainFrame: false));
    platform.delegate.onWebResourceError!(webError(-999));
    await tester.pump();

    expect(find.byType(LoadErrorView), findsNothing);
  });

  testWidgets('navigasi ke situs lain dicegah', (tester) async {
    await pumpPage(tester);
    final request = platform.delegate.onNavigationRequest!;

    expect(
      await request(
        const NavigationRequest(url: 'https://contoh.com/', isMainFrame: true),
      ),
      NavigationDecision.prevent,
    );
    expect(
      await request(
        const NavigationRequest(
          url: 'https://app.mokapin.com/?device=x',
          isMainFrame: true,
        ),
      ),
      NavigationDecision.navigate,
    );
  });

  test('isAllowedUrl hanya menerima https mokapin.com', () {
    expect(isAllowedUrl('https://mokapin.com/'), isTrue);
    expect(isAllowedUrl('https://app.mokapin.com/'), isTrue);
    expect(isAllowedUrl('http://app.mokapin.com/'), isFalse);
    expect(isAllowedUrl('https://jahatmokapin.com/'), isFalse);
    expect(isAllowedUrl('https://mokapin.com.jahat.com/'), isFalse);
  });
}

WebResourceError webError(int code, {bool isMainFrame = true}) =>
    WebResourceError(
      errorCode: code,
      description: 'gagal',
      isForMainFrame: isMainFrame,
    );

class FakeWebViewPlatform extends WebViewPlatform {
  late FakeWebViewController controller;
  late FakeNavigationDelegate delegate;

  @override
  PlatformWebViewController createPlatformWebViewController(
    PlatformWebViewControllerCreationParams params,
  ) => controller = FakeWebViewController(params);

  @override
  PlatformNavigationDelegate createPlatformNavigationDelegate(
    PlatformNavigationDelegateCreationParams params,
  ) => delegate = FakeNavigationDelegate(params);

  @override
  PlatformWebViewWidget createPlatformWebViewWidget(
    PlatformWebViewWidgetCreationParams params,
  ) => FakeWebViewWidget(params);
}

class FakeWebViewController extends PlatformWebViewController {
  FakeWebViewController(super.params) : super.implementation();

  JavaScriptMode? jsMode;
  final channels = <String, JavaScriptChannelParams>{};
  Uri? uri;
  final scripts = <String>[];

  void sendMessage(String message, {String channel = 'ExportChannel'}) =>
      channels[channel]!.onMessageReceived(JavaScriptMessage(message: message));

  @override
  Future<void> setJavaScriptMode(JavaScriptMode javaScriptMode) async =>
      jsMode = javaScriptMode;

  @override
  Future<void> addJavaScriptChannel(JavaScriptChannelParams params) async =>
      channels[params.name] = params;

  @override
  Future<void> setPlatformNavigationDelegate(
    PlatformNavigationDelegate handler,
  ) async {}

  @override
  Future<void> loadRequest(LoadRequestParams params) async => uri = params.uri;

  @override
  Future<void> runJavaScript(String javaScript) async =>
      scripts.add(javaScript);
}

class FakeNavigationDelegate extends PlatformNavigationDelegate {
  FakeNavigationDelegate(super.params) : super.implementation();

  ProgressCallback? onProgress;
  PageEventCallback? onPageFinished;
  NavigationRequestCallback? onNavigationRequest;
  WebResourceErrorCallback? onWebResourceError;

  @override
  Future<void> setOnNavigationRequest(
    NavigationRequestCallback onNavigationRequest,
  ) async => this.onNavigationRequest = onNavigationRequest;

  @override
  Future<void> setOnWebResourceError(
    WebResourceErrorCallback onWebResourceError,
  ) async => this.onWebResourceError = onWebResourceError;

  @override
  Future<void> setOnProgress(ProgressCallback onProgress) async =>
      this.onProgress = onProgress;

  @override
  Future<void> setOnPageFinished(PageEventCallback onPageFinished) async =>
      this.onPageFinished = onPageFinished;
}

class FakeWebViewWidget extends PlatformWebViewWidget {
  FakeWebViewWidget(super.params) : super.implementation();

  @override
  Widget build(BuildContext context) => const SizedBox.expand();
}
