/// One published continuous-assessment result for the active child.
///
/// Mirrors the JSON from Api/V1/Parent/AssessmentController@index. Only
/// published sittings are ever returned, so everything here is parent-visible.
class AssessmentResultRecord {
  final int id;
  final String? assessment;
  final String? type;
  final String? subject;
  final String? date;
  final bool absent;
  final double? marksObtained;
  final double? totalMarks;
  final double? percentage;
  final bool? passed;
  final String? remarks;

  AssessmentResultRecord({
    required this.id,
    this.assessment,
    this.type,
    this.subject,
    this.date,
    this.absent = false,
    this.marksObtained,
    this.totalMarks,
    this.percentage,
    this.passed,
    this.remarks,
  });

  static double? _toDouble(dynamic v) =>
      v == null ? null : (v is num ? v.toDouble() : double.tryParse('$v'));

  factory AssessmentResultRecord.fromJson(Map<String, dynamic> json) {
    return AssessmentResultRecord(
      id: json['id'] as int? ?? 0,
      assessment: json['assessment'] as String?,
      type: json['type'] as String?,
      subject: json['subject'] as String?,
      date: json['date'] as String?,
      absent: json['absent'] == true,
      marksObtained: _toDouble(json['marks_obtained']),
      totalMarks: _toDouble(json['total_marks']),
      percentage: _toDouble(json['percentage']),
      passed: json['passed'] as bool?,
      remarks: json['remarks'] as String?,
    );
  }
}
