import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:school_erp_parent_app/features/dashboard/presentation/dashboard_controller.dart';
import 'package:school_erp_parent_app/shared/widgets/main_scaffold.dart';
import 'package:school_erp_parent_app/shared/widgets/error_state_widget.dart';
import 'package:school_erp_parent_app/shared/widgets/empty_state_widget.dart';
import 'package:school_erp_parent_app/shared/widgets/app_skeletons.dart';
import '../data/exam_repository.dart';
import 'exam_controller.dart';

import '../../../core/config/app_theme.dart';

class ExamListScreen extends ConsumerStatefulWidget {
  const ExamListScreen({super.key});

  @override
  ConsumerState<ExamListScreen> createState() => _ExamListScreenState();
}

class _ExamListScreenState extends ConsumerState<ExamListScreen> {
  String _searchQuery = '';

  @override
  Widget build(BuildContext context) {
    final examState = ref.watch(examControllerProvider);
    final textTheme = Theme.of(context).textTheme;

    return MainScaffold(
      title: 'Exams & Reports',
      body: examState.when(
        loading: () => const AppListSkeleton(),
        error: (err, stack) => ErrorStateWidget(
          error: err,
          onRetry: () => ref.refresh(examControllerProvider.future),
        ),
        data: (exams) {
          if (exams.isEmpty) {
            return const EmptyStateWidget(
              title: 'No Exams Scheduled',
              message: 'Academic exam schedules and reports will appear here once released.',
              icon: Icons.assignment_outlined,
            );
          }

          final filteredExams = _searchQuery.isEmpty
              ? exams
              : exams
                  .where((exam) =>
                      exam['name'].toString().toLowerCase().contains(_searchQuery.toLowerCase()))
                  .toList();

          return RefreshIndicator(
            onRefresh: () => ref.refresh(examControllerProvider.future),
            child: Column(
              children: [
                // Bootstrap-style Search Bar
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                  child: TextField(
                    onChanged: (value) => setState(() => _searchQuery = value),
                    decoration: InputDecoration(
                      hintText: 'Search exams...',
                      prefixIcon: const Icon(Icons.search, color: AppColors.textHint, size: 20),
                      suffixIcon: _searchQuery.isNotEmpty
                          ? IconButton(
                              icon: const Icon(Icons.clear, size: 18),
                              onPressed: () {
                                setState(() => _searchQuery = '');
                                FocusScope.of(context).unfocus();
                              },
                            )
                          : null,
                      filled: true,
                      fillColor: AppColors.surface,
                      contentPadding: const EdgeInsets.symmetric(vertical: 0, horizontal: 16),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: const BorderSide(color: AppColors.border),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: const BorderSide(color: AppColors.border),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: BorderSide(color: AppColors.primary, width: 1.5),
                      ),
                    ),
                  ),
                ),
                Expanded(
                  child: filteredExams.isEmpty
                      ? const Center(child: Text('No matching exams found.'))
                      : ListView.builder(
                          padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                          itemCount: filteredExams.length,
                          itemBuilder: (context, index) {
                            final exam = filteredExams[index];
                            final reportCard = exam['report_card'];
                            final uploadedMarksheet = exam['uploaded_marksheet'];
                            // Admit-card gate: null/true => available (back-compat),
                            // false => locked with a reason to show on tap.
                            final admitAvailable = exam['admit_card_available'] != false;
                            final admitReason = exam['admit_card_reason'] as String?;

                            return Card(
                              elevation: 2,
                              color: AppColors.surface,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                                side: const BorderSide(color: AppColors.border, width: 0.5),
                              ),
                              margin: const EdgeInsets.only(bottom: 12),
                              child: Padding(
                                padding: const EdgeInsets.all(16.0),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      exam['name'],
                                      style: textTheme.titleMedium?.copyWith(
                                        fontWeight: FontWeight.w700,
                                        color: AppColors.textPrimary,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      '${exam['start_date']} to ${exam['end_date']}',
                                      style: textTheme.bodySmall?.copyWith(color: AppColors.textSecondary),
                                    ),
                                    const Divider(height: 24, color: AppColors.border),
                                    Wrap(
                                      spacing: 8,
                                      runSpacing: 8,
                                      children: [
                                        if (exam['has_schedule'] == true)
                                          admitAvailable
                                              ? ActionChip(
                                                  backgroundColor: AppColors.primary.withAlpha(20),
                                                  side: BorderSide(color: AppColors.primary.withAlpha(50)),
                                                  avatar: Icon(Icons.calendar_today, size: 16, color: AppColors.primary),
                                                  label: const Text('Admit Card'),
                                                  labelStyle: TextStyle(color: AppColors.primary, fontWeight: FontWeight.w600, fontSize: 13),
                                                  onPressed: () => context.go('/dashboard/exams/admit-card/${exam['id']}'),
                                                )
                                              : ActionChip(
                                                  backgroundColor: Colors.grey.withAlpha(25),
                                                  side: BorderSide(color: Colors.grey.withAlpha(60)),
                                                  avatar: Icon(Icons.lock_clock_rounded, size: 16, color: Colors.grey.shade600),
                                                  label: const Text('Admit Card'),
                                                  labelStyle: TextStyle(color: Colors.grey.shade600, fontWeight: FontWeight.w600, fontSize: 13),
                                                  onPressed: () => _showAdmitCardLocked(context, admitReason),
                                                ),
                                        if (reportCard != null)
                                          ActionChip(
                                            backgroundColor: AppColors.secondary.withAlpha(20),
                                            side: BorderSide(color: AppColors.secondary.withAlpha(50)),
                                            avatar: Icon(Icons.description, size: 16, color: AppColors.secondary),
                                            label: Text(reportCard['title']),
                                            labelStyle: TextStyle(color: AppColors.secondary, fontWeight: FontWeight.w600, fontSize: 13),
                                            onPressed: () => context.go('/dashboard/exams/report-card/${reportCard['id']}'),
                                          ),
                                        if (uploadedMarksheet != null)
                                          ActionChip(
                                            backgroundColor: AppColors.tertiary.withAlpha(20),
                                            side: BorderSide(color: AppColors.tertiary.withAlpha(50)),
                                            avatar: Icon(Icons.cloud_upload, size: 16, color: AppColors.tertiary),
                                            label: Text(uploadedMarksheet['title']),
                                            labelStyle: TextStyle(color: AppColors.tertiary, fontWeight: FontWeight.w600, fontSize: 13),
                                            onPressed: () async {
                                              final studentId = ref.read(dashboardControllerProvider).value?.selectedChild?['id'];
                                              if (studentId != null) {
                                                try {
                                                  final response = await ExamRepository().getUploadedMarksheetUrl(
                                                    marksheetId: uploadedMarksheet['id'],
                                                  );
                                                  if (context.mounted) {
                                                    context.push('/dashboard/content-viewer', extra: {
                                                      'title': uploadedMarksheet['title'],
                                                      'content': response['file_url'],
                                                      'type': 'file',
                                                    });
                                                  }
                                                } catch (e) {
                                                  if (context.mounted) {
                                                    ScaffoldMessenger.of(context).showSnackBar(
                                                      SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
                                                    );
                                                  }
                                                }
                                              }
                                            },
                                          ),
                                      ],
                                    )
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  /// Explain why the admit card is locked (release window, fee dues, hold…)
  /// using the reason the backend's gate returned, and point the parent to the
  /// school office.
  void _showAdmitCardLocked(BuildContext context, String? reason) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        icon: Icon(Icons.lock_clock_rounded, color: Colors.grey.shade700, size: 40),
        title: const Text('Admit Card Not Available Yet'),
        content: Text(
          reason ?? 'This admit card isn\'t available right now. Please contact the school office.',
          textAlign: TextAlign.center,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }
}