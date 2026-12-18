// lib/features/exams/presentation/admit_card_screen.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:school_erp_parent_app/features/dashboard/presentation/dashboard_controller.dart';
import 'package:school_erp_parent_app/shared/presentation/pdf_viewer_screen.dart';
import '../data/exam_repository.dart';

/// Admit card is now rendered as a PDF on the backend and simply previewed
/// here, so the layout is a proper A4 document on every device — no more
/// on-device widget-to-image capture.
class AdmitCardScreen extends ConsumerWidget {
  final int examId;
  const AdmitCardScreen({super.key, required this.examId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final studentId = ref.watch(dashboardControllerProvider).value?.selectedChild?['id'];

    if (studentId == null) {
      return const Scaffold(body: Center(child: Text('No student selected.')));
    }

    return PdfViewerScreen(
      title: 'Admit Card',
      fileName: 'admit-card-$examId.pdf',
      loader: () => ExamRepository().downloadAdmitCardPdf(
        studentId: studentId as int,
        examId: examId,
      ),
    );
  }
}
