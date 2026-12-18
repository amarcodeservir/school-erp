// lib/features/ptm/presentation/ptm_detail_screen.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:school_erp_parent_app/shared/widgets/main_scaffold.dart';
import 'package:school_erp_parent_app/shared/widgets/error_state_widget.dart';
import 'package:school_erp_parent_app/shared/widgets/app_skeletons.dart';
import '../../../core/error/app_exception.dart';
import '../data/models/ptm_models.dart';
import 'ptm_providers.dart';

class PtmDetailScreen extends ConsumerWidget {
  final int meetingId;

  const PtmDetailScreen({super.key, required this.meetingId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(ptmMeetingDetailProvider(meetingId));

    return MainScaffold(
      title: 'Meeting Details',
      body: state.when(
        loading: () => const AppDetailSkeleton(),
        error: (err, _) => ErrorStateWidget(
          error: err,
          onRetry: () => ref.refresh(ptmMeetingDetailProvider(meetingId).future),
        ),
        data: (detail) => RefreshIndicator(
          onRefresh: () => ref.refresh(ptmMeetingDetailProvider(meetingId).future),
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              _MeetingHeader(meeting: detail.meeting),
              const SizedBox(height: 16),
              _RemarksSection(remarks: detail.remarks),
              const SizedBox(height: 16),
              _FeedbackSection(meetingId: meetingId, existing: detail.feedback),
            ],
          ),
        ),
      ),
    );
  }
}

class _Card extends StatelessWidget {
  final Widget child;
  const _Card({required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.shade200, width: 1.5),
      ),
      child: Padding(padding: const EdgeInsets.all(16), child: child),
    );
  }
}

class _MeetingHeader extends StatelessWidget {
  final PtmMeetingListItem meeting;
  const _MeetingHeader({required this.meeting});

  @override
  Widget build(BuildContext context) {
    final isOnline = (meeting.mode ?? '').toLowerCase() == 'online';
    return _Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            meeting.title,
            style: const TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 18,
              color: Color(0xFF1E293B),
            ),
          ),
          if (meeting.description != null && meeting.description!.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              meeting.description!,
              style: const TextStyle(fontSize: 13, color: Color(0xFF64748B), height: 1.4),
            ),
          ],
          const Divider(height: 24, thickness: 0.8),
          if (meeting.meetingDate != null)
            _row(Icons.event_outlined, meeting.meetingDate!),
          if (meeting.startTime != null)
            _row(
              Icons.access_time_rounded,
              meeting.endTime != null
                  ? '${meeting.startTime} – ${meeting.endTime}'
                  : meeting.startTime!,
            ),
          _row(
            isOnline ? Icons.videocam_outlined : Icons.location_on_outlined,
            isOnline ? (meeting.onlineLink ?? 'Online meeting') : (meeting.venue ?? 'At school'),
          ),
          if (meeting.slotTime != null)
            _row(Icons.schedule_rounded, 'Your slot: ${meeting.slotTime}'),
        ],
      ),
    );
  }

  Widget _row(IconData icon, String text) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, size: 16, color: const Color(0xFF64748B)),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                text,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF1E293B),
                ),
              ),
            ),
          ],
        ),
      );
}

class _RemarksSection extends StatelessWidget {
  final List<PtmRemark> remarks;
  const _RemarksSection({required this.remarks});

  @override
  Widget build(BuildContext context) {
    if (remarks.isEmpty) {
      return _Card(
        child: Row(
          children: const [
            Icon(Icons.rate_review_outlined, color: Color(0xFF94A3B8)),
            SizedBox(width: 12),
            Expanded(
              child: Text(
                'No teacher remarks have been shared yet.',
                style: TextStyle(fontSize: 13, color: Color(0xFF64748B)),
              ),
            ),
          ],
        ),
      );
    }

    return _Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Teacher Remarks',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: Color(0xFF1E293B)),
          ),
          const SizedBox(height: 12),
          for (final r in remarks) _remarkBlock(context, r),
        ],
      ),
    );
  }

  Widget _remarkBlock(BuildContext context, PtmRemark r) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.person_outline, size: 16, color: Color(0xFF475569)),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  r.teacherName,
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Color(0xFF1E293B)),
                ),
              ),
              if (r.overallRating != null) _StarRow(rating: r.overallRating!),
            ],
          ),
          if ((r.performanceRemark ?? '').isNotEmpty) _line('Performance', r.performanceRemark!),
          if ((r.attendanceRemark ?? '').isNotEmpty) _line('Attendance', r.attendanceRemark!),
          if ((r.behaviourRemark ?? '').isNotEmpty) _line('Behaviour', r.behaviourRemark!),
        ],
      ),
    );
  }

  Widget _line(String label, String value) => Padding(
        padding: const EdgeInsets.only(top: 8),
        child: RichText(
          text: TextSpan(
            style: const TextStyle(fontSize: 12, color: Color(0xFF334155), height: 1.4),
            children: [
              TextSpan(text: '$label: ', style: const TextStyle(fontWeight: FontWeight.bold)),
              TextSpan(text: value),
            ],
          ),
        ),
      );
}

class _StarRow extends StatelessWidget {
  final int rating;
  const _StarRow({required this.rating});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(
        5,
        (i) => Icon(
          i < rating ? Icons.star_rounded : Icons.star_outline_rounded,
          size: 16,
          color: const Color(0xFFF59E0B),
        ),
      ),
    );
  }
}

/// Feedback form: rating (1–5) + optional comments. Submits via the repository
/// and surfaces any failure as a typed [AppException] message.
class _FeedbackSection extends ConsumerStatefulWidget {
  final int meetingId;
  final PtmFeedback? existing;

  const _FeedbackSection({required this.meetingId, this.existing});

  @override
  ConsumerState<_FeedbackSection> createState() => _FeedbackSectionState();
}

class _FeedbackSectionState extends ConsumerState<_FeedbackSection> {
  late int _rating;
  late final TextEditingController _comments;
  bool _submitting = false;

  @override
  void initState() {
    super.initState();
    _rating = widget.existing?.rating ?? 0;
    _comments = TextEditingController(text: widget.existing?.comments ?? '');
  }

  @override
  void dispose() {
    _comments.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_rating == 0 && _comments.text.trim().isEmpty) {
      _snack('Please add a rating or a comment before submitting.', isError: true);
      return;
    }

    setState(() => _submitting = true);
    try {
      final message = await ref.read(ptmRepositoryProvider).submitFeedback(
            studentId: _studentId(),
            meetingId: widget.meetingId,
            rating: _rating == 0 ? null : _rating,
            comments: _comments.text.trim().isEmpty ? null : _comments.text.trim(),
          );
      if (!mounted) return;
      _snack(message);
      ref.invalidate(ptmMeetingDetailProvider(widget.meetingId));
    } on AppException catch (e) {
      if (mounted) _snack(e.message, isError: true);
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  int _studentId() => ref.read(ptmActiveStudentIdProvider);

  void _snack(String text, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(text),
        backgroundColor: isError ? const Color(0xFFDC2626) : const Color(0xFF16A34A),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).primaryColor;
    return _Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            widget.existing != null ? 'Your Feedback' : 'Share Your Feedback',
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: Color(0xFF1E293B)),
          ),
          const SizedBox(height: 12),
          Row(
            children: List.generate(5, (i) {
              final value = i + 1;
              return IconButton(
                visualDensity: VisualDensity.compact,
                onPressed: _submitting ? null : () => setState(() => _rating = value),
                icon: Icon(
                  value <= _rating ? Icons.star_rounded : Icons.star_outline_rounded,
                  color: const Color(0xFFF59E0B),
                  size: 32,
                ),
              );
            }),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _comments,
            enabled: !_submitting,
            maxLines: 4,
            maxLength: 2000,
            decoration: InputDecoration(
              hintText: 'Add a comment for the school (optional)…',
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
            ),
          ),
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: _submitting ? null : _submit,
              style: ElevatedButton.styleFrom(
                backgroundColor: primary,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              icon: _submitting
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                    )
                  : const Icon(Icons.send_rounded, size: 18),
              label: Text(widget.existing != null ? 'Update Feedback' : 'Submit Feedback'),
            ),
          ),
        ],
      ),
    );
  }
}
