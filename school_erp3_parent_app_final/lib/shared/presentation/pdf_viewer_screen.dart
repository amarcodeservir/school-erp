// lib/shared/presentation/pdf_viewer_screen.dart
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:printing/printing.dart';
import 'package:syncfusion_flutter_pdfviewer/pdfviewer.dart';
import '../../core/error/error_handler.dart';
import '../widgets/error_state_widget.dart';

/// Generic viewer for a PDF that is rendered on the SERVER and downloaded as
/// bytes. Use this instead of rebuilding documents (admit cards, report cards,
/// evaluated answer sheets) on-device — the server owns the layout, the app
/// just shows and shares the finished file.
///
/// [loader] should return the raw PDF bytes (typically a Dio call with
/// `responseType: ResponseType.bytes`). Any failure is normalized via
/// [ErrorHandler] and shown with a retry button.
class PdfViewerScreen extends StatefulWidget {
  final String title;
  final String fileName;
  final Future<Uint8List> Function() loader;

  const PdfViewerScreen({
    super.key,
    required this.title,
    required this.fileName,
    required this.loader,
  });

  @override
  State<PdfViewerScreen> createState() => _PdfViewerScreenState();
}

class _PdfViewerScreenState extends State<PdfViewerScreen> {
  late Future<Uint8List> _future;

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  Future<Uint8List> _load() async {
    try {
      return await widget.loader();
    } catch (error, stackTrace) {
      // Normalize so the FutureBuilder error branch gets a typed AppException.
      throw ErrorHandler.handle(error, stackTrace);
    }
  }

  void _retry() => setState(() => _future = _load());

  Future<void> _share(Uint8List bytes) async {
    await Printing.sharePdf(bytes: bytes, filename: widget.fileName);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.title),
        actions: [
          FutureBuilder<Uint8List>(
            future: _future,
            builder: (context, snapshot) {
              if (!snapshot.hasData) return const SizedBox.shrink();
              return IconButton(
                tooltip: 'Share / Save',
                icon: const Icon(Icons.ios_share_rounded),
                onPressed: () => _share(snapshot.data!),
              );
            },
          ),
        ],
      ),
      body: FutureBuilder<Uint8List>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return Center(
              child: CircularProgressIndicator(color: Theme.of(context).primaryColor),
            );
          }
          if (snapshot.hasError) {
            return ErrorStateWidget(error: snapshot.error, onRetry: _retry);
          }
          return SfPdfViewer.memory(snapshot.data!);
        },
      ),
    );
  }
}
