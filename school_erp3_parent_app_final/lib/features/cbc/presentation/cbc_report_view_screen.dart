import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../dashboard/presentation/dashboard_controller.dart';
import '../../../shared/presentation/pdf_viewer_screen.dart';
import '../data/cbc_repository.dart';

class CbcReportViewScreen extends ConsumerWidget {
  const CbcReportViewScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final studentId = ref.watch(dashboardControllerProvider).value?.selectedChild?['id'];

    if (studentId == null) {
      return const Scaffold(body: Center(child: Text('No student selected.')));
    }

    return PdfViewerScreen(
      title: 'CBC Report Card',
      fileName: 'cbc-report.pdf',
      loader: () => ref.read(cbcRepositoryProvider).downloadReportCardPdf(
        studentId: studentId as int,
      ),
    );
  }
}
