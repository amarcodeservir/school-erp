// lib/features/lesson_planner/presentation/lesson_plan_list_screen.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:school_erp_parent_app/shared/widgets/main_scaffold.dart';
import 'package:school_erp_parent_app/shared/widgets/error_state_widget.dart';
import 'package:school_erp_parent_app/shared/widgets/empty_state_widget.dart';
import 'package:school_erp_parent_app/shared/widgets/app_skeletons.dart';
import '../data/models/lesson_plan.dart';
import 'lesson_plan_providers.dart';
import 'coverage_bar.dart';

class LessonPlanListScreen extends ConsumerWidget {
  const LessonPlanListScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(lessonPlansProvider);

    return MainScaffold(
      title: 'Lesson Planner',
      body: state.when(
        loading: () => const AppListSkeleton(),
        error: (err, _) => ErrorStateWidget(
          error: err,
          onRetry: () => ref.refresh(lessonPlansProvider.future),
        ),
        data: (plans) {
          if (plans.isEmpty) {
            return const EmptyStateWidget(
              title: 'NO LESSON PLANS',
              message: 'Approved lesson plans for your class will appear here.',
              icon: Icons.menu_book_outlined,
            );
          }
          return RefreshIndicator(
            onRefresh: () => ref.refresh(lessonPlansProvider.future),
            child: ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: plans.length,
              separatorBuilder: (_, __) => const SizedBox(height: 12),
              itemBuilder: (context, i) => _LessonPlanCard(plan: plans[i]),
            ),
          );
        },
      ),
    );
  }
}

class _LessonPlanCard extends StatelessWidget {
  final LessonPlanItem plan;
  const _LessonPlanCard({required this.plan});

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).primaryColor;

    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: () => context.push('/dashboard/lesson-plans/detail', extra: plan),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.grey.shade200, width: 1.5),
        ),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  CircleAvatar(
                    backgroundColor: primary.withAlpha((0.1 * 255).round()),
                    radius: 18,
                    child: Icon(Icons.menu_book_rounded, color: primary, size: 18),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          plan.subjectName ?? 'Subject',
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 15,
                            color: Color(0xFF1E293B),
                          ),
                        ),
                        if (plan.title != null && plan.title!.isNotEmpty)
                          Text(
                            plan.title!,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 12, color: Color(0xFF64748B)),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              if (plan.weekLabel.isNotEmpty)
                Row(
                  children: [
                    const Icon(Icons.date_range_rounded, size: 15, color: Color(0xFF94A3B8)),
                    const SizedBox(width: 6),
                    Text(
                      plan.weekLabel,
                      style: const TextStyle(fontSize: 12, color: Color(0xFF64748B)),
                    ),
                  ],
                ),
              const SizedBox(height: 12),
              CoverageBar(coverage: plan.coverage),
            ],
          ),
        ),
      ),
    );
  }
}
