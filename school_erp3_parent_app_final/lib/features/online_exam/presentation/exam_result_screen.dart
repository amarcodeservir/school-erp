// lib/features/online_exam/presentation/exam_result_screen.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:school_erp_parent_app/shared/widgets/app_skeletons.dart';
import '../data/models/exam_result.dart';
import 'online_exam_providers.dart';

class ExamResultScreen extends ConsumerWidget {
  final int attemptId;
  const ExamResultScreen({super.key, required this.attemptId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final resultAsync = ref.watch(examResultProvider(attemptId));

    return Scaffold(
      appBar: AppBar(
        title: const Text('Exam Result'),
        leading: IconButton(
          icon: const Icon(Icons.close),
          onPressed: () => context.go('/dashboard/online-exams'), // Navigate back to the list
        ),
      ),
      body: resultAsync.when(
        loading: () => const AppDetailSkeleton(),
        error: (err, stack) => Center(child: Text('Error: $err')),
        data: (result) {
          return SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(result.examTitle, style: Theme.of(context).textTheme.headlineSmall),
                const SizedBox(height: 16),
                _PerformanceSummaryCard(result: result),
                const SizedBox(height: 24),
                Text('Answer Review', style: Theme.of(context).textTheme.titleLarge),
                const SizedBox(height: 16),
                ...result.questionAnalysis.asMap().entries.map((entry) {
                  return _AnswerReviewCard(
                    questionAnalysis: entry.value,
                    questionNumber: entry.key + 1,
                  );
                }),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _PerformanceSummaryCard extends StatelessWidget {
  final ExamResult result;
  const _PerformanceSummaryCard({required this.result});
  
  String _formatDuration(int totalSeconds) {
    final duration = Duration(seconds: totalSeconds);
    String twoDigits(int n) => n.toString().padLeft(2, '0');
    final minutes = twoDigits(duration.inMinutes.remainder(60));
    final seconds = twoDigits(duration.inSeconds.remainder(60));
    return "${twoDigits(duration.inHours)}:$minutes:$seconds";
  }

  @override
  Widget build(BuildContext context) {
    final isPass = result.status == 'Pass';
    
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            _SummaryRow(
              label: 'Final Score',
              valueWidget: Text.rich(
                TextSpan(
                  children: [
                    TextSpan(text: '${result.score}', style: Theme.of(context).textTheme.headlineSmall?.copyWith(color: Theme.of(context).colorScheme.primary)),
                    TextSpan(text: ' / ${result.totalMarks}', style: Theme.of(context).textTheme.bodyLarge),
                  ],
                ),
              ),
            ),
            const Divider(),
            _SummaryRow(
              label: 'Status',
              valueWidget: Chip(
                label: Text(result.status),
                backgroundColor: isPass ? Colors.green.shade100 : Colors.red.shade100,
                labelStyle: TextStyle(color: isPass ? Colors.green.shade800 : Colors.red.shade800, fontWeight: FontWeight.bold),
              ),
            ),
            const Divider(),
            _SummaryRow(
              label: 'Class Rank',
              valueWidget: Text('${result.rank} / ${result.totalRankedStudents}', style: const TextStyle(fontWeight: FontWeight.bold)),
            ),
            const Divider(),
            _SummaryRow(
              label: 'Accuracy',
              valueWidget: Text('${result.accuracy}%', style: const TextStyle(fontWeight: FontWeight.bold)),
            ),
            const Divider(),
            _SummaryRow(
              label: 'Attempted',
              valueWidget: Text('${result.attemptedCount} / ${result.totalQuestions}'),
            ),
            const Divider(),
            _SummaryRow(
              label: 'Time Taken',
              valueWidget: Text(_formatDuration(result.timeTakenSeconds)),
            ),
          ],
        ),
      ),
    );
  }
}

class _SummaryRow extends StatelessWidget {
  final String label;
  final Widget valueWidget;
  const _SummaryRow({required this.label, required this.valueWidget});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: Theme.of(context).textTheme.bodyLarge),
          valueWidget,
        ],
      ),
    );
  }
}

class _AnswerReviewCard extends StatelessWidget {
  final QuestionAnalysisItem questionAnalysis;
  final int questionNumber;
  const _AnswerReviewCard({required this.questionAnalysis, required this.questionNumber});

  @override
  Widget build(BuildContext context) {
    Color borderColor;
    switch (questionAnalysis.status) {
      case 'correct':
        borderColor = Colors.green;
        break;
      case 'incorrect':
        borderColor = Colors.red;
        break;
      default:
        borderColor = Colors.grey;
    }

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(
        side: BorderSide(color: borderColor, width: 2),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Question $questionNumber', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            Text(questionAnalysis.questionText),
            const Divider(height: 24),
            ...questionAnalysis.options.entries.map((option) {
              final key = option.key;
              final text = option.value;
              
              final isCorrectAnswer = key == questionAnalysis.correctAnswerKey;
              final isSubmittedAnswer = key == questionAnalysis.submittedAnswerKey;
              
              TextStyle textStyle = const TextStyle();
              Icon? leadingIcon;
              
              if (isCorrectAnswer) {
                textStyle = const TextStyle(color: Colors.green, fontWeight: FontWeight.bold);
                leadingIcon = const Icon(Icons.check_circle, color: Colors.green);
              } else if (isSubmittedAnswer && !isCorrectAnswer) {
                textStyle = const TextStyle(color: Colors.red, decoration: TextDecoration.lineThrough);
                leadingIcon = const Icon(Icons.cancel, color: Colors.red);
              }
              
              return ListTile(
                leading: leadingIcon,
                title: Text(text, style: textStyle),
                dense: true,
              );
            }),
          ],
        ),
      ),
    );
  }
}