import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:school_erp_parent_app/shared/widgets/main_scaffold.dart';
import 'package:school_erp_parent_app/shared/widgets/error_state_widget.dart';
import 'package:school_erp_parent_app/shared/widgets/app_skeletons.dart';
import 'package:school_erp_parent_app/core/config/app_theme.dart';
import 'syllabus_controller.dart';
import 'package:school_erp_parent_app/features/study_center/data/models/syllabus_topic.dart';

class SyllabusScreen extends ConsumerWidget {
  const SyllabusScreen({super.key});

  IconData _getSubjectIcon(String subjectName) {
    final lower = subjectName.toLowerCase();
    if (lower.contains('math')) return Icons.functions;
    if (lower.contains('science')) return Icons.science;
    if (lower.contains('english')) return Icons.menu_book;
    if (lower.contains('history')) return Icons.public;
    if (lower.contains('art')) return Icons.palette;
    if (lower.contains('computer') || lower.contains('it')) return Icons.computer;
    if (lower.contains('language') || lower.contains('hindi')) return Icons.translate;
    if (lower.contains('geography')) return Icons.map;
    return Icons.subject_rounded;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final stateAsync = ref.watch(syllabusControllerProvider);

    return MainScaffold(
      title: 'Syllabus & Units',
      body: stateAsync.when(
        loading: () => const AppListSkeleton(),
        error: (err, stack) => ErrorStateWidget(
          error: err,
          onRetry: () => ref.refresh(syllabusControllerProvider.future),
        ),
        data: (state) {
          if (state.groupedTopics.isEmpty) {
            return const Center(child: Text('No Syllabus found.'));
          }

          final subjects = state.groupedTopics.keys.toList();
          final selectedSubject = state.selectedSubject ?? subjects.first;
          final topics = state.groupedTopics[selectedSubject] ?? [];

          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 16),
              // Subjects Header
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Text(
                  'YOUR SUBJECTS',
                  style: Theme.of(context).textTheme.labelLarge?.copyWith(
                        color: AppColors.textSecondary,
                        letterSpacing: 1.2,
                        fontWeight: FontWeight.w700,
                      ),
                ),
              ),
              const SizedBox(height: 12),
              
              // Subjects Horizontal List
              SizedBox(
                height: 100,
                child: ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  scrollDirection: Axis.horizontal,
                  itemCount: subjects.length,
                  itemBuilder: (context, index) {
                    final subject = subjects[index];
                    final isSelected = subject == selectedSubject;
                    
                    return GestureDetector(
                      onTap: () {
                        ref.read(syllabusControllerProvider.notifier).selectSubject(subject);
                      },
                      child: Container(
                        margin: const EdgeInsets.symmetric(horizontal: 8),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 60,
                              height: 60,
                              decoration: BoxDecoration(
                                color: isSelected ? AppColors.primary : Colors.white,
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(
                                  color: isSelected ? AppColors.primary : Colors.grey.shade300,
                                  width: 1.5,
                                ),
                                boxShadow: isSelected
                                    ? [
                                        BoxShadow(
                                          color: AppColors.primary.withOpacity(0.3),
                                          blurRadius: 8,
                                          offset: const Offset(0, 4),
                                        )
                                      ]
                                    : [],
                              ),
                              child: Icon(
                                _getSubjectIcon(subject),
                                color: isSelected ? Colors.white : AppColors.textSecondary,
                                size: 28,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              subject,
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                                color: isSelected ? AppColors.textPrimary : AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
              
              const SizedBox(height: 8),
              const Divider(thickness: 1, height: 32),
              
              // Topics Accordion List
              Expanded(
                child: ListView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                  itemCount: topics.length,
                  itemBuilder: (context, index) {
                    final topic = topics[index];
                    return _SyllabusUnitCard(topic: topic, index: index);
                  },
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _SyllabusUnitCard extends StatelessWidget {
  final SyllabusTopic topic;
  final int index;

  const _SyllabusUnitCard({required this.topic, required this.index});

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 16),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: Colors.grey.shade300, width: 1),
      ),
      clipBehavior: Clip.antiAlias,
      child: ExpansionTile(
        tilePadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        iconColor: AppColors.primary,
        collapsedIconColor: Colors.grey.shade600,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'UNIT ${index + 1}',
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.bold,
                color: AppColors.primary,
                letterSpacing: 1.2,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              topic.title,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: AppColors.textPrimary,
              ),
            ),
          ],
        ),
        children: [
          const Divider(height: 1, thickness: 1),
          if (topic.description != null && topic.description!.isNotEmpty)
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: Text(
                topic.description!,
                style: TextStyle(color: Colors.grey.shade700, fontSize: 13),
              ),
            ),
          
          if (topic.children.isNotEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Column(
                children: topic.children.map((child) {
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(Icons.check_circle, color: Colors.green, size: 20),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            child.title,
                            style: TextStyle(
                              fontSize: 14,
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                }).toList(),
              ),
            ),
          
          if (topic.materials.isNotEmpty)
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: () {
                    // Ideally open the materials in study center or content viewer
                    // For now, it's just visually completing the UI.
                  },
                  icon: const Icon(Icons.library_books),
                  label: const Text('View Materials'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
