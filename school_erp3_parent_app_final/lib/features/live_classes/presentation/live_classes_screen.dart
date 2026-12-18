import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:school_erp_parent_app/shared/widgets/main_scaffold.dart';
import 'package:school_erp_parent_app/shared/widgets/error_state_widget.dart';
import 'package:school_erp_parent_app/shared/widgets/app_skeletons.dart';
import 'package:school_erp_parent_app/core/config/app_theme.dart';
import '../data/models/live_class.dart';
import 'live_classes_controller.dart';
import 'package:intl/intl.dart';

class LiveClassesScreen extends ConsumerWidget {
  const LiveClassesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final stateAsync = ref.watch(liveClassesControllerProvider);

    return MainScaffold(
      title: 'Live Classes',
      body: stateAsync.when(
        loading: () => const AppListSkeleton(),
        error: (err, stack) => ErrorStateWidget(
          error: err,
          onRetry: () => ref.refresh(liveClassesControllerProvider.future),
        ),
        data: (state) {
          return RefreshIndicator(
            onRefresh: () => ref.refresh(liveClassesControllerProvider.future),
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                _buildSectionHeader('Active & Scheduled Classes', Colors.green.shade600, Icons.videocam),
                const SizedBox(height: 8),
                if (state.upcomingClasses.isEmpty)
                  _buildEmptyState('No active or scheduled classes found for your child.')
                else
                  ...state.upcomingClasses.map((c) => _LiveClassCard(liveClass: c, isUpcoming: true)),
                
                const SizedBox(height: 24),
                
                _buildSectionHeader('Past Classes Archive', Colors.grey.shade700, Icons.history),
                const SizedBox(height: 8),
                if (state.pastClasses.isEmpty)
                  _buildEmptyState('No past classes found.')
                else
                  ...state.pastClasses.map((c) => _LiveClassCard(liveClass: c, isUpcoming: false)),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildSectionHeader(String title, Color color, IconData icon) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: [
          Icon(icon, color: Colors.white, size: 20),
          const SizedBox(width: 8),
          Text(
            title,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
              fontSize: 16,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState(String message) {
    return Container(
      padding: const EdgeInsets.all(32),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.grey.shade300),
      ),
      child: Column(
        children: [
          Icon(Icons.videocam_off, size: 48, color: Colors.grey.shade400),
          const SizedBox(height: 16),
          Text(
            message,
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.grey.shade600),
          ),
        ],
      ),
    );
  }
}

class _LiveClassCard extends StatelessWidget {
  final LiveClass liveClass;
  final bool isUpcoming;

  const _LiveClassCard({required this.liveClass, required this.isUpcoming});

  Future<void> _launchUrl(String url) async {
    final uri = Uri.parse(url);
    if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
      throw 'Could not launch $url';
    }
  }

  @override
  Widget build(BuildContext context) {
    final dateFormat = DateFormat('dd MMM yyyy, hh:mm a');
    
    return Card(
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 8),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(8),
        side: BorderSide(color: Colors.grey.shade300),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        liveClass.title,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Subject: ${liveClass.subjectName}',
                        style: TextStyle(color: Colors.grey.shade700, fontSize: 13),
                      ),
                      Text(
                        'Teacher: ${liveClass.teacherName}',
                        style: TextStyle(color: Colors.grey.shade700, fontSize: 13),
                      ),
                    ],
                  ),
                ),
                if (isUpcoming && liveClass.status == 'live')
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.red.shade100,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.circle, color: Colors.red, size: 10),
                        SizedBox(width: 4),
                        Text(
                          'LIVE NOW',
                          style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold, fontSize: 10),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            const Divider(height: 1),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(Icons.calendar_today, size: 14, color: Colors.grey.shade600),
                          const SizedBox(width: 4),
                          Text(
                            dateFormat.format(liveClass.startTime),
                            style: TextStyle(color: Colors.grey.shade800, fontSize: 13),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          Icon(Icons.timer_outlined, size: 14, color: Colors.grey.shade600),
                          const SizedBox(width: 4),
                          Text(
                            'Duration: ${liveClass.durationMinutes} min',
                            style: TextStyle(color: Colors.grey.shade800, fontSize: 13),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                if (isUpcoming)
                  ElevatedButton.icon(
                    onPressed: liveClass.meetingLink != null ? () => _launchUrl(liveClass.meetingLink!) : null,
                    icon: const Icon(Icons.video_call),
                    label: const Text('Join'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.green.shade600,
                      foregroundColor: Colors.white,
                    ),
                  )
                else if (liveClass.recordingLink != null)
                  TextButton.icon(
                    onPressed: () => _launchUrl(liveClass.recordingLink!),
                    icon: const Icon(Icons.play_circle_outline),
                    label: const Text('Watch Recording'),
                  )
                else
                  Text(
                    'Not Available',
                    style: TextStyle(color: Colors.grey.shade500, fontSize: 13),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
