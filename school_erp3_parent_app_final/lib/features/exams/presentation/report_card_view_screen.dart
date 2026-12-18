// lib/features/exams/presentation/report_card_view_screen.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:school_erp_parent_app/features/dashboard/presentation/dashboard_controller.dart';
import 'package:school_erp_parent_app/shared/presentation/pdf_viewer_screen.dart';
import '../data/exam_repository.dart';

/// Report card / marksheet is now rendered as a PDF on the backend (the same
/// MarkSheetService HTML the web portal uses) and previewed here, replacing the
/// old in-app WebView render.
class ReportCardViewScreen extends ConsumerWidget {
  final int setupId;
  const ReportCardViewScreen({super.key, required this.setupId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final studentId = ref.watch(dashboardControllerProvider).value?.selectedChild?['id'];

    if (studentId == null) {
      return const Scaffold(body: Center(child: Text('No student selected.')));
    }

    return PdfViewerScreen(
      title: 'Report Card',
      fileName: 'report-card-$setupId.pdf',
      loader: () => ExamRepository().downloadReportCardPdf(
        studentId: studentId as int,
        setupId: setupId,
      ),
    );
  }
}
