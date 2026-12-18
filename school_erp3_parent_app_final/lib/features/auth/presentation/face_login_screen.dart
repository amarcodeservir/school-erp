import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_inappwebview/flutter_inappwebview.dart';
import 'package:go_router/go_router.dart';
import 'package:permission_handler/permission_handler.dart';
import '../../../core/api/api_client.dart';
import 'auth_controller.dart';

/// Steps in the face recognition flow
enum _FaceStep { loading, scanning, verifying, success, failed }

class FaceLoginScreen extends ConsumerStatefulWidget {
  const FaceLoginScreen({super.key});

  @override
  ConsumerState<FaceLoginScreen> createState() => _FaceLoginScreenState();
}

class _FaceLoginScreenState extends ConsumerState<FaceLoginScreen>
    with TickerProviderStateMixin {
  InAppWebViewController? _webCtrl;
  late AnimationController _pulseCtrl;
  late AnimationController _confidenceCtrl;

  _FaceStep _step = _FaceStep.loading;
  int _attemptCount = 0;
  double _confidence = 0.0;
  String _failReason = '';
  Uint8List? _capturedFaceBytes;
  bool _authInProgress = false;
  static const int _maxAttempts = 3;

  // Debug log — never triggers setState; read-only display
  final List<String> _debugLogs = [];
  Timer? _timeoutTimer;
  bool _showDebug = false;
  String _loadingSubText = 'Connecting to server...';

  // 128-d vector visualization (first 20 values)
  List<double> _vectorPreview = [];

  // The WebView widget — built ONCE, never rebuilt
  late final Widget _webViewWidget;
  late final Uri _scannerUri;

  String get _statusText {
    switch (_step) {
      case _FaceStep.loading:
        return 'Preparing camera...';
      case _FaceStep.scanning:
        return 'Look into the camera and hold still';
      case _FaceStep.verifying:
        return 'Recognizing your face...';
      case _FaceStep.success:
        return 'Face recognized successfully!';
      case _FaceStep.failed:
        return _failReason;
    }
  }

  Uri _buildScannerUri() {
    final apiBase = ApiClient.instance.dio.options.baseUrl;
    final uri = Uri.parse(apiBase);
    return Uri(scheme: uri.scheme, host: uri.host, port: uri.port, path: '/face-scanner.html');
  }

  void _addDebug(String msg) {
    final ts = DateTime.now().toString().substring(11, 19);
    debugPrint('[FaceLogin] $msg');
    _debugLogs.add('[$ts] $msg');
    if (_debugLogs.length > 40) {
      _debugLogs.removeAt(0);
    }
    // NOTE: NO setState here — this is deliberate to avoid rebuild storms.
    // Debug panel reads from _debugLogs when the panel is open and user taps refresh.
  }

  @override
  void initState() {
    super.initState();
    _pulseCtrl = AnimationController(vsync: this, duration: const Duration(seconds: 2))
      ..repeat(reverse: true);
    _confidenceCtrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 1200));

    _scannerUri = _buildScannerUri();
    _addDebug('Scanner URL: $_scannerUri');

    // Build the InAppWebView widget ONCE — it must never be recreated
    _webViewWidget = InAppWebView(
      initialUrlRequest: URLRequest(url: WebUri.uri(_scannerUri)),
      initialSettings: InAppWebViewSettings(
        javaScriptEnabled: true,
        mediaPlaybackRequiresUserGesture: false,
        allowsInlineMediaPlayback: true,
        useHybridComposition: true,
        transparentBackground: true,
      ),
      onPermissionRequest: (controller, request) async {
        _addDebug('Permission request: ${request.resources}');
        return PermissionResponse(
          resources: request.resources,
          action: PermissionResponseAction.GRANT,
        );
      },
      onWebViewCreated: (controller) {
        _addDebug('WebView created');
        _webCtrl = controller;
        controller.addJavaScriptHandler(
          handlerName: 'FaceApiHandler',
          callback: (List<dynamic> args) {
            if (args.isEmpty) return;
            final data = args[0] is String ? jsonDecode(args[0]) : args[0];
            _handleMessage(data);
          },
        );
      },
      onLoadStart: (controller, url) {
        _addDebug('Page load START: $url');
      },
      onLoadStop: (controller, url) {
        _addDebug('Page load STOP: $url');
      },
      onReceivedError: (controller, request, error) {
        _addDebug('❌ Load error: ${error.type} — ${error.description}');
        if (mounted && _step == _FaceStep.loading) {
          setState(() {
            _step = _FaceStep.failed;
            _failReason = 'Could not load face scanner.\n${error.description}';
            _showDebug = true;
          });
        }
      },
      onReceivedHttpError: (controller, request, response) {
        _addDebug('❌ HTTP error ${response.statusCode}: ${request.url}');
      },
      onConsoleMessage: (controller, msg) {
        _addDebug('JS: ${msg.message}');
      },
    );

    _requestPermissions();
    _startTimeout();
  }

  @override
  void dispose() {
    _pulseCtrl.dispose();
    _confidenceCtrl.dispose();
    _timeoutTimer?.cancel();
    super.dispose();
  }

  void _startTimeout() {
    _timeoutTimer?.cancel();
    _timeoutTimer = Timer(const Duration(seconds: 30), () {
      if (mounted && _step == _FaceStep.loading) {
        _addDebug('TIMEOUT: WebView did not send ready after 30s');
        setState(() {
          _step = _FaceStep.failed;
          _failReason = 'Face scanner timed out.\nCheck internet connection and try again.';
          _showDebug = true;
        });
      }
    });
  }

  Future<void> _requestPermissions() async {
    final status = await Permission.camera.request();
    _addDebug('Camera permission: $status');
  }

  void _handleMessage(dynamic data) {
    final type = data['type'] as String?;
    _addDebug('JS → Flutter: type=$type msg=${data['message'] ?? ''}');

    if (type == 'ready') {
      _timeoutTimer?.cancel();
      _addDebug('✅ WebView READY');
      if (mounted) {
        setState(() => _step = _FaceStep.scanning);
      }
    } else if (type == 'status') {
      final msg = data['message'] as String? ?? '';
      if (mounted) {
        setState(() {
          if (msg == 'loading-library') {
            _loadingSubText = 'Loading AI library...';
          } else if (msg == 'loading-models') {
            _loadingSubText = 'Downloading face models...';
          } else if (msg == 'opening-camera') {
            _loadingSubText = 'Opening camera...';
          }
        });
      }
    } else if (type == 'result') {
      // Guard: ignore duplicate results if auth is already running
      if (_authInProgress || _step == _FaceStep.verifying || _step == _FaceStep.success || _step == _FaceStep.failed) {
        _addDebug('⚠️ Ignoring duplicate result (auth in progress or terminal state)');
        return;
      }

      final vector = List<double>.from(
        (data['vector'] as List).map((e) => (e as num).toDouble()),
      );
      _addDebug('Vector received: ${vector.length} dimensions');

      // Decode face snapshot if provided
      Uint8List? faceBytes;
      final snapshot = data['snapshot'] as String?;
      if (snapshot != null && snapshot.startsWith('data:image')) {
        final base64Data = snapshot.split(',').last;
        faceBytes = base64Decode(base64Data);
        _addDebug('Face snapshot: ${faceBytes.length} bytes');
      }

      setState(() {
        _step = _FaceStep.verifying;
        _capturedFaceBytes = faceBytes;
        _vectorPreview = vector.sublist(0, min(20, vector.length));
      });

      _authenticateWithVector(vector);
    } else if (type == 'error') {
      _addDebug('❌ JS error: ${data['message']}');
    }
  }

  Future<void> _authenticateWithVector(List<double> vector) async {
    // Prevent concurrent auth calls
    if (_authInProgress) {
      _addDebug('⚠️ Auth already in progress, skipping');
      return;
    }
    _authInProgress = true;
    _attemptCount++;
    _addDebug('Auth attempt $_attemptCount/$_maxAttempts');

    try {
      final result = await ref.read(authControllerProvider.notifier).loginWithFace(vector);
      if (!mounted) return;

      final conf = (result.confidence ?? 0.85) * 100;
      _addDebug('✅ Auth SUCCESS — confidence: ${conf.toStringAsFixed(1)}%');
      setState(() {
        _confidence = conf;
        _step = _FaceStep.success;
      });

      _confidenceCtrl.forward(from: 0.0);

      await Future<void>.delayed(const Duration(milliseconds: 1500));
      if (mounted) context.go('/dashboard');
    } catch (e) {
      _addDebug('❌ Auth FAILED: $e');
      if (!mounted) return;

      if (_attemptCount >= _maxAttempts) {
        setState(() {
          _step = _FaceStep.failed;
          _failReason = 'Could not verify your identity.\nPlease use password or OTP to login.';
        });
      } else {
        // Brief delay before retry to avoid hammering the server
        await Future<void>.delayed(const Duration(seconds: 2));
        if (!mounted) return;
        setState(() {
          _step = _FaceStep.scanning;
          _capturedFaceBytes = null;
          _vectorPreview = [];
          _failReason = '';
        });
        _webCtrl?.evaluateJavascript(source: 'retryCapture()');
      }
    } finally {
      _authInProgress = false;
    }
  }

  // ═══════════════════════════════════════════════════════════════
  // BUILD
  // ═══════════════════════════════════════════════════════════════

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Color(0xFF1a1a2e), size: 20),
          onPressed: () => Navigator.of(context).pop(),
        ),
        actions: [
          // Debug toggle — refresh logs when opening
          IconButton(
            icon: Icon(
              _showDebug ? Icons.bug_report : Icons.bug_report_outlined,
              color: _showDebug ? const Color(0xFF3b82f6) : const Color(0xFFcbd5e1),
              size: 20,
            ),
            onPressed: () => setState(() => _showDebug = !_showDebug),
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            const SizedBox(height: 8),

            // ── Title ──────────────────────────────────────────
            const Text(
              'Face Recognition',
              style: TextStyle(fontSize: 26, fontWeight: FontWeight.w700, color: Color(0xFF1a1a2e)),
            ),
            const SizedBox(height: 6),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 32),
              child: Text(
                _statusText,
                style: TextStyle(
                  fontSize: 14,
                  color: _step == _FaceStep.failed ? const Color(0xFFdc2626) : const Color(0xFF6b7280),
                  height: 1.4,
                ),
                textAlign: TextAlign.center,
              ),
            ),

            const SizedBox(height: 24),

            // ── Debug log panel ────────────────────────────────
            if (_showDebug) _buildDebugPanel(),

            // ── Camera / Captured face ─────────────────────────
            Expanded(
              child: Center(
                child: (_step == _FaceStep.success || (_step == _FaceStep.verifying && _capturedFaceBytes != null))
                    ? _buildCapturedFaceView()
                    : _buildCameraView(),
              ),
            ),

            const SizedBox(height: 16),

            // ── Vector visualization ───────────────────────────
            if (_vectorPreview.isNotEmpty && (_step == _FaceStep.verifying || _step == _FaceStep.success))
              _buildVectorVisualization(),

            // ── Progress / Confidence ──────────────────────────
            _buildProgressSection(),

            const SizedBox(height: 16),

            // ── Buttons when failed ────────────────────────────
            if (_step == _FaceStep.failed) ...[
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 0, 24, 4),
                child: SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: OutlinedButton(
                    onPressed: _retryFaceScan,
                    style: OutlinedButton.styleFrom(
                      side: const BorderSide(color: Color(0xFF3b82f6)),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    ),
                    child: const Text('Retry Face Scan',
                      style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: Color(0xFF3b82f6)),
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 4, 24, 8),
                child: SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: ElevatedButton(
                    onPressed: () => Navigator.of(context).pop(),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF3b82f6),
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      elevation: 0,
                    ),
                    child: const Text('Use Password / OTP Instead',
                      style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
                    ),
                  ),
                ),
              ),
            ],

            const SizedBox(height: 12),
          ],
        ),
      ),
    );
  }

  void _retryFaceScan() {
    setState(() {
      _step = _FaceStep.loading;
      _failReason = '';
      _attemptCount = 0;
      _authInProgress = false;
      _loadingSubText = 'Reconnecting...';
    });
    _webCtrl?.reload();
    _startTimeout();
  }

  // ═══════════════════════════════════════════════════════════════
  // WIDGETS
  // ═══════════════════════════════════════════════════════════════

  /// Debug panel — shows diagnostic logs
  Widget _buildDebugPanel() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      padding: const EdgeInsets.all(10),
      constraints: const BoxConstraints(maxHeight: 160),
      decoration: BoxDecoration(
        color: const Color(0xFF1e293b),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.terminal_rounded, size: 14, color: Color(0xFF22c55e)),
              const SizedBox(width: 6),
              const Text('Debug Log', style: TextStyle(fontSize: 11, color: Color(0xFF94a3b8), fontWeight: FontWeight.w600)),
              const Spacer(),
              GestureDetector(
                onTap: () => setState(() => _debugLogs.clear()),
                child: const Text('Clear', style: TextStyle(fontSize: 10, color: Color(0xFF64748b))),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Expanded(
            child: ListView.builder(
              reverse: true,
              itemCount: _debugLogs.length,
              itemBuilder: (_, i) {
                final line = _debugLogs[_debugLogs.length - 1 - i];
                final isError = line.contains('❌') || line.contains('ERROR') || line.contains('TIMEOUT');
                final isSuccess = line.contains('✅') || line.contains('READY');
                return Padding(
                  padding: const EdgeInsets.only(bottom: 2),
                  child: Text(
                    line,
                    style: TextStyle(
                      fontSize: 10,
                      fontFamily: 'monospace',
                      color: isError ? const Color(0xFFef4444) : isSuccess ? const Color(0xFF22c55e) : const Color(0xFF94a3b8),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  /// Camera view: WebView is NEVER inside the AnimatedBuilder.
  /// The animated border is a separate layer in a Stack.
  Widget _buildCameraView() {
    return SizedBox(
      width: 240,
      height: 310,
      child: Stack(
        children: [
          // Layer 1: Animated border/glow (lightweight — only a decorated container)
          Positioned.fill(
            child: AnimatedBuilder(
              animation: _pulseCtrl,
              builder: (context, _) {
                final pulse = _pulseCtrl.value;
                final glowRadius = _step == _FaceStep.scanning ? 10.0 + (pulse * 14.0) : 0.0;
                final borderColor = _getBorderColor();

                return Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(120),
                    border: Border.all(color: borderColor, width: 3),
                    boxShadow: _step == _FaceStep.scanning
                        ? [BoxShadow(color: borderColor.withValues(alpha: 0.25), blurRadius: glowRadius, spreadRadius: 2)]
                        : null,
                  ),
                );
              },
            ),
          ),

          // Layer 2: WebView — built once in initState, NEVER rebuilt
          Positioned.fill(
            child: Padding(
              padding: const EdgeInsets.all(3), // account for border width
              child: ClipRRect(
                borderRadius: BorderRadius.circular(117),
                child: _webViewWidget,
              ),
            ),
          ),

          // Layer 3: Loading overlay (on top of WebView)
          if (_step == _FaceStep.loading)
            Positioned.fill(
              child: Padding(
                padding: const EdgeInsets.all(3),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(117),
                  child: Container(
                    color: const Color(0xFFF8FAFC),
                    child: Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.face_rounded, size: 64, color: Color(0xFFcbd5e1)),
                          const SizedBox(height: 12),
                          const SizedBox(width: 24, height: 24,
                            child: CircularProgressIndicator(strokeWidth: 2.5, color: Color(0xFF3b82f6)),
                          ),
                          const SizedBox(height: 10),
                          Text(
                            _loadingSubText,
                            style: const TextStyle(fontSize: 11, color: Color(0xFF94a3b8)),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  /// Captured face snapshot in oval with success/verifying border
  Widget _buildCapturedFaceView() {
    final borderColor = _step == _FaceStep.success ? const Color(0xFF22c55e) : const Color(0xFF3b82f6);
    final isSuccess = _step == _FaceStep.success;

    return Container(
      width: 240,
      height: 310,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(120),
        border: Border.all(color: borderColor, width: isSuccess ? 4 : 3),
        boxShadow: [
          BoxShadow(
            color: borderColor.withValues(alpha: isSuccess ? 0.35 : 0.2),
            blurRadius: isSuccess ? 24.0 : 12.0,
            spreadRadius: isSuccess ? 4 : 2,
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(116),
        child: _capturedFaceBytes != null
            ? Image.memory(
                _capturedFaceBytes!,
                fit: BoxFit.cover,
                width: 240,
                height: 310,
              )
            : Container(color: const Color(0xFFF8FAFC)),
      ),
    );
  }

  /// Compact vector bar visualization
  Widget _buildVectorVisualization() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(32, 0, 32, 12),
      child: Column(
        children: [
          Row(
            children: [
              Icon(Icons.data_array_rounded, size: 14, color: Colors.grey.shade500),
              const SizedBox(width: 6),
              Text(
                'Face Vector (128-d)',
                style: TextStyle(fontSize: 11, color: Colors.grey.shade500, fontWeight: FontWeight.w500),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: _step == _FaceStep.success
                      ? const Color(0xFF22c55e).withValues(alpha: 0.1)
                      : const Color(0xFF3b82f6).withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  _step == _FaceStep.success ? 'Matched' : 'Extracted',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                    color: _step == _FaceStep.success ? const Color(0xFF22c55e) : const Color(0xFF3b82f6),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          SizedBox(
            height: 32,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: List.generate(_vectorPreview.length, (i) {
                final normalized = ((_vectorPreview[i] + 0.5).clamp(0.0, 1.0));
                final barColor = _step == _FaceStep.success
                    ? Color.lerp(const Color(0xFF86efac), const Color(0xFF22c55e), normalized)!
                    : Color.lerp(const Color(0xFF93c5fd), const Color(0xFF3b82f6), normalized)!;

                return Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 1),
                    child: AnimatedContainer(
                      duration: Duration(milliseconds: 300 + i * 40),
                      curve: Curves.easeOutCubic,
                      height: 6 + normalized * 26,
                      decoration: BoxDecoration(
                        color: barColor,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                );
              }),
            ),
          ),
        ],
      ),
    );
  }

  Color _getBorderColor() {
    switch (_step) {
      case _FaceStep.loading:
        return const Color(0xFFe2e8f0);
      case _FaceStep.scanning:
        return const Color(0xFF3b82f6);
      case _FaceStep.verifying:
        return const Color(0xFF3b82f6);
      case _FaceStep.success:
        return const Color(0xFF22c55e);
      case _FaceStep.failed:
        return const Color(0xFFef4444);
    }
  }

  Widget _buildProgressSection() {
    if (_step == _FaceStep.failed) {
      return Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Column(
          children: [
            Container(
              width: 56, height: 56,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: const Color(0xFFfee2e2),
                border: Border.all(color: const Color(0xFFef4444), width: 2),
              ),
              child: const Icon(Icons.close_rounded, color: Color(0xFFef4444), size: 32),
            ),
            if (_attemptCount > 0) ...[
              const SizedBox(height: 8),
              Text(
                'Attempt $_attemptCount/$_maxAttempts',
                style: const TextStyle(fontSize: 12, color: Color(0xFFef4444), fontWeight: FontWeight.w500),
              ),
            ],
          ],
        ),
      );
    }

    if (_step == _FaceStep.success) {
      return AnimatedBuilder(
        animation: _confidenceCtrl,
        builder: (context, _) {
          final animatedConf = _confidenceCtrl.value * _confidence;
          return Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Column(
              children: [
                SizedBox(
                  width: 64, height: 64,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      SizedBox(
                        width: 64, height: 64,
                        child: CircularProgressIndicator(
                          value: animatedConf / 100,
                          strokeWidth: 4,
                          color: const Color(0xFF22c55e),
                          backgroundColor: const Color(0xFFe2e8f0),
                          strokeCap: StrokeCap.round,
                        ),
                      ),
                      Container(
                        width: 40, height: 40,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: const Color(0xFF22c55e),
                          boxShadow: [BoxShadow(color: const Color(0xFF22c55e).withValues(alpha: 0.3), blurRadius: 12)],
                        ),
                        child: const Icon(Icons.check_rounded, color: Colors.white, size: 24),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  '${animatedConf.toStringAsFixed(0)}% Confidence',
                  style: const TextStyle(fontSize: 15, color: Color(0xFF22c55e), fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 2),
                Text(
                  _getConfidenceLabel(animatedConf),
                  style: TextStyle(fontSize: 12, color: Colors.grey.shade500),
                ),
              ],
            ),
          );
        },
      );
    }

    // Loading / Scanning / Verifying
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Column(
        children: [
          SizedBox(
            width: 56, height: 56,
            child: Stack(
              alignment: Alignment.center,
              children: [
                const SizedBox(
                  width: 56, height: 56,
                  child: CircularProgressIndicator(
                    strokeWidth: 3,
                    color: Color(0xFF3b82f6),
                    backgroundColor: Color(0xFFe2e8f0),
                    strokeCap: StrokeCap.round,
                  ),
                ),
                Icon(
                  _step == _FaceStep.loading
                      ? Icons.hourglass_top_rounded
                      : _step == _FaceStep.verifying
                          ? Icons.psychology_rounded
                          : Icons.face_retouching_natural_rounded,
                  size: 24,
                  color: const Color(0xFF3b82f6),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Text(
            _step == _FaceStep.loading
                ? _loadingSubText
                : _step == _FaceStep.scanning
                    ? 'Detecting face...'
                    : 'Verifying identity...',
            style: const TextStyle(fontSize: 13, color: Color(0xFF9ca3af), fontWeight: FontWeight.w500),
          ),
          if (_attemptCount > 0 && _step == _FaceStep.scanning)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                'Attempt ${_attemptCount + 1}/$_maxAttempts',
                style: TextStyle(fontSize: 11, color: Colors.grey.shade400),
              ),
            ),
        ],
      ),
    );
  }

  String _getConfidenceLabel(double conf) {
    if (conf >= 95) return 'Excellent match';
    if (conf >= 85) return 'Strong match';
    if (conf >= 70) return 'Good match';
    return 'Acceptable match';
  }
}
