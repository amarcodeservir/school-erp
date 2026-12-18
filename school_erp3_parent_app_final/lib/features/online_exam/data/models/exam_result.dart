// lib/features/online_exam/data/models/exam_result.dart
class QuestionAnalysisItem {
  final int questionId;
  final String questionText;
  final Map<String, dynamic> options;
  final String correctAnswerKey;
  final String? submittedAnswerKey;
  final String status; // 'correct', 'incorrect', 'unanswered'

  QuestionAnalysisItem({
    required this.questionId,
    required this.questionText,
    required this.options,
    required this.correctAnswerKey,
    this.submittedAnswerKey,
    required this.status,
  });

  factory QuestionAnalysisItem.fromJson(Map<String, dynamic> json) {
    return QuestionAnalysisItem(
      questionId: json['question_id'],
      questionText: json['question_text'],
      options: Map<String, dynamic>.from(json['options']),
      correctAnswerKey: json['correct_answer_key'],
      submittedAnswerKey: json['submitted_answer_key'],
      status: json['status'],
    );
  }
}

class ExamResult {
  final String examTitle;
  final num score;
  final num totalMarks;
  final num passingMarks;
  final String status; // 'Pass' or 'Fail'
  final int rank;
  final int totalRankedStudents;
  final num accuracy;
  final int totalQuestions;
  final int attemptedCount;
  final int correctCount;
  final int incorrectCount;
  final int unansweredCount;
  final int timeTakenSeconds;
  final List<QuestionAnalysisItem> questionAnalysis;

  ExamResult({
    required this.examTitle,
    required this.score,
    required this.totalMarks,
    required this.passingMarks,
    required this.status,
    required this.rank,
    required this.totalRankedStudents,
    required this.accuracy,
    required this.totalQuestions,
    required this.attemptedCount,
    required this.correctCount,
    required this.incorrectCount,
    required this.unansweredCount,
    required this.timeTakenSeconds,
    required this.questionAnalysis,
  });

  factory ExamResult.fromJson(Map<String, dynamic> json) {
    return ExamResult(
      examTitle: json['exam_title'],
      score: json['score'],
      totalMarks: json['total_marks'],
      passingMarks: json['passing_marks'],
      status: json['status'],
      rank: json['rank'],
      totalRankedStudents: json['total_ranked_students'],
      accuracy: json['accuracy'],
      totalQuestions: json['total_questions'],
      attemptedCount: json['attempted_count'],
      correctCount: json['correct_count'],
      incorrectCount: json['incorrect_count'],
      unansweredCount: json['unanswered_count'],
      timeTakenSeconds: json['time_taken_seconds'],
      questionAnalysis: (json['question_analysis'] as List)
          .map((item) => QuestionAnalysisItem.fromJson(item))
          .toList(),
    );
  }
}