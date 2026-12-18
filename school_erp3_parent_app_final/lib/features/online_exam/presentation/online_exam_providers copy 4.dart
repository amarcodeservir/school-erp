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


// --- REGENERATED AND SAFER CONTROLLER ---
class ActiveExamController extends AsyncNotifier<ActiveExamState?> {
  final _repository = OnlineExamRepository();
  Timer? _examTimer;
  int? _studentId;

  @override
  Future<ActiveExamState?> build() async {
    ref.onDispose(() => _examTimer?.cancel());
    return null;
  }

  Future<int?> startExam(int examId) async {
    state = const AsyncLoading();
    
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

  void selectAnswer(int questionId, String? answerKey) {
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

  Future<int> submitExam() async {
    if (state.value == null || _studentId == null) {
      throw Exception('Could not submit: student or exam session lost.');
    }
    _examTimer?.cancel();
    
    state = AsyncData(state.value!.copyWith(isSubmitting: true));
    
    final response = await _repository.submitExam(
      studentId: _studentId!,
      examId: state.value!.examId,
      answers: state.value!.answers.map((k, v) => MapEntry(k.toString(), v)),
    );
    
    state = const AsyncData(null);
    return response['attempt_id'];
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

final activeExamControllerProvider =
    AsyncNotifierProvider<ActiveExamController, ActiveExamState?>(
  ActiveExamController.new,
);