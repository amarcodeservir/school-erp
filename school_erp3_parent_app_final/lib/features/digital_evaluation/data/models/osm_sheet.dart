// lib/features/digital_evaluation/data/models/osm_sheet.dart

/// One published, finalized OSM (digital-evaluation) answer sheet for a child.
class OsmSheetListItem {
  final int id;
  final String title;
  final String? subjectName;
  final String? className;
  final double? totalScore;
  final double? totalMarks;
  final String? status;
  final String? evaluatedAt;

  OsmSheetListItem({
    required this.id,
    required this.title,
    this.subjectName,
    this.className,
    this.totalScore,
    this.totalMarks,
    this.status,
    this.evaluatedAt,
  });

  factory OsmSheetListItem.fromJson(Map<String, dynamic> json) {
    double? toDouble(dynamic v) =>
        v == null ? null : (v is num ? v.toDouble() : double.tryParse(v.toString()));

    return OsmSheetListItem(
      id: json['id'] as int,
      title: (json['title'] ?? 'Answer Sheet').toString(),
      subjectName: json['subject_name'] as String?,
      className: json['class_name'] as String?,
      totalScore: toDouble(json['total_score']),
      totalMarks: toDouble(json['total_marks']),
      status: json['status'] as String?,
      evaluatedAt: json['evaluated_at'] as String?,
    );
  }

  /// "18 / 25" style score label, or null when score isn't available.
  String? get scoreLabel {
    if (totalScore == null) return null;
    final score = _trim(totalScore!);
    if (totalMarks == null) return score;
    return '$score / ${_trim(totalMarks!)}';
  }

  static String _trim(double v) =>
      v == v.roundToDouble() ? v.toInt().toString() : v.toString();
}
