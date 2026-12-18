import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:school_erp_parent_app/features/dashboard/presentation/dashboard_controller.dart';
import '../data/models/exam_question.dart';
import '../data/models/exam_result.dart';
import '../data/models/online_exam_list_item.dart';
import '../data/online_exam_repository.dart';

// Provider for the exam list (No changes needed here)
final onlineExamListProvider =
    FutureProvider.autoDispose<List<OnlineExamListItem>>((ref) async {
  final studentId = ref.watch(dashboardControllerProvider).value?.selectedChild?['id'];
  if (studentId == null) throw Exception('No student selected');
  
  final repository = OnlineExamRepository();
  return repository.getExams(studentId: studentId);
});

// Provider for a specific exam result (No changes needed here)
final examResultProvider =
    FutureProvider.autoDispose.family<ExamResult, int>((ref, attemptId) async {
  final studentId = ref.watch(dashboardControllerProvider).value?.selectedChild?['id'];
  if (studentId == null) throw Exception('No student selected');

  final repository = OnlineExamRepository();
  return repository.getResult(studentId: studentId, attemptId: attemptId);
});

// State for the active exam screen (No changes needed here)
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
// REGENERATED AND ROBUST ActiveExamController
// =========================================================================
class ActiveExamController extends AsyncNotifier<ActiveExamState?> {
  final _repository = OnlineExamRepository();
  Timer? _examTimer;
  // int? _studentId; // <-- FIX: Removed the state variable that becomes stale.

  @override
  Future<ActiveExamState?> build() async {
    ref.onDispose(() => _examTimer?.cancel());
    return null; 
  }

  /// Starts or resumes an exam.
  Future<int?> startExam(int examId) async {
    state = const AsyncLoading();
    
    // <-- FIX: Read the studentId fresh from the provider every time.
    final studentId = ref.read(dashboardControllerProvider).value?.selectedChild?['id'];
    if (studentId == null) {
      final error = Exception('Could not start exam: student session lost.');
      state = AsyncError(error, StackTrace.current);
      return null;
    }

    try {
      // <-- FIX: Use the fresh studentId.
      final response = await _repository.startExam(studentId: studentId, examId: examId);
      
      if (response['action'] == 'redirect_to_result') {
        state = const AsyncData(null);
        return response['attempt_id'];
      }

      final questions = (response['questions'] as List)
          .map((q) => ExamQuestion.fromJson(q))
          .toList();

      final attemptData = response['attempt'] as Map<String, dynamic>? ?? {};
      
      final savedAnswers = (attemptData['saved_answers'] as Map? ?? {})
          .map((key, value) => MapEntry(int.parse(key as String), value as String?));

      final newState = ActiveExamState(
        examId: examId,
        questions: questions,
        attemptId: (attemptData['id'] as num?)?.toInt() ?? 0,
        remainingSeconds: (attemptData['remaining_seconds'] as num?)?.toInt() ?? 0,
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

  /// Saves the student's selected answer to the server in the background.
  void selectAnswer(int questionId, String? answerKey) {
    // <-- FIX: Read studentId fresh again to ensure it's current.
    final studentId = ref.read(dashboardControllerProvider).value?.selectedChild?['id'];
    if (state.value == null || studentId == null) return;

    final newAnswers = Map<int, String?>.from(state.value!.answers);
    newAnswers[questionId] = answerKey;
    state = AsyncData(state.value!.copyWith(answers: newAnswers));

    // <-- FIX: Use the fresh studentId.
    _repository.saveAnswer(
      studentId: studentId,
      examId: state.value!.examId,
      questionId: questionId,
      answerKey: answerKey,
    ).catchError((e) {
      debugPrint("Failed to save answer: $e");
    });
  }

  /// Submits the final exam and handles potential errors gracefully.
  Future<int?> submitExam() async {
    // <-- FIX: Read studentId fresh before submitting.
    final studentId = ref.read(dashboardControllerProvider).value?.selectedChild?['id'];
    if (state.value == null || studentId == null) {
      debugPrint('Submit exam called with no active state or student. Aborting.');
      return null;
    }
    _examTimer?.cancel();
    
    state = AsyncData(state.value!.copyWith(isSubmitting: true));

    try {
      final examId = state.value!.examId;
      final answersToSend = state.value!.answers.map((k, v) => MapEntry(k.toString(), v));
      
      // <-- FIX: Use the fresh studentId.
      final response = await _repository.submitExam(
        studentId: studentId,
        examId: examId,
        answers: answersToSend,
      );
      
      state = const AsyncData(null);
      return response['attempt_id'];

    } catch (e, st) {
      state = AsyncError(e, st);
      debugPrint('Failed to submit exam: $e');
      // To allow the user to try again, you can restore the previous state
      // state = AsyncData(state.value!.copyWith(isSubmitting: false));
      return null;
    }
  }
  
  void _startTimer(int initialSeconds) {
    _examTimer?.cancel();
    if (state.value == null) return;
    state = AsyncData(state.value!.copyWith(remainingSeconds: initialSeconds));
    _examTimer = Timer.periodic(const Duration(seconds: 1), (_) => _tick());
  }
  
  void _tick() {
    final currentState = state.value;
    if (currentState != null && currentState.remainingSeconds > 0) {
      state = AsyncData(currentState.copyWith(remainingSeconds: currentState.remainingSeconds - 1));
    } else {
      _examTimer?.cancel();
      if(currentState != null && !currentState.isSubmitting) {
        submitExam();
      }
    }
  }
}

// Provider definition (No changes needed here)
final activeExamControllerProvider =
    AsyncNotifierProvider<ActiveExamController, ActiveExamState?>(
  ActiveExamController.new,
);