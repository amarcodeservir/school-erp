import 'package:flutter/material.dart';
import 'package:school_erp_parent_app/core/error/app_exception.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/auth/face_api_webview.dart';
import '../data/auth_repository.dart';

class FaceEnrollmentScreen extends ConsumerStatefulWidget {
  const FaceEnrollmentScreen({super.key});

  @override
  ConsumerState<FaceEnrollmentScreen> createState() => _FaceEnrollmentScreenState();
}

class _FaceEnrollmentScreenState extends ConsumerState<FaceEnrollmentScreen> {
  FaceApiWebViewCtrl? _faceApiCtrl;
  bool _isProcessing = false;
  String _statusMessage = 'Initializing Secure Camera...';

  void _onFaceApiReady(FaceApiWebViewCtrl controller) {
    if (mounted) {
      setState(() {
        _faceApiCtrl = controller;
        _statusMessage = 'Align your face in the camera';
      });
    }
  }

  Future<void> _captureAndEnroll() async {
    if (_isProcessing) return;
    if (_faceApiCtrl == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Camera is still loading...')),
      );
      return;
    }

    setState(() {
      _isProcessing = true;
      _statusMessage = 'Analyzing face...';
    });

    try {
      setState(() {
        _statusMessage = 'Scanning face via Secure AI...';
      });

      // Extract 128D vector using identical face-api.js model from stream
      final faceVector = await _faceApiCtrl!.captureAndExtract().timeout(
        const Duration(seconds: 15),
        onTimeout: () => throw 'Face extraction timed out.',
      );

      if (faceVector.isEmpty) {
        throw 'Failed to extract face features.';
      }

      setState(() {
        _statusMessage = 'Saving enrollment...';
      });

      // Call API
      await AuthRepository().enrollFace(faceVector: faceVector);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Face enrollment successful!'), backgroundColor: Colors.green),
        );
        Navigator.of(context).pop(true); // Return true on success
      }
    } catch (e) {
      setState(() {
        _statusMessage = AppException.from(e).message;
        _isProcessing = false;
      });
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(AppException.from(e).message), backgroundColor: Colors.red),
        );
      }
    }
  }
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Enroll Face'),
      ),
      body: SafeArea(
        child: Column(
          children: [
            const SizedBox(height: 20),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Text(
                _statusMessage,
                style: const TextStyle(fontSize: 16),
                textAlign: TextAlign.center,
              ),
            ),
            const SizedBox(height: 40),
            Expanded(
              child: Center(
                child: Container(
                  width: 300,
                  height: 400,
                  decoration: BoxDecoration(
                    shape: BoxShape.rectangle,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: Theme.of(context).primaryColor, width: 4),
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(16),
                    child: FaceApiWebView(onReady: _onFaceApiReady),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 40),
            Padding(
              padding: const EdgeInsets.all(24.0),
              child: ElevatedButton.icon(
                onPressed: _isProcessing ? null : _captureAndEnroll,
                icon: _isProcessing
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.camera_alt),
                label: Text(_isProcessing ? 'Processing...' : 'Scan & Save'),
                style: ElevatedButton.styleFrom(
                  minimumSize: const Size.fromHeight(56),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
