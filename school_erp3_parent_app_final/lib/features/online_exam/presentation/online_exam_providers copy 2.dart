import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:school_erp_parent_app/features/dashboard/presentation/dashboard_controller.dart';
import '../data/models/exam_question.dart';
import '../data/models/exam_result.dart';
import '../data/models/online_exam_list_item.dart';
import '../data/online_exam_repository.dart';

// Provider for the exam list (This remains unchanged)
final onlineExamListProvider =
    FutureProvider.autoDispose<List<OnlineExamListItem>>((ref) async {
  final studentId = ref.watch(dashboardControllerProvider).value?.selectedChild?['id'];
  if (studentId == null) throw Exception('No student selected');
  
  final repository = OnlineExamRepository();
  return repository.getExams(studentId: studentId);
});

// Provider for a specific exam result (This remains unchanged)
final examResultProvider =
    FutureProvider.autoDispose.family<ExamResult, int>((ref, attemptId) async {
  final studentId = ref.watch(dashboardControllerProvider).value?.selectedChild?['id'];
  if (studentId == null) throw Exception('No student selected');

  final repository = OnlineExamRepository();
  return repository.getResult(studentId: studentId, attemptId: attemptId);
});

// State for the active exam screen (This remains unchanged)
class ActiveExamState {
  final int examId;
  final List<ExamQuestion> questions;
  final int attemptId;
  final int remainingSeconds;
  final Map<int, String?> answers;
  final bool isSubmitting;

  ActiveExamState({
    required this.examId,
    required this.questions,
    required this.attemptId,
    required this.remainingSeconds,
    this.answers = const {},
    this.isSubmitting = false,
  });
  
  ActiveExamState copyWith({
    int? remainingSeconds,
    Map<int, String?>? answers,
    bool? isSubmitting,
  }) {
    return ActiveExamState(
      examId: examId,
      questions: questions,
      attemptId: attemptId,
      remainingSeconds: remainingSeconds ?? this.remainingSeconds,
      answers: answers ?? this.answers,
      isSubmitting: isSubmitting ?? this.isSubmitting,
    );
  }
}



// =========================================================================
// REGENERATED AND IMPROVED ActiveExamController
// =========================================================================
class ActiveExamController extends AsyncNotifier<ActiveExamState?> {
  final _repository = OnlineExamRepository();
  Timer? _examTimer;

  @override
  Future<ActiveExamState?> build() async {
    // The build method is now simpler and has no dependencies
    ref.onDispose(() => _examTimer?.cancel());
    return null;
  }

  /// Starts or resumes an exam.
  Future<int?> startExam(int examId) async {
    state = const AsyncLoading();
    
    // ✅ FIX: Get the studentId here, inside the method, and handle the null case
    final studentId = ref.read(dashboardControllerProvider).value?.selectedChild?['id'];
    if (studentId == null) {
      state = AsyncError(Exception('No student selected'), StackTrace.current);
      return null;
    }

    try {
      final response = await _repository.startExam(studentId: studentId, examId: examId);
      
      if (response['action'] == 'redirect_to_result') {
        state = const AsyncData(null);
        return response['attempt_id'];
      }

      final questions = (response['questions'] as List)
          .map((q) => ExamQuestion.fromJson(q))
          .toList();

      final savedAnswers = (response['attempt']['saved_answers'] as Map)
          .map((key, value) => MapEntry(int.parse(key as String), value as String?));

      final newState = ActiveExamState(
        examId: examId,
        questions: questions,
        attemptId: response['attempt']['id'],
        remainingSeconds: (response['attempt']['remaining_seconds'] as num?)?.toInt() ?? 0,
        answers: Map<int, String?>.from(savedAnswers),
      );

      _startTimer(newState.remainingSeconds);
      state = AsyncData(newState);
      return null;

    } catch (e, st) {
      state = AsyncError(e, st);
      return null;
    }
  }

  void selectAnswer(int questionId, String? answerKey) {
    if (state.value == null) return;
    final studentId = ref.read(dashboardControllerProvider).value?.selectedChild?['id'];
    if (studentId == null) return; // Don't save if studentId is not available

    final newAnswers = Map<int, String?>.from(state.value!.answers);
    newAnswers[questionId] = answerKey;
    state = AsyncData(state.value!.copyWith(answers: newAnswers));

    _repository.saveAnswer(
      studentId: studentId,
      examId: state.value!.examId,
      questionId: questionId,
      answerKey: answerKey,
    ).catchError((e) {
      debugPrint("Failed to save answer for question $questionId: $e");
    });
  }

  /// Submits the final exam.
  Future<int> submitExam() async {
    if (state.value == null) throw Exception('No active exam to submit');
    _examTimer?.cancel();
    
    state = AsyncData(state.value!.copyWith(isSubmitting: true));

    // ✅ FIX: Safely get the studentId and throw a clear error if it's missing
    final studentId = ref.read(dashboardControllerProvider).value?.selectedChild?['id'];
    if (studentId == null) {
      state = AsyncError(Exception('Could not submit: student session lost.'), StackTrace.current);
      throw Exception('Student ID not found for submission.');
    }
    
    // Now that we've checked studentId, we can safely proceed
    final examId = state.value!.examId;
    final Map<String, String?> answersToSend = state.value!.answers.map(
      (key, value) => MapEntry(key.toString(), value)
    );
    
    final response = await _repository.submitExam(
      studentId: studentId, // No longer needs the '!' operator
      examId: examId,
      answers: answersToSend,
    );
    
    state = const AsyncData(null);
    return response['attempt_id'];
  }

  // _startTimer and _tick methods remain the same...
  void _startTimer(int initialSeconds) {
    _examTimer?.cancel();
    state = AsyncData(state.value!.copyWith(remainingSeconds: initialSeconds));
    _examTimer = Timer.periodic(const Duration(seconds: 1), (_) => _tick());
  }
  
  void _tick() {
    if (state.value != null && state.value!.remainingSeconds > 0) {
      state = AsyncData(state.value!.copyWith(remainingSeconds: state.value!.remainingSeconds - 1));
    } else {
      _examTimer?.cancel();
      // Auto-submit when timer hits zero
      if(state.value != null && !state.value!.isSubmitting) {
        submitExam();
      }
    }
  }
}

// Provider for the ActiveExamController (remains the same)
final activeExamControllerProvider =
    AsyncNotifierProvider<ActiveExamController, ActiveExamState?>(
  ActiveExamController.new,
);