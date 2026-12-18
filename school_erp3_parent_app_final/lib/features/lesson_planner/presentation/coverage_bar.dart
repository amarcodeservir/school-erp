// lib/features/lesson_planner/presentation/coverage_bar.dart
import 'package:flutter/material.dart';
import '../data/models/lesson_plan.dart';

/// A compact syllabus-coverage progress bar with a percentage label.
class CoverageBar extends StatelessWidget {
  final LessonPlanCoverage coverage;
  const CoverageBar({super.key, required this.coverage});

  @override
  Widget build(BuildContext context) {
    final pct = coverage.percent.clamp(0, 100);
    final color = pct >= 80
        ? const Color(0xFF059669)
        : pct >= 40
            ? const Color(0xFFD97706)
            : const Color(0xFFDC2626);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Text(
              'Syllabus coverage',
              style: TextStyle(fontSize: 11, color: Color(0xFF64748B), fontWeight: FontWeight.w600),
            ),
            const Spacer(),
            Text(
              '$pct%',
              style: TextStyle(fontSize: 12, color: color, fontWeight: FontWeight.bold),
            ),
          ],
        ),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: LinearProgressIndicator(
            value: pct / 100,
            minHeight: 7,
            backgroundColor: const Color(0xFFE2E8F0),
            valueColor: AlwaysStoppedAnimation(color),
          ),
        ),
        if (coverage.total > 0) ...[
          const SizedBox(height: 6),
          Text(
            '${coverage.covered} covered · ${coverage.partial} partial · ${coverage.notCovered} pending of ${coverage.total} topics',
            style: const TextStyle(fontSize: 11, color: Color(0xFF94A3B8)),
          ),
        ],
      ],
    );
  }
}
