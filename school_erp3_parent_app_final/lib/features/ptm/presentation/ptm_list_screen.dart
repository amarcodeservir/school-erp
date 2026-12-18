// lib/features/ptm/presentation/ptm_list_screen.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:school_erp_parent_app/shared/widgets/main_scaffold.dart';
import 'package:school_erp_parent_app/shared/widgets/error_state_widget.dart';
import 'package:school_erp_parent_app/shared/widgets/empty_state_widget.dart';
import 'package:school_erp_parent_app/shared/widgets/app_skeletons.dart';
import '../data/models/ptm_models.dart';
import 'ptm_providers.dart';

class PtmListScreen extends ConsumerWidget {
  const PtmListScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(ptmMeetingsProvider);

    return MainScaffold(
      title: 'Parent–Teacher Meetings',
      body: state.when(
        loading: () => const AppListSkeleton(),
        error: (err, _) => ErrorStateWidget(
          error: err,
          onRetry: () => ref.refresh(ptmMeetingsProvider.future),
        ),
        data: (meetings) {
          if (meetings.isEmpty) {
            return const EmptyStateWidget(
              title: 'NO MEETINGS',
              message: 'There are no parent–teacher meetings scheduled yet.',
              icon: Icons.groups_2_outlined,
            );
          }

          return RefreshIndicator(
            onRefresh: () => ref.refresh(ptmMeetingsProvider.future),
            child: ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: meetings.length,
              separatorBuilder: (_, __) => const SizedBox(height: 12),
              itemBuilder: (context, index) =>
                  _PtmMeetingCard(meeting: meetings[index]),
            ),
          );
        },
      ),
    );
  }
}

class _PtmMeetingCard extends StatelessWidget {
  final PtmMeetingListItem meeting;

  const _PtmMeetingCard({required this.meeting});

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).primaryColor;
    final isOnline = (meeting.mode ?? '').toLowerCase() == 'online';

    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: () => context.push('/dashboard/ptm/${meeting.meetingId}'),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.grey.shade200, width: 1.5),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withAlpha((0.02 * 255).round()),
              blurRadius: 4,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  CircleAvatar(
                    backgroundColor: primary.withAlpha((0.1 * 255).round()),
                    radius: 18,
                    child: Icon(Icons.groups_2_rounded, color: primary, size: 18),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      meeting.title,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                        color: Color(0xFF1E293B),
                      ),
                    ),
                  ),
                  _StatusChip(status: meeting.status),
                ],
              ),
              const Divider(height: 24, thickness: 0.8),
              if (meeting.meetingDate != null)
                _iconRow(Icons.event_outlined, meeting.meetingDate!),
              if (meeting.startTime != null) ...[
                const SizedBox(height: 8),
                _iconRow(
                  Icons.access_time_rounded,
                  meeting.endTime != null
                      ? '${meeting.startTime} – ${meeting.endTime}'
                      : meeting.startTime!,
                ),
              ],
              const SizedBox(height: 8),
              _iconRow(
                isOnline ? Icons.videocam_outlined : Icons.location_on_outlined,
                isOnline
                    ? 'Online${meeting.onlineLink != null ? ' meeting' : ''}'
                    : (meeting.venue ?? 'At school'),
              ),
              if (meeting.slotTime != null) ...[
                const SizedBox(height: 8),
                _iconRow(Icons.schedule_rounded, 'Your slot: ${meeting.slotTime}'),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _iconRow(IconData icon, String text) {
    return Row(
      children: [
        Icon(icon, size: 16, color: const Color(0xFF64748B)),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            text,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: Color(0xFF1E293B),
            ),
          ),
        ),
      ],
    );
  }
}

class _StatusChip extends StatelessWidget {
  final String? status;

  const _StatusChip({required this.status});

  @override
  Widget build(BuildContext context) {
    final s = (status ?? 'notified').toLowerCase();
    Color fg = const Color(0xFF3B82F6);
    Color bg = const Color(0xFFDBEAFE);
    String label = 'Scheduled';

    if (s == 'completed') {
      fg = const Color(0xFF10B981);
      bg = const Color(0xFFD1FAE5);
      label = 'Completed';
    } else if (s == 'in_progress') {
      fg = const Color(0xFFF59E0B);
      bg = const Color(0xFFFEF3C7);
      label = 'In Progress';
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(20)),
      child: Text(
        label,
        style: TextStyle(color: fg, fontWeight: FontWeight.bold, fontSize: 10),
      ),
    );
  }
}
