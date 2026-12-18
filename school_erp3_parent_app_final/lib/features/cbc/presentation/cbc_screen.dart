import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/config/app_theme.dart';
import '../../../shared/widgets/main_scaffold.dart';
import '../../../shared/widgets/error_state_widget.dart';
import '../../../shared/widgets/app_skeletons.dart';
import 'cbc_controller.dart';
import '../data/models/cbc_assessment_record.dart';

class CbcScreen extends ConsumerWidget {
  const CbcScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(cbcControllerProvider);

    return MainScaffold(
      title: 'CBC Reports',
      body: state.when(
        data: (assessments) => _buildContent(context, assessments),
        loading: () => const AppListSkeleton(),
        error: (err, stack) => ErrorStateWidget(
          error: err,
          onRetry: () => ref.refresh(cbcControllerProvider.future),
        ),
      ),
    );
  }

  Widget _buildContent(BuildContext context, List<CbcAssessmentRecord> assessments) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Action Card for Downloading Report
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [AppColors.primaryLight, AppColors.primary],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: AppColors.primary.withAlpha(76),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.workspace_premium_outlined, color: AppColors.tertiary, size: 28),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'Official CBC Report Card',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  'Download the comprehensive competency-based curriculum report card for the current academic session.',
                  style: TextStyle(
                    color: Colors.white.withAlpha(230),
                    fontSize: 14,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: () => context.go('/dashboard/cbc/report-card'),
                    icon: Icon(Icons.download_rounded, color: AppColors.primaryDark),
                    label: Text(
                      'Download Report PDF',
                      style: TextStyle(
                        color: AppColors.primaryDark,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          
          const SizedBox(height: 24),
          
          const Text(
            'Recent Assessments',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: AppColors.textPrimary,
            ),
          ),
          
          const SizedBox(height: 12),
          
          if (assessments.isEmpty)
            Container(
              padding: const EdgeInsets.all(32),
              alignment: Alignment.center,
              child: const Text(
                'No recent CBC assessments found.',
                style: TextStyle(color: AppColors.textSecondary),
              ),
            )
          else
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: assessments.length,
              separatorBuilder: (context, index) => const SizedBox(height: 12),
              itemBuilder: (context, index) => _buildAssessmentCard(assessments[index]),
            ),
        ],
      ),
    );
  }

  Widget _buildAssessmentCard(CbcAssessmentRecord record) {
    // Determine color and text based on rating (1-4 standard CBC scale)
    Color ratingColor;
    String ratingText;
    
    switch (record.rating) {
      case 4:
        ratingColor = Colors.green;
        ratingText = 'Exceeding Expectation';
        break;
      case 3:
        ratingColor = Colors.blue;
        ratingText = 'Meeting Expectation';
        break;
      case 2:
        ratingColor = Colors.orange;
        ratingText = 'Approaching Expectation';
        break;
      case 1:
        ratingColor = Colors.red;
        ratingText = 'Below Expectation';
        break;
      default:
        ratingColor = Colors.grey;
        ratingText = 'Not Rated';
    }

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border, width: 0.5),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withAlpha(5),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      record.subjectName ?? 'Unknown Subject',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                        color: AppColors.primary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Strand: ${record.strandName ?? 'N/A'}',
                      style: const TextStyle(
                        fontSize: 13,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    Text(
                      'Sub-Strand: ${record.subStrandName ?? 'N/A'}',
                      style: const TextStyle(
                        fontSize: 13,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: ratingColor.withAlpha(25),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: ratingColor.withAlpha(76)),
                ),
                child: Column(
                  children: [
                    Text(
                      record.rating.toString(),
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: ratingColor,
                      ),
                    ),
                    Text(
                      'Rating',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                        color: ratingColor,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          
          const SizedBox(height: 12),
          const Divider(height: 1),
          const SizedBox(height: 12),
          
          Row(
            children: [
              Icon(Icons.assessment_outlined, size: 16, color: ratingColor),
              const SizedBox(width: 6),
              Text(
                ratingText,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: ratingColor,
                ),
              ),
              const Spacer(),
              if (record.assessedAt != null)
                Text(
                  record.assessedAt!.split(' ')[0],
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textHint,
                  ),
                ),
            ],
          ),
          
          if (record.teacherComment != null && record.teacherComment!.isNotEmpty) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppColors.surfaceVariant,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.format_quote_rounded, size: 16, color: AppColors.textHint),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      record.teacherComment!,
                      style: const TextStyle(
                        fontSize: 13,
                        fontStyle: FontStyle.italic,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}
