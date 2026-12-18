// lib/features/homework/data/models/homework.dart
class Submission {
  final String submittedAt;
  final String fileUrl;
  final String status; // 'Evaluated' or 'Submitted'
  final num? marks;
  final String? remarks;

  Submission({
    required this.submittedAt,
    required this.fileUrl,
    required this.status,
    this.marks,
    this.remarks,
  });

  factory Submission.fromJson(Map<String, dynamic> json) {
    return Submission(
      submittedAt: json['submitted_at'],
      fileUrl: json['file_url'],
      status: json['status'],
      marks: json['marks'],
      remarks: json['remarks'],
    );
  }
}

class Homework {
  final int id;
  final String title;
  final String subject;
  final String teacher;
  final String? descriptionHtml;
  final String? descriptionPreview;
  final String dueDate;
  final String? fileUrl;
  final Submission? submission;

  Homework({
    required this.id,
    required this.title,
    required this.subject,
    required this.teacher,
    this.descriptionHtml,
    this.descriptionPreview,
    required this.dueDate,
    this.fileUrl,
    this.submission,
  });

  factory Homework.fromJson(Map<String, dynamic> json) {
    return Homework(
      id: json['id'],
      title: json['title'],
      subject: json['subject'],
      teacher: json['teacher'],
      descriptionHtml: json['description_html'],
      descriptionPreview: json['description_preview'],
      dueDate: json['due_date'],
      fileUrl: json['file_url'],
      submission: json['submission'] != null
          ? Submission.fromJson(json['submission'])
          : null,
    );
  }
}