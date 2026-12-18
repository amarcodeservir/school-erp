// lib/features/study_center/presentation/study_center_screen.dart
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:school_erp_parent_app/shared/widgets/main_scaffold.dart';
import 'package:school_erp_parent_app/shared/widgets/error_state_widget.dart';
import 'package:school_erp_parent_app/shared/widgets/empty_state_widget.dart';
import 'package:school_erp_parent_app/shared/widgets/app_skeletons.dart';
import 'package:school_erp_parent_app/features/study_center/data/models/study_material.dart';
import 'package:school_erp_parent_app/features/study_center/data/models/syllabus_topic.dart';
import 'study_center_controller.dart';

// =============================================================================
// Subject visual helpers — a stable colour + icon per subject name.
// =============================================================================
const List<Color> _subjectPalette = [
  Color(0xFF2563EB), // blue
  Color(0xFF059669), // green
  Color(0xFFD97706), // amber
  Color(0xFF7C3AED), // violet
  Color(0xFFDC2626), // red
  Color(0xFF0891B2), // cyan
  Color(0xFFDB2777), // pink
  Color(0xFF65A30D), // lime
];

Color _subjectColor(String subject) =>
    _subjectPalette[subject.hashCode.abs() % _subjectPalette.length];

IconData _subjectIcon(String subject) {
  final n = subject.toLowerCase();
  if (n.contains('math')) return Icons.calculate_rounded;
  if (n.contains('eng') || n.contains('language') || n.contains('literat')) {
    return Icons.menu_book_rounded;
  }
  if (n.contains('phys')) return Icons.bolt_rounded;
  if (n.contains('chem')) return Icons.biotech_rounded;
  if (n.contains('bio')) return Icons.eco_rounded;
  if (n.contains('sci')) return Icons.science_rounded;
  if (n.contains('hist')) return Icons.account_balance_rounded;
  if (n.contains('geo')) return Icons.public_rounded;
  if (n.contains('comp') || n.contains('ict')) return Icons.computer_rounded;
  if (n.contains('art')) return Icons.palette_rounded;
  if (n.contains('music')) return Icons.music_note_rounded;
  if (n.contains('sport') || n.contains('physical')) return Icons.sports_soccer_rounded;
  if (n.contains('hindi') || n.contains('sanskrit')) return Icons.translate_rounded;
  return Icons.school_rounded;
}

// =============================================================================
// Screen
// =============================================================================
class StudyCenterScreen extends ConsumerStatefulWidget {
  const StudyCenterScreen({super.key});

  @override
  ConsumerState<StudyCenterScreen> createState() => _StudyCenterScreenState();
}

class _StudyCenterScreenState extends ConsumerState<StudyCenterScreen> {
  String? _selectedSubject;
  Timer? _debounce;

  @override
  void dispose() {
    _debounce?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final studyCenterState = ref.watch(studyCenterControllerProvider);
    final controller = ref.read(studyCenterControllerProvider.notifier);

    return MainScaffold(
      title: 'Study Center',
      body: Column(
        children: [
          // Search bar
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: TextField(
              decoration: InputDecoration(
                hintText: 'Search for topic or material...',
                prefixIcon: const Icon(Icons.search, size: 22),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
                filled: true,
                fillColor: Colors.grey.shade100,
                contentPadding: const EdgeInsets.symmetric(vertical: 0),
              ),
              onChanged: (query) {
                _debounce?.cancel();
                _debounce = Timer(
                  const Duration(milliseconds: 400),
                  () => controller.updateSearchQuery(query),
                );
              },
            ),
          ),
          Expanded(
            child: studyCenterState.when(
              loading: () => const AppListSkeleton(),
              error: (err, stack) => ErrorStateWidget(
                error: err,
                onRetry: () => ref.refresh(studyCenterControllerProvider.future),
              ),
              data: (state) {
                if (state.syllabus.isEmpty && state.generalMaterials.isEmpty) {
                  return EmptyStateWidget(
                    title: state.searchQuery.isEmpty
                        ? 'Knowledge Center Empty'
                        : 'No Results Found',
                    message: state.searchQuery.isEmpty
                        ? 'Access your course syllabus and general study materials here.'
                        : 'We couldn\'t find anything matching "${state.searchQuery}".',
                    icon: state.searchQuery.isEmpty
                        ? Icons.menu_book_rounded
                        : Icons.search_off_rounded,
                  );
                }

                // When searching, results can span subjects → show a flat,
                // grouped list rather than the subject browser.
                if (state.searchQuery.isNotEmpty) {
                  return _SearchResults(state: state);
                }

                return _SubjectBrowser(
                  state: state,
                  selectedSubject: _selectedSubject,
                  onSelect: (s) => setState(() => _selectedSubject = s),
                  onRefresh: () =>
                      ref.refresh(studyCenterControllerProvider.future),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

// =============================================================================
// Subject browser: pill tabs + selected subject content
// =============================================================================
class _SubjectBrowser extends StatelessWidget {
  final StudyCenterState state;
  final String? selectedSubject;
  final ValueChanged<String> onSelect;
  final Future<void> Function() onRefresh;

  const _SubjectBrowser({
    required this.state,
    required this.selectedSubject,
    required this.onSelect,
    required this.onRefresh,
  });

  @override
  Widget build(BuildContext context) {
    final subjects = <String>{
      ...state.syllabus.map((t) => t.subjectName),
      ...state.generalMaterials.map((g) => g.subjectName),
    }.toList()
      ..sort();

    final selected =
        (selectedSubject != null && subjects.contains(selectedSubject))
            ? selectedSubject!
            : subjects.first;

    final topics =
        state.syllabus.where((t) => t.subjectName == selected).toList();
    final materials = state.generalMaterials
        .where((g) => g.subjectName == selected)
        .expand((g) => g.materials)
        .toList();
    final color = _subjectColor(selected);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Subject pill tabs
        SizedBox(
          height: 42,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 0),
            itemCount: subjects.length,
            separatorBuilder: (_, __) => const SizedBox(width: 10),
            itemBuilder: (context, index) {
              final subject = subjects[index];
              return _SubjectPill(
                subject: subject,
                selected: subject == selected,
                onTap: () => onSelect(subject),
              );
            },
          ),
        ),
        Expanded(
          child: RefreshIndicator(
            onRefresh: onRefresh,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
              children: [
                // Subject hero header
                Row(
                  children: [
                    Container(
                      width: 50,
                      height: 50,
                      decoration: BoxDecoration(
                        color: color.withAlpha(30),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Icon(_subjectIcon(selected), color: color, size: 26),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            selected,
                            style: const TextStyle(
                              fontSize: 19,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF1E293B),
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${topics.length} ${topics.length == 1 ? "topic" : "topics"}'
                            '${materials.isNotEmpty ? " • ${materials.length} ${materials.length == 1 ? "material" : "materials"}" : ""}',
                            style: TextStyle(
                              fontSize: 12.5,
                              color: Colors.grey.shade600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),

                // Syllabus topics
                if (topics.isNotEmpty) ...[
                  _SectionLabel(text: 'Syllabus Topics', color: color),
                  const SizedBox(height: 10),
                  ...topics.map((t) => SyllabusTopicWidget(topic: t)),
                ],

                // General study materials for this subject
                if (materials.isNotEmpty) ...[
                  const SizedBox(height: 18),
                  _SectionLabel(text: 'Study Materials', color: color),
                  const SizedBox(height: 10),
                  ...materials.map((m) => StudyMaterialTile(material: m)),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _SubjectPill extends StatelessWidget {
  final String subject;
  final bool selected;
  final VoidCallback onTap;

  const _SubjectPill({
    required this.subject,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final color = _subjectColor(subject);
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 16),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected ? color : Colors.white,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(
            color: selected ? color : Colors.grey.shade300,
          ),
        ),
        child: Row(
          children: [
            Icon(
              _subjectIcon(subject),
              size: 16,
              color: selected ? Colors.white : color,
            ),
            const SizedBox(width: 7),
            Text(
              subject,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: selected ? Colors.white : const Color(0xFF334155),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  final String text;
  final Color color;
  const _SectionLabel({required this.text, required this.color});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 4,
          height: 16,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        const SizedBox(width: 8),
        Text(
          text,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w700,
            color: Color(0xFF334155),
          ),
        ),
      ],
    );
  }
}

// =============================================================================
// Search results (flat, grouped, spans subjects)
// =============================================================================
class _SearchResults extends StatelessWidget {
  final StudyCenterState state;
  const _SearchResults({required this.state});

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      children: [
        if (state.syllabus.isNotEmpty) ...[
          const _SectionLabel(text: 'Syllabus', color: Color(0xFF2563EB)),
          const SizedBox(height: 10),
          ...state.syllabus
              .map((t) => SyllabusTopicWidget(topic: t, showSubject: true)),
        ],
        if (state.generalMaterials.isNotEmpty) ...[
          const SizedBox(height: 18),
          const _SectionLabel(
              text: 'Study Materials', color: Color(0xFF059669)),
          const SizedBox(height: 10),
          ...state.generalMaterials.expand(
            (g) => g.materials.map((m) => StudyMaterialTile(material: m)),
          ),
        ],
      ],
    );
  }
}

// =============================================================================
// Topic card
// =============================================================================
class SyllabusTopicWidget extends StatelessWidget {
  final SyllabusTopic topic;
  final bool showSubject;
  const SyllabusTopicWidget({
    super.key,
    required this.topic,
    this.showSubject = false,
  });

  @override
  Widget build(BuildContext context) {
    final color = _subjectColor(topic.subjectName);
    final hasExpandableContent =
        (topic.description != null && topic.description!.isNotEmpty) ||
            topic.materials.isNotEmpty ||
            topic.children.isNotEmpty;

    final decoration = BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: Colors.grey.shade200),
    );

    final leading = Container(
      width: 38,
      height: 38,
      decoration: BoxDecoration(
        color: color.withAlpha(28),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Icon(Icons.article_rounded, color: color, size: 20),
    );

    final titleWidget = Text(
      topic.title,
      style: const TextStyle(
        fontSize: 14.5,
        fontWeight: FontWeight.w600,
        color: Color(0xFF1E293B),
        height: 1.3,
      ),
    );

    final subtitleWidget = showSubject
        ? Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(
              topic.subjectName,
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
                color: color,
              ),
            ),
          )
        : null;

    if (!hasExpandableContent) {
      return Container(
        margin: const EdgeInsets.only(bottom: 10),
        decoration: decoration,
        child: ListTile(
          leading: leading,
          title: titleWidget,
          subtitle: subtitleWidget,
        ),
      );
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: decoration,
      clipBehavior: Clip.antiAlias,
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          shape: const RoundedRectangleBorder(),
          collapsedShape: const RoundedRectangleBorder(),
          tilePadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
          childrenPadding: const EdgeInsets.fromLTRB(14, 0, 14, 12),
          leading: leading,
          title: titleWidget,
          subtitle: subtitleWidget,
          children: [
            if (topic.description != null && topic.description!.isNotEmpty)
              Container(
                width: double.infinity,
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.grey.shade50,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  topic.description!,
                  style: TextStyle(
                    fontSize: 13,
                    height: 1.45,
                    color: Colors.grey.shade700,
                  ),
                ),
              ),
            ...topic.materials.map((m) => StudyMaterialTile(material: m)),
            ...topic.children.map((c) => SyllabusTopicWidget(topic: c)),
          ],
        ),
      ),
    );
  }
}

// =============================================================================
// Material tile
// =============================================================================
class StudyMaterialTile extends StatelessWidget {
  final StudyMaterial material;
  const StudyMaterialTile({super.key, required this.material});

  IconData _icon() {
    switch (material.type) {
      case 'file':
        return Icons.insert_drive_file_rounded;
      case 'link':
        return Icons.link_rounded;
      case 'text':
        return Icons.notes_rounded;
      default:
        return Icons.help_outline_rounded;
    }
  }

  Color _color() {
    switch (material.type) {
      case 'file':
        return const Color(0xFFDC2626);
      case 'link':
        return const Color(0xFF2563EB);
      case 'text':
        return const Color(0xFF059669);
      default:
        return Colors.grey;
    }
  }

  @override
  Widget build(BuildContext context) {
    final color = _color();
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: Colors.grey.shade50,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: ListTile(
        dense: true,
        leading: Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: color.withAlpha(28),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(_icon(), color: color, size: 19),
        ),
        title: Text(
          material.title,
          style: const TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w600,
            color: Color(0xFF1E293B),
          ),
        ),
        subtitle: Text(
          'Added ${material.createdAt.toLocal().toString().substring(0, 10)}',
          style: TextStyle(fontSize: 11.5, color: Colors.grey.shade500),
        ),
        trailing: material.type != 'text'
            ? Icon(Icons.open_in_new_rounded, size: 18, color: color)
            : null,
        onTap: () {
          if (material.type == 'text') {
            showDialog(
              context: context,
              builder: (context) => AlertDialog(
                title: Text(material.title),
                content: SingleChildScrollView(child: Text(material.content)),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('Close'),
                  ),
                ],
              ),
            );
          } else {
            context.push('/dashboard/content-viewer', extra: {
              'title': material.title,
              'content': material.content,
              'type': material.type,
            });
          }
        },
      ),
    );
  }
}
