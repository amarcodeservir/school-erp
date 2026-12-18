// lib/features/lesson_planner/presentation/lesson_plan_detail_screen.dart
import 'package:flutter/material.dart';
import 'package:school_erp_parent_app/shared/widgets/main_scaffold.dart';
import '../data/models/lesson_plan.dart';
import 'coverage_bar.dart';

class LessonPlanDetailScreen extends StatelessWidget {
  final LessonPlanItem plan;
  const LessonPlanDetailScreen({super.key, required this.plan});

  @override
  Widget build(BuildContext context) {
    return MainScaffold(
      title: plan.subjectName ?? 'Lesson Plan',
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _header(context),
          const SizedBox(height: 16),
          _Card(
            child: CoverageBar(coverage: plan.coverage),
          ),
          if ((plan.learningObjectives ?? '').isNotEmpty) ...[
            const SizedBox(height: 16),
            _section('Learning Objectives', Icons.flag_outlined,
                child: Text(plan.learningObjectives!, style: _bodyStyle)),
          ],
          if (plan.teachingMethods.isNotEmpty) ...[
            const SizedBox(height: 16),
            _section('Teaching Methods', Icons.psychology_outlined,
                child: _chips(plan.teachingMethods)),
          ],
          if (plan.teachingAids.isNotEmpty) ...[
            const SizedBox(height: 16),
            _section('Teaching Aids', Icons.devices_other_outlined,
                child: _chips(plan.teachingAids)),
          ],
          if ((plan.homeworkPlanned ?? '').isNotEmpty) ...[
            const SizedBox(height: 16),
            _section('Homework Planned', Icons.assignment_outlined,
                child: Text(plan.homeworkPlanned!, style: _bodyStyle)),
          ],
          if (plan.topics.isNotEmpty) ...[
            const SizedBox(height: 16),
            _topicsSection(),
          ],
        ],
      ),
    );
  }

  Widget _header(BuildContext context) {
    return _Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if ((plan.title ?? '').isNotEmpty)
            Text(
              plan.title!,
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 17, color: Color(0xFF1E293B)),
            ),
          const SizedBox(height: 8),
          if (plan.weekLabel.isNotEmpty)
            _metaRow(Icons.date_range_rounded, plan.weekLabel),
          if (plan.teacherName != null)
            _metaRow(Icons.person_outline_rounded, plan.teacherName!),
          if (plan.plannedPeriods != null)
            _metaRow(Icons.access_time_rounded, '${plan.plannedPeriods} period(s) planned'),
        ],
      ),
    );
  }

  Widget _metaRow(IconData icon, String text) => Padding(
        padding: const EdgeInsets.only(top: 4),
        child: Row(
          children: [
            Icon(icon, size: 15, color: const Color(0xFF94A3B8)),
            const SizedBox(width: 8),
            Expanded(
              child: Text(text, style: const TextStyle(fontSize: 13, color: Color(0xFF475569))),
            ),
          ],
        ),
      );

  Widget _section(String title, IconData icon, {required Widget child}) {
    return _Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 18, color: const Color(0xFF475569)),
              const SizedBox(width: 8),
              Text(title,
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Color(0xFF1E293B))),
            ],
          ),
          const SizedBox(height: 10),
          child,
        ],
      ),
    );
  }

  Widget _chips(List<String> items) => Wrap(
        spacing: 8,
        runSpacing: 8,
        children: items
            .map((e) => Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF1F5F9),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(e, style: const TextStyle(fontSize: 12, color: Color(0xFF334155))),
                ))
            .toList(),
      );

  Widget _topicsSection() {
    return _Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: const [
              Icon(Icons.checklist_rounded, size: 18, color: Color(0xFF475569)),
              SizedBox(width: 8),
              Text('Topics & Coverage',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Color(0xFF1E293B))),
            ],
          ),
          const SizedBox(height: 8),
          for (final t in plan.topics) _TopicRow(topic: t),
        ],
      ),
    );
  }

  static const _bodyStyle = TextStyle(fontSize: 13, color: Color(0xFF334155), height: 1.45);
}

class _TopicRow extends StatelessWidget {
  final LessonPlanTopic topic;
  const _TopicRow({required this.topic});

  @override
  Widget build(BuildContext context) {
    final s = topic.coverageStatus.toLowerCase();
    late final Color color;
    late final IconData icon;
    late final String label;
    switch (s) {
      case 'covered':
        color = const Color(0xFF059669);
        icon = Icons.check_circle_rounded;
        label = 'Covered';
        break;
      case 'partial':
        color = const Color(0xFFD97706);
        icon = Icons.timelapse_rounded;
        label = 'Partial';
        break;
      case 'not_covered':
        color = const Color(0xFFDC2626);
        icon = Icons.cancel_outlined;
        label = 'Pending';
        break;
      default:
        color = const Color(0xFF94A3B8);
        icon = Icons.radio_button_unchecked_rounded;
        label = 'Planned';
    }

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: color),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(topic.topicText,
                    style: const TextStyle(fontSize: 13, color: Color(0xFF1E293B), height: 1.35)),
                if (topic.coveredOn != null)
                  Text('Covered on ${topic.coveredOn}',
                      style: const TextStyle(fontSize: 11, color: Color(0xFF94A3B8))),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Text(label, style: TextStyle(fontSize: 11, color: color, fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }
}

class _Card extends StatelessWidget {
  final Widget child;
  const _Card({required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.shade200, width: 1.5),
      ),
      child: Padding(padding: const EdgeInsets.all(16), child: child),
    );
  }
}
