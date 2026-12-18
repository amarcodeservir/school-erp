import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/config/app_theme.dart';
import '../../../shared/widgets/main_scaffold.dart';
import '../../../shared/widgets/error_state_widget.dart';
import '../../../shared/widgets/app_skeletons.dart';
import '../data/models/assessment_result_record.dart';
import 'assessment_controller.dart';

class AssessmentScreen extends ConsumerStatefulWidget {
  const AssessmentScreen({super.key});

  @override
  ConsumerState<AssessmentScreen> createState() => _AssessmentScreenState();
}

class _AssessmentScreenState extends ConsumerState<AssessmentScreen> {
  String? _selectedSubject;

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(assessmentControllerProvider);

    return MainScaffold(
      title: 'Assessments',
      body: state.when(
        loading: () => const AppListSkeleton(),
        error: (err, _) => ErrorStateWidget(
          error: err,
          onRetry: () => ref.refresh(assessmentControllerProvider.future),
        ),
        data: (results) => _buildContent(context, results),
      ),
    );
  }

  Widget _buildContent(BuildContext context, List<AssessmentResultRecord> all) {
    if (all.isEmpty) {
      return _emptyState();
    }

    final selectedSubject = _selectedSubject;
    final subjects = all
        .map((r) => r.subject)
        .where((s) => s != null && s.isNotEmpty)
        .cast<String>()
        .toSet()
        .toList()
      ..sort();

    final results = selectedSubject == null
        ? all
        : all.where((r) => r.subject == selectedSubject).toList();

    final graded = results.where((r) => !r.absent && r.percentage != null).toList();
    final avg = graded.isEmpty
        ? null
        : (graded.map((r) => r.percentage!).reduce((a, b) => a + b) / graded.length);

    return RefreshIndicator(
      onRefresh: () => ref.refresh(assessmentControllerProvider.future),
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _summaryHeader(results.length, avg),
          if (subjects.isNotEmpty) ...[
            const SizedBox(height: 16),
            _subjectChips(subjects, selectedSubject),
          ],
          const SizedBox(height: 16),
          ...results.map(_resultCard),
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  Widget _summaryHeader(int count, double? avg) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [AppColors.primaryLight, AppColors.primary],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(color: AppColors.primary.withAlpha(76), blurRadius: 10, offset: const Offset(0, 4)),
        ],
      ),
      child: Row(
        children: [
          const Icon(Icons.fact_check_outlined, color: Colors.white, size: 36),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Continuous Assessment',
                    style: TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.bold)),
                const SizedBox(height: 4),
                Text('$count published result${count == 1 ? '' : 's'}',
                    style: TextStyle(color: Colors.white.withAlpha(230), fontSize: 13)),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(avg != null ? '${avg.toStringAsFixed(1)}%' : '—',
                  style: const TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.bold)),
              Text('average', style: TextStyle(color: Colors.white.withAlpha(200), fontSize: 11)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _subjectChips(List<String> subjects, String? selected) {
    return SizedBox(
      height: 38,
      child: ListView(
        scrollDirection: Axis.horizontal,
        children: [
          _chip(label: 'All', value: null, selected: selected == null),
          ...subjects.map((s) => _chip(label: s, value: s, selected: selected == s)),
        ],
      ),
    );
  }

  Widget _chip({required String label, required String? value, required bool selected}) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        label: Text(label),
        selected: selected,
        onSelected: (_) => setState(() => _selectedSubject = value),
      ),
    );
  }

  Widget _resultCard(AssessmentResultRecord r) {
    final Color accent = r.absent
        ? Colors.grey
        : (r.passed == false ? Colors.red : AppColors.primary);

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE0E0E0)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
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
                      Text(r.assessment ?? 'Assessment',
                          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: AppColors.textPrimary)),
                      const SizedBox(height: 4),
                      Wrap(spacing: 8, runSpacing: 4, crossAxisAlignment: WrapCrossAlignment.center, children: [
                        if (r.type != null)
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                            decoration: BoxDecoration(color: AppColors.primary.withAlpha(20), borderRadius: BorderRadius.circular(4)),
                            child: Text(r.type!.toUpperCase(),
                                style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: AppColors.primary)),
                          ),
                        if (r.subject != null) Text(r.subject!, style: const TextStyle(fontSize: 12, color: Colors.black54)),
                        if (r.date != null) Text('• ${r.date}', style: const TextStyle(fontSize: 12, color: Colors.grey)),
                      ]),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                _scoreBadge(r, accent),
              ],
            ),
            if (r.remarks != null && r.remarks!.isNotEmpty) ...[
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(color: const Color(0xFFF5F5F5), borderRadius: BorderRadius.circular(8)),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(Icons.chat_bubble_outline, size: 14, color: Colors.grey),
                    const SizedBox(width: 6),
                    Expanded(child: Text(r.remarks!, style: const TextStyle(fontSize: 12, color: Colors.black87))),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _scoreBadge(AssessmentResultRecord r, Color accent) {
    if (r.absent) {
      return _badge('Absent', Colors.grey);
    }
    final marks = _num(r.marksObtained);
    final total = _num(r.totalMarks);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Text('$marks/$total', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: accent)),
        if (r.percentage != null)
          Text('${r.percentage}%', style: TextStyle(fontSize: 12, color: accent)),
        if (r.passed != null)
          Text(r.passed! ? 'Passed' : 'Below pass',
              style: TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: r.passed! ? Colors.green : Colors.red)),
      ],
    );
  }

  Widget _badge(String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(color: color.withAlpha(30), borderRadius: BorderRadius.circular(6)),
      child: Text(text, style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: color)),
    );
  }

  Widget _emptyState() {
    return ListView(
      children: [
        const SizedBox(height: 120),
        Icon(Icons.fact_check_outlined, size: 72, color: Colors.grey.shade300),
        const SizedBox(height: 16),
        const Center(
          child: Text('No assessment results yet',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.textPrimary)),
        ),
        const SizedBox(height: 8),
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 40),
          child: Text(
            'Published quiz, test and assignment marks for your child will appear here.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 13, color: Colors.grey),
          ),
        ),
      ],
    );
  }

  String _num(double? v) {
    if (v == null) return '—';
    return v == v.roundToDouble() ? v.toInt().toString() : v.toString();
  }
}
