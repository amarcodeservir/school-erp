import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:school_erp_parent_app/features/dashboard/presentation/dashboard_controller.dart';
import '../data/models/exam_question.dart';
import '../data/models/exam_result.dart';
import '../data/models/online_exam_list_item.dart';
import '../data/online_exam_repository.dart';

// These providers at the top of the file do not need to be changed.
final onlineExamListProvider = FutureProvider.autoDispose<List<OnlineExamListItem>>((ref) async {
  final studentId = ref.watch(dashboardControllerProvider).value?.selectedChild?['id'];
  if (studentId == null) throw Exception('No student selected');
  return OnlineExamRepository().getExams(studentId: studentId);
});

final examResultProvider = FutureProvider.autoDispose.family<ExamResult, int>((ref, attemptId) async {
  final studentId = ref.watch(dashboardControllerProvider).value?.selectedChild?['id'];
  if (studentId == null) throw Exception('No student selected');
  return OnlineExamRepository().getResult(studentId: studentId, attemptId: attemptId);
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
// REGENERATED AND MORE ROBUST ActiveExamController
// =========================================================================
class ActiveExamController extends AsyncNotifier<ActiveExamState?> {
  final _repository = OnlineExamRepository();
  Timer? _examTimer;
  // This will store the student ID for the duration of the exam
  int? _studentId;

  @override
  Future<ActiveExamState?> build() async {
    ref.onDispose(() => _examTimer?.cancel());
    return null;
  }

  /// Starts or resumes an exam. It now saves the studentId internally.
  Future<int?> startExam(int examId) async {
    state = const AsyncLoading();
    
    // 1. Get and save the studentId ONCE at the beginning of the exam.
    _studentId = ref.read(dashboardControllerProvider).value?.selectedChild?['id'];
    if (_studentId == null) {
      final error = Exception('Could not start exam: student session lost.');
      state = AsyncError(error, StackTrace.current);
      return null;
    }

    try {
      final response = await _repository.startExam(studentId: _studentId!, examId: examId);
      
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

  /// Saves the answer using the internally stored studentId.
  void selectAnswer(int questionId, String? answerKey) {
    // 2. Check for the internally stored _studentId instead of reading from the ref.
    if (state.value == null || _studentId == null) return;

    final newAnswers = Map<int, String?>.from(state.value!.answers);
    newAnswers[questionId] = answerKey;
    state = AsyncData(state.value!.copyWith(answers: newAnswers));

    _repository.saveAnswer(
      studentId: _studentId!,
      examId: state.value!.examId,
      questionId: questionId,
      answerKey: answerKey,
    ).catchError((e) {
      debugPrint("Failed to save answer: $e");
    });
  }

  /// Submits the exam using the internally stored studentId.
  Future<int> submitExam() async {
    // 3. Check for the internally stored _studentId.
    if (state.value == null || _studentId == null) {
      throw Exception('Could not submit: student or exam session lost.');
    }
    _examTimer?.cancel();
    
    state = AsyncData(state.value!.copyWith(isSubmitting: true));
    
    final examId = state.value!.examId;
    final Map<String, String?> answersToSend = state.value!.answers.map(
      (key, value) => MapEntry(key.toString(), value)
    );
    
    final response = await _repository.submitExam(
      studentId: _studentId!, // We can now safely use the '!' operator.
      examId: examId,
      answers: answersToSend,
    );
    
    state = const AsyncData(null);
    return response['attempt_id'];
  }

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
      if(state.value != null && !state.value!.isSubmitting) {
        submitExam();
      }
    }
  }
}

final activeExamControllerProvider =
    AsyncNotifierProvider<ActiveExamController, ActiveExamState?>(
  ActiveExamController.new,
);