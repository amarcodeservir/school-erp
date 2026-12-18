import '../../../core/api/api_client.dart';
import '../../../core/api/response_parser.dart';
import 'models/exam_question.dart';
import 'models/exam_result.dart';
import 'models/online_exam_list_item.dart';

class OnlineExamRepository {
  final ApiClient _apiClient = ApiClient.instance;

  /// Fetches the list of available online exams for the student.
  Future<List<OnlineExamListItem>> getExams({required int studentId}) async {
    final response = await _apiClient.dio.get(
      '/parent/online-exams',
      queryParameters: {'student_id': studentId},
    );
    return ResponseParser.dataList(response)
        .map((e) => OnlineExamListItem.fromJson(e))
        .toList();
  }

  /// Starts or resumes an exam, fetching questions, timer, and saved answers.
  Future<Map<String, dynamic>> startExam({required int studentId, required int examId}) async {
    final response = await _apiClient.dio.get(
      '/parent/online-exams/start/$examId',
      queryParameters: {'student_id': studentId},
    );
    return ResponseParser.asMap(response); // Returns the full payload from the API
  }

  /// CRUCIAL: Saves a single answer to the server in the background.
  Future<void> saveAnswer({
    required int studentId,
    required int examId,
    required int questionId,
    required String? answerKey,
  }) async {
    // This is a "fire-and-forget" call, we don't need to process the response.
    await _apiClient.dio.post(
      '/parent/online-exams/save-answer',
      data: {
        'student_id': studentId,
        'online_exam_id': examId,
        'question_bank_id': questionId,
        'answer_key': answerKey,
      },
    );
  }

  /// Submits all the final answers to the server.
  Future<Map<String, dynamic>> submitExam({
    required int studentId,
    required int examId,
    required Map<String, String?> answers,
  }) async {
    final response = await _apiClient.dio.post(
      '/parent/online-exams/submit/$examId',
      data: {
        'student_id': studentId,
        'answers': answers,
      },
    );
    return ResponseParser.asMap(response);
  }

  /// Fetches the detailed result of a completed exam attempt.
  Future<ExamResult> getResult({required int studentId, required int attemptId}) async {
    final response = await _apiClient.dio.get(
      '/parent/online-exams/result/$attemptId',
      queryParameters: {'student_id': studentId},
    );
    return ExamResult.fromJson(ResponseParser.asMap(response));
  }
}