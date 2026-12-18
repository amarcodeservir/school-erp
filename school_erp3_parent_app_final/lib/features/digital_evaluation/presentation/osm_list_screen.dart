// lib/features/digital_evaluation/presentation/osm_list_screen.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:school_erp_parent_app/shared/widgets/main_scaffold.dart';
import 'package:school_erp_parent_app/shared/widgets/error_state_widget.dart';
import 'package:school_erp_parent_app/shared/widgets/empty_state_widget.dart';
import 'package:school_erp_parent_app/shared/presentation/pdf_viewer_screen.dart';
import 'package:school_erp_parent_app/shared/widgets/app_skeletons.dart';
import '../data/models/osm_sheet.dart';
import 'osm_providers.dart';

class OsmListScreen extends ConsumerWidget {
  const OsmListScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(osmSheetsProvider);

    return MainScaffold(
      title: 'Evaluated Answer Sheets',
      body: state.when(
        loading: () => const AppListSkeleton(),
        error: (err, _) => ErrorStateWidget(
          error: err,
          onRetry: () => ref.refresh(osmSheetsProvider.future),
        ),
        data: (sheets) {
          if (sheets.isEmpty) {
            return const EmptyStateWidget(
              title: 'NO EVALUATED SHEETS',
              message: 'Digitally evaluated answer sheets will appear here once published.',
              icon: Icons.fact_check_outlined,
            );
          }
          return RefreshIndicator(
            onRefresh: () => ref.refresh(osmSheetsProvider.future),
            child: ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: sheets.length,
              separatorBuilder: (_, __) => const SizedBox(height: 12),
              itemBuilder: (context, i) => _OsmCard(sheet: sheets[i]),
            ),
          );
        },
      ),
    );
  }
}

class _OsmCard extends ConsumerWidget {
  final OsmSheetListItem sheet;
  const _OsmCard({required this.sheet});

  void _open(BuildContext context, WidgetRef ref) {
    final studentId = ref.read(osmActiveStudentIdProvider);
    final repo = ref.read(osmRepositoryProvider);
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => PdfViewerScreen(
          title: sheet.subjectName ?? 'Evaluated Copy',
          fileName: 'evaluated_${sheet.id}.pdf',
          loader: () => repo.downloadEvaluatedPdf(
            studentId: studentId,
            sheetId: sheet.id,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final primary = Theme.of(context).primaryColor;
    final score = sheet.scoreLabel;

    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: () => _open(context, ref),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.grey.shade200, width: 1.5),
        ),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              CircleAvatar(
                backgroundColor: primary.withAlpha((0.1 * 255).round()),
                radius: 22,
                child: Icon(Icons.picture_as_pdf_rounded, color: primary, size: 22),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      sheet.subjectName ?? sheet.title,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                        color: Color(0xFF1E293B),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      sheet.title,
                      style: const TextStyle(fontSize: 12, color: Color(0xFF64748B)),
                    ),
                    if (sheet.evaluatedAt != null) ...[
                      const SizedBox(height: 4),
                      Text(
                        'Evaluated: ${sheet.evaluatedAt}',
                        style: const TextStyle(fontSize: 11, color: Color(0xFF94A3B8)),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  if (score != null)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: const Color(0xFFD1FAE5),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        score,
                        style: const TextStyle(
                          color: Color(0xFF059669),
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  const SizedBox(height: 8),
                  const Icon(Icons.download_rounded, size: 18, color: Color(0xFF94A3B8)),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
