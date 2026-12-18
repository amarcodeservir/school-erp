// lib/features/ptm/data/models/ptm_models.dart

/// A single PTM invitation row shown in the meeting list.
class PtmMeetingListItem {
  final int? invitationId;
  final int meetingId;
  final String title;
  final String? description;
  final String? meetingDate;
  final String? startTime;
  final String? endTime;
  final String? mode; // 'offline' / 'online'
  final String? venue;
  final String? onlineLink;
  final String? status; // notified / in_progress / completed
  final String? className;
  final String? sectionName;
  final String? slotTime;
  final String? attendanceStatus;

  PtmMeetingListItem({
    required this.invitationId,
    required this.meetingId,
    required this.title,
    this.description,
    this.meetingDate,
    this.startTime,
    this.endTime,
    this.mode,
    this.venue,
    this.onlineLink,
    this.status,
    this.className,
    this.sectionName,
    this.slotTime,
    this.attendanceStatus,
  });

  factory PtmMeetingListItem.fromJson(Map<String, dynamic> json) {
    return PtmMeetingListItem(
      invitationId: json['invitation_id'] as int?,
      meetingId: json['meeting_id'] as int,
      title: (json['title'] ?? 'Parent–Teacher Meeting').toString(),
      description: json['description'] as String?,
      meetingDate: json['meeting_date'] as String?,
      startTime: json['start_time'] as String?,
      endTime: json['end_time'] as String?,
      mode: json['mode'] as String?,
      venue: json['venue'] as String?,
      onlineLink: json['online_link'] as String?,
      status: json['status'] as String?,
      className: json['class_name'] as String?,
      sectionName: json['section_name'] as String?,
      slotTime: json['slot_time'] as String?,
      attendanceStatus: json['attendance_status'] as String?,
    );
  }
}

/// A teacher remark that has been marked visible to the parent.
class PtmRemark {
  final int id;
  final String teacherName;
  final String? performanceRemark;
  final String? attendanceRemark;
  final String? behaviourRemark;
  final int? overallRating;

  PtmRemark({
    required this.id,
    required this.teacherName,
    this.performanceRemark,
    this.attendanceRemark,
    this.behaviourRemark,
    this.overallRating,
  });

  factory PtmRemark.fromJson(Map<String, dynamic> json) {
    return PtmRemark(
      id: json['id'] as int,
      teacherName: (json['teacher_name'] ?? 'Teacher').toString(),
      performanceRemark: json['performance_remark'] as String?,
      attendanceRemark: json['attendance_remark'] as String?,
      behaviourRemark: json['behaviour_remark'] as String?,
      overallRating: json['overall_rating'] as int?,
    );
  }
}

/// The parent's own feedback for a meeting, when already submitted.
class PtmFeedback {
  final int? rating;
  final String? comments;

  PtmFeedback({this.rating, this.comments});

  factory PtmFeedback.fromJson(Map<String, dynamic> json) {
    return PtmFeedback(
      rating: json['rating'] as int?,
      comments: json['comments'] as String?,
    );
  }
}

/// Full meeting detail: the meeting, visible remarks, and existing feedback.
class PtmMeetingDetail {
  final PtmMeetingListItem meeting;
  final List<PtmRemark> remarks;
  final PtmFeedback? feedback;

  PtmMeetingDetail({
    required this.meeting,
    required this.remarks,
    this.feedback,
  });

  factory PtmMeetingDetail.fromJson(Map<String, dynamic> json) {
    final meetingJson = Map<String, dynamic>.from(json['meeting'] as Map);
    // The detail endpoint nests the meeting under `meeting`; reuse the list
    // item shape, mapping `id` -> `meeting_id`.
    meetingJson['meeting_id'] = meetingJson['id'];

    final remarksRaw = (json['remarks'] as List?) ?? const [];
    final feedbackRaw = json['feedback'];

    return PtmMeetingDetail(
      meeting: PtmMeetingListItem.fromJson(meetingJson),
      remarks: remarksRaw
          .map((e) => PtmRemark.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList(),
      feedback: feedbackRaw is Map
          ? PtmFeedback.fromJson(Map<String, dynamic>.from(feedbackRaw))
          : null,
    );
  }
}
