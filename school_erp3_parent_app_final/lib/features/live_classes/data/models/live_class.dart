class LiveClass {
  final int id;
  final String title;
  final String subjectName;
  final String teacherName;
  final DateTime startTime;
  final int durationMinutes;
  final String status;
  final String? meetingLink;
  final String? recordingLink;
  final String? description;
  final String? provider;

  LiveClass({
    required this.id,
    required this.title,
    required this.subjectName,
    required this.teacherName,
    required this.startTime,
    required this.durationMinutes,
    required this.status,
    this.meetingLink,
    this.recordingLink,
    this.description,
    this.provider,
  });

  factory LiveClass.fromJson(Map<String, dynamic> json) {
    return LiveClass(
      id: json['id'] as int,
      title: json['title'] as String? ?? 'Untitled',
      subjectName: json['subject_name'] as String? ?? 'N/A',
      teacherName: json['teacher_name'] as String? ?? 'N/A',
      startTime: DateTime.parse(json['start_time'] as String).toLocal(),
      durationMinutes: json['duration_minutes'] as int? ?? 0,
      status: json['status'] as String? ?? 'unknown',
      meetingLink: json['meeting_link'] as String?,
      recordingLink: json['recording_link'] as String?,
      description: json['description'] as String?,
      provider: json['provider'] as String?,
    );
  }
}
