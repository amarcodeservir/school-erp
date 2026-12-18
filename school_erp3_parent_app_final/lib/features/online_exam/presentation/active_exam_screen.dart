// lib/features/online_exam/presentation/active_exam_screen.dart
import 'dart:async';
import 'package:dio/dio.dart'; // ✅ 1. Import Dio to check for specific errors
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../data/models/exam_question.dart';
import 'online_exam_providers.dart';

class ActiveExamScreen extends ConsumerStatefulWidget {
  final int examId;
  const ActiveExamScreen({super.key, required this.examId});

  @override
  ConsumerState<ActiveExamScreen> createState() => _ActiveExamScreenState();
}

class _ActiveExamScreenState extends ConsumerState<ActiveExamScreen> {
  final PageController _pageController = PageController();
  bool _isAutoSubmitting = false; // ✅ 2. Add a flag to prevent multiple auto-submits

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final attemptIdToRedirect = await ref.read(activeExamControllerProvider.notifier).startExam(widget.examId);
      if (attemptIdToRedirect != null && mounted) {
        context.go('/dashboard/online-exams/result/$attemptIdToRedirect');
      }
    });
  }
  
  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }
  
  // ✅ 3. REFACTORED CORE SUBMISSION LOGIC
  // This new function handles both success and failure gracefully.
  Future<void> _performSubmit() async {
    if (!mounted) return;

    final notifier = ref.read(activeExamControllerProvider.notifier);
    final attemptId = await notifier.submitExam();

    if (mounted) {
      if (attemptId != null) {
        // SUCCESS: Navigate to the result screen
        context.go('/dashboard/online-exams/result/$attemptId');
      } else {
        // FAILURE: Show a helpful dialog instead of crashing
        final error = ref.read(activeExamControllerProvider).error;
        String errorMessage = 'An unknown error occurred.';

        if (error is DioException && error.response?.statusCode == 422) {
            final responseData = error.response?.data;
            errorMessage = (responseData is Map && responseData.containsKey('message'))
                ? responseData['message'] // Use server message, e.g., "Time is over."
                : 'Submission failed. The exam time is over.';
        } else {
            errorMessage = 'Submission failed. Please check your connection and try again.';
        }

        showDialog(
          context: context,
          barrierDismissible: false,
          builder: (context) => AlertDialog(
            title: const Text('Submission Failed'),
            content: Text(errorMessage),
            actions: [
              TextButton(
                onPressed: () {
                  Navigator.pop(context); // Close dialog
                  context.go('/dashboard/online-exams'); // Go back to exam list
                },
                child: const Text('OK'),
              ),
            ],
          ),
        );
      }
    }
  }

  // ✅ 4. UPDATED MANUAL SUBMIT HELPER
  // This now only shows the confirmation and then calls the core logic.
  void _showSubmitConfirmation() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Submit Exam'),
        content: const Text('Are you sure you want to submit the exam?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          ElevatedButton(onPressed: () => Navigator.pop(context, true), child: const Text('Submit')),
        ],
      ),
    );
    if (confirmed == true) {
      await _performSubmit();
    }
  }


  @override
  Widget build(BuildContext context) {
    final activeExamAsyncValue = ref.watch(activeExamControllerProvider);

    return WillPopScope(
      onWillPop: () async {
        final confirmed = await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('Leave Exam?'),
            content: const Text('Your progress is saved, but are you sure you want to leave the exam now?'),
            actions: [
              TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Stay')),
              TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('Leave')),
            ],
          ),
        );
        return confirmed ?? false;
      },
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Online Exam'),
          automaticallyImplyLeading: false,
          actions: [
            activeExamAsyncValue.when(
              data: (state) => (state == null)
                  ? const SizedBox.shrink()
                  : Center(child: Padding(padding: const EdgeInsets.only(right: 16.0),
                      child: Text(_formatDuration(Duration(seconds: state.remainingSeconds)),
                        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold), // titleLarge-equivalent for question text
                      ),),),
              loading: () => const SizedBox.shrink(),
              error: (e, st) => const SizedBox.shrink(),
            ),
          ],
        ),
        bottomNavigationBar: activeExamAsyncValue.maybeWhen(
          data: (state) => state != null ? _BottomNavBar(
            pageController: _pageController,
            totalQuestions: state.questions.length,
            onSubmit: _showSubmitConfirmation, // ✅ 5. Use the new helper
          ) : null,
          orElse: () => null,
        ),
        floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
        floatingActionButton: Builder(
          builder: (context) => FloatingActionButton(
            onPressed: () => Scaffold.of(context).openEndDrawer(),
            elevation: 8.0, 
            child: const Icon(Icons.apps),
          ),
        ),
        endDrawer: _QuestionPaletteDrawer(
          onQuestionTap: (index) {
            _pageController.jumpToPage(index);
            Navigator.pop(context);
          },
          onSubmit: _showSubmitConfirmation, // ✅ 6. Use the new helper
        ),
        body: SafeArea(
          child: activeExamAsyncValue.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (e, st) => Center(child: Text('Error: $e')),
            data: (state) {
              if (state == null) return const Center(child: Text('Preparing exam...'));
              if (state.isSubmitting) return const Center(child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [CircularProgressIndicator(), SizedBox(height: 16), Text('Submitting exam...')]));
              
              final questions = state.questions;
              
              // ✅ 7. UPDATED AUTO-SUBMIT LOGIC
              if (state.remainingSeconds <= 0 && !state.isSubmitting && !_isAutoSubmitting) {
                _isAutoSubmitting = true; // Set flag to prevent re-triggering
                WidgetsBinding.instance.addPostFrameCallback((_) => _performSubmit());
              }

              return PageView.builder(
                controller: _pageController,
                itemCount: questions.length,
                itemBuilder: (context, index) {
                  return _QuestionWidget(
                    question: questions[index],
                    questionNumber: index + 1,
                  );
                },
              );
            },
          ),
        ),
      ),
    );
  }
  
  String _formatDuration(Duration d) {
    return [d.inHours, d.inMinutes, d.inSeconds]
        .map((seg) => seg.remainder(60).toString().padLeft(2, '0'))
        .join(':');
  }
}

//
// NO CHANGES ARE NEEDED FOR THE WIDGETS BELOW THIS LINE
// (_BottomNavBar, _QuestionWidget, _QuestionPaletteDrawer)
//

class _BottomNavBar extends StatefulWidget {
  final PageController pageController;
  final int totalQuestions;
  final VoidCallback onSubmit;

  const _BottomNavBar({required this.pageController, required this.totalQuestions, required this.onSubmit});

  @override
  State<_BottomNavBar> createState() => _BottomNavBarState();
}

class _BottomNavBarState extends State<_BottomNavBar> {
  int _currentIndex = 0;

  @override
  void initState() {
    super.initState();
    widget.pageController.addListener(() {
      if (mounted && widget.pageController.page?.round() != _currentIndex) {
        setState(() {
          _currentIndex = widget.pageController.page!.round();
        });
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final bool isFirstPage = _currentIndex == 0;
    final bool isLastPage = _currentIndex == widget.totalQuestions - 1;

    return BottomAppBar(
      shape: const CircularNotchedRectangle(),
      padding: const EdgeInsets.symmetric(horizontal: 16.0),
      height: 60,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          if (!isFirstPage)
            TextButton.icon(
              onPressed: () => widget.pageController.previousPage(duration: const Duration(milliseconds: 300), curve: Curves.easeIn),
              icon: const Icon(Icons.arrow_back),
              label: const Text('Previous'),
            )
          else
            const Spacer(),

          if (!isLastPage)
            ElevatedButton(
              onPressed: () => widget.pageController.nextPage(duration: const Duration(milliseconds: 300), curve: Curves.easeIn),
              child: const Text('Save & Next'),
            )
          else
            ElevatedButton(
              onPressed: widget.onSubmit,
              style: ElevatedButton.styleFrom(backgroundColor: Colors.green),
              child: const Text('Submit Exam'),
            ),
        ],
      ),
    );
  }
}

class _QuestionWidget extends ConsumerWidget {
  final ExamQuestion question;
  final int questionNumber;

  const _QuestionWidget({required this.question, required this.questionNumber});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(activeExamControllerProvider).value;
    final selectedAnswer = state?.answers[question.id];
    final notifier = ref.read(activeExamControllerProvider.notifier);
    
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Question $questionNumber of ${state?.questions.length}', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          Text(question.questionText, style: Theme.of(context).textTheme.bodyLarge),
          const SizedBox(height: 24),
          ...question.options.entries.map((option) {
            return RadioListTile<String?>(
              title: Text(option.value),
              value: option.key,
              groupValue: selectedAnswer,
              onChanged: (value) => notifier.selectAnswer(question.id, value),
            );
          }),
        ],
      ),
    );
  }
}


class _QuestionPaletteDrawer extends ConsumerWidget {
  final Function(int) onQuestionTap;
  final VoidCallback onSubmit;

  const _QuestionPaletteDrawer({required this.onQuestionTap, required this.onSubmit});
  
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(activeExamControllerProvider).value;
    if (state == null) return const SizedBox.shrink();

    return Drawer(
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            children: [
              Text('Question Palette', style: Theme.of(context).textTheme.titleLarge),
              const Divider(),
              Expanded(
                child: GridView.builder(
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 5,
                    crossAxisSpacing: 8,
                    mainAxisSpacing: 8,
                  ),
                  itemCount: state.questions.length,
                  itemBuilder: (context, index) {
                    final qId = state.questions[index].id;
                    final isAnswered = state.answers.containsKey(qId) && state.answers[qId] != null;
                    return InkWell(
                      onTap: () => onQuestionTap(index),
                      child: CircleAvatar(
                        backgroundColor: isAnswered ? Colors.green : Colors.grey,
                        child: Text('${index + 1}', style: const TextStyle(color: Colors.white)),
                      ),
                    );
                  },
                ),
              ),
              const Divider(),
              ElevatedButton(
                onPressed: () {
                  Navigator.pop(context);
                  onSubmit();
                },
                style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.green, minimumSize: const Size(double.infinity, 50)),
                child: const Text('Submit Exam'),
              ),
              const SizedBox(height: 8), 
            ],
          ),
        ),
      ),
    );
  }
}