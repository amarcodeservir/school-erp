// lib/features/lesson_planner/data/models/lesson_plan.dart

/// Syllabus-coverage rollup for one lesson plan.
class LessonPlanCoverage {
  final int total;
  final int covered;
  final int partial;
  final int notCovered;
  final int percent;

  LessonPlanCoverage({
    required this.total,
    required this.covered,
    required this.partial,
    required this.notCovered,
    required this.percent,
  });

  factory LessonPlanCoverage.fromJson(Map<String, dynamic> json) {
    int toInt(dynamic v) => v == null ? 0 : (v is int ? v : int.tryParse(v.toString()) ?? 0);
    return LessonPlanCoverage(
      total: toInt(json['total']),
      covered: toInt(json['covered']),
      partial: toInt(json['partial']),
      notCovered: toInt(json['not_covered']),
      percent: toInt(json['percent']),
    );
  }
}

/// A single planned topic and how far it has been covered.
class LessonPlanTopic {
  final String topicText;
  final String coverageStatus; // covered / partial / not_covered / pending
  final String? coveredOn;

  LessonPlanTopic({
    required this.topicText,
    required this.coverageStatus,
    this.coveredOn,
  });

  factory LessonPlanTopic.fromJson(Map<String, dynamic> json) {
    return LessonPlanTopic(
      topicText: (json['topic_text'] ?? '').toString(),
      coverageStatus: (json['coverage_status'] ?? 'pending').toString(),
      coveredOn: json['covered_on'] as String?,
    );
  }
}

/// An approved (published) weekly lesson plan for the child's class.
class LessonPlanItem {
  final int id;
  final String? title;
  final String? subjectName;
  final String? teacherName;
  final String? weekStartDate;
  final String? weekEndDate;
  final String? learningObjectives;
  final List<String> teachingMethods;
  final List<String> teachingAids;
  final String? homeworkPlanned;
  final int? plannedPeriods;
  final LessonPlanCoverage coverage;
  final List<LessonPlanTopic> topics;

  LessonPlanItem({
    required this.id,
    this.title,
    this.subjectName,
    this.teacherName,
    this.weekStartDate,
    this.weekEndDate,
    this.learningObjectives,
    required this.teachingMethods,
    required this.teachingAids,
    this.homeworkPlanned,
    this.plannedPeriods,
    required this.coverage,
    required this.topics,
  });

  factory LessonPlanItem.fromJson(Map<String, dynamic> json) {
    List<String> strList(dynamic v) => v is List
        ? v.map((e) => e.toString()).where((e) => e.isNotEmpty).toList()
        : const [];

    final topicsRaw = (json['topics'] as List?) ?? const [];

    return LessonPlanItem(
      id: json['id'] as int,
      title: json['title'] as String?,
      subjectName: json['subject_name'] as String?,
      teacherName: json['teacher_name'] as String?,
      weekStartDate: json['week_start_date'] as String?,
      weekEndDate: json['week_end_date'] as String?,
      learningObjectives: json['learning_objectives'] as String?,
      teachingMethods: strList(json['teaching_methods']),
      teachingAids: strList(json['teaching_aids']),
      homeworkPlanned: json['homework_planned'] as String?,
      plannedPeriods: json['planned_periods'] is int
          ? json['planned_periods'] as int
          : int.tryParse('${json['planned_periods']}'),
      coverage: LessonPlanCoverage.fromJson(
        Map<String, dynamic>.from(json['coverage'] as Map? ?? const {}),
      ),
      topics: topicsRaw
          .map((e) => LessonPlanTopic.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList(),
    );
  }

  String get weekLabel {
    if (weekStartDate == null && weekEndDate == null) return '';
    if (weekEndDate == null) return weekStartDate!;
    return '$weekStartDate – $weekEndDate';
  }
}
