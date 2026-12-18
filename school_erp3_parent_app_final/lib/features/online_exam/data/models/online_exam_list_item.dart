// lib/features/online_exam/data/models/online_exam_list_item.dart
class OnlineExamListItem {
  final int id;
  final String title;
  final String subjectName;
  final DateTime startTime;
  final DateTime endTime;
  final int durationMinutes;
  final String status; // 'upcoming', 'active', 'completed'
  final String? attemptStatus; // 'in-progress', 'completed', or null
  final int? attemptId;

  OnlineExamListItem({
    required this.id,
    required this.title,
    required this.subjectName,
    required this.startTime,
    required this.endTime,
    required this.durationMinutes,
    required this.status,
    this.attemptStatus,
    this.attemptId,
  });

  factory OnlineExamListItem.fromJson(Map<String, dynamic> json) {
    return OnlineExamListItem(
      id: json['id'],
      title: json['title'],
      subjectName: json['subject_name'],
      startTime: DateTime.parse(json['start_time']),
      endTime: DateTime.parse(json['end_time']),
      durationMinutes: json['duration_minutes'],
      status: json['status'],
      attemptStatus: json['attempt_status'],
      attemptId: json['attempt_id'],
    );
  }
}