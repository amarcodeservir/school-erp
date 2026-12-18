class CbcAssessmentRecord {
  final int id;
  final String? subjectName;
  final String? strandName;
  final String? subStrandName;
  final int rating;
  final String? teacherComment;
  final String? assessedAt;

  CbcAssessmentRecord({
    required this.id,
    this.subjectName,
    this.strandName,
    this.subStrandName,
    required this.rating,
    this.teacherComment,
    this.assessedAt,
  });

  factory CbcAssessmentRecord.fromJson(Map<String, dynamic> json) {
    return CbcAssessmentRecord(
      id: json['id'] as int,
      subjectName: json['subject_name'] as String?,
      strandName: json['strand_name'] as String?,
      subStrandName: json['sub_strand_name'] as String?,
      rating: json['rating'] as int? ?? 0,
      teacherComment: json['teacher_comment'] as String?,
      assessedAt: json['assessed_at'] as String?,
    );
  }
}
