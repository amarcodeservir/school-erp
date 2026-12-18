 import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_inappwebview/flutter_inappwebview.dart';
import 'package:permission_handler/permission_handler.dart';
import '../api/api_client.dart';

class FaceApiWebView extends StatefulWidget {
  final void Function(FaceApiWebViewCtrl controller) onReady;

  const FaceApiWebView({super.key, required this.onReady});

  @override
  State<FaceApiWebView> createState() => _FaceApiWebViewState();
}

class _FaceApiWebViewState extends State<FaceApiWebView> {
  final FaceApiWebViewCtrl _apiCtrl = FaceApiWebViewCtrl();

  /// Derive the scanner page URL from the API base URL.
  Uri _getScannerUri() {
    final apiBase = ApiClient.instance.dio.options.baseUrl;
    final uri = Uri.parse(apiBase);
    return Uri(
      scheme: uri.scheme,
      host: uri.host,
      port: uri.port,
      path: '/face-scanner.html',
    );
  }

  @override
  void initState() {
    super.initState();
    _requestPermissions();
  }

  Future<void> _requestPermissions() async {
    await Permission.camera.request();
  }

  @override
  Widget build(BuildContext context) {
    return InAppWebView(
      initialUrlRequest: URLRequest(url: WebUri.uri(_getScannerUri())),
      initialSettings: InAppWebViewSettings(
        javaScriptEnabled: true,
        mediaPlaybackRequiresUserGesture: false,
        allowsInlineMediaPlayback: true,
        // Ensure proper rendering
        useHybridComposition: true,
        // Transparency
        transparentBackground: true,
      ),
      // ── Grant camera/mic permissions when the page requests them ──
      onPermissionRequest: (InAppWebViewController controller, PermissionRequest request) async {
        return PermissionResponse(
          resources: request.resources,
          action: PermissionResponseAction.GRANT,
        );
      },
      onWebViewCreated: (InAppWebViewController controller) {
        _apiCtrl._setWebViewController(controller);

        // Listen for messages from JS
        controller.addJavaScriptHandler(
          handlerName: 'FaceApiHandler',
          callback: (List<dynamic> args) {
            if (args.isEmpty) return;
            final data = args[0] is String ? jsonDecode(args[0]) : args[0];
            _handleMessage(data);
          },
        );
      },
      onLoadStop: (InAppWebViewController controller, WebUri? url) {
        debugPrint('[FaceWebView] Page loaded: $url');
      },
      onConsoleMessage: (InAppWebViewController controller, ConsoleMessage msg) {
        debugPrint('[FaceWebView JS] ${msg.message}');
      },
    );
  }

  void _handleMessage(dynamic data) {
    final type = data['type'] as String?;
    if (type == 'ready') {
      widget.onReady(_apiCtrl);
    } else if (type == 'result') {
      final vector = List<double>.from(
        (data['vector'] as List).map((e) => (e as num).toDouble()),
      );
      _apiCtrl.completeVector(vector);
    } else if (type == 'error') {
      _apiCtrl.completeError(data['message'] as String);
    }
  }
}

class FaceApiWebViewCtrl {
  InAppWebViewController? _controller;
  Completer<List<double>>? _completer;

  void _setWebViewController(InAppWebViewController controller) {
    _controller = controller;
  }

  void completeVector(List<double> vector) {
    if (_completer != null && !_completer!.isCompleted) {
      _completer!.complete(vector);
    }
  }

  void completeError(String error) {
    if (_completer != null && !_completer!.isCompleted) {
      _completer!.completeError(error);
    }
  }

  Future<List<double>> captureAndExtract() async {
    if (_controller == null) throw 'FaceApiWebView is not ready yet.';

    _completer = Completer<List<double>>();

    await _controller!.evaluateJavascript(source: "captureAndExtract()");

    return _completer!.future;
  }
}
