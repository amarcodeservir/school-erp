import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:go_router/go_router.dart';
import 'package:school_erp_parent_app/shared/widgets/main_scaffold.dart';
import 'package:school_erp_parent_app/shared/widgets/error_state_widget.dart';
import 'package:school_erp_parent_app/shared/widgets/empty_state_widget.dart';
import 'package:school_erp_parent_app/shared/widgets/app_skeletons.dart';
import 'school_visit_controller.dart';

class SchoolVisitScreen extends ConsumerWidget {
  const SchoolVisitScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final visitsState = ref.watch(schoolVisitsProvider);

    return DefaultTabController(
      length: 2,
      child: MainScaffold(
        title: 'School Visits',
        bottom: TabBar(
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white.withAlpha((0.7 * 255).round()),
          indicatorColor: Colors.white,
          tabs: const [
            Tab(icon: Icon(Icons.directions_walk_rounded), text: 'Walk-ins'),
            Tab(icon: Icon(Icons.event_note_rounded), text: 'Appointments'),
          ],
        ),
        body: visitsState.when(
          loading: () => const AppListSkeleton(),
          error: (err, stack) => ErrorStateWidget(
            error: err,
            onRetry: () => ref.refresh(schoolVisitsProvider.future),
          ),
          data: (data) {
            final List walkIns = data['walk_ins'] ?? [];
            final List appointments = data['appointments'] ?? [];

            return TabBarView(
              children: [
                _WalkInsTab(walkIns: walkIns),
                _AppointmentsTab(appointments: appointments),
              ],
            );
          },
        ),
        floatingActionButton: FloatingActionButton(
          onPressed: () async {
            final result = await context.push('/dashboard/school-visits/schedule');
            if (result == true) {
              ref.invalidate(schoolVisitsProvider);
            }
          },
          backgroundColor: Theme.of(context).primaryColor,
          child: const Icon(Icons.add, color: Colors.white),
        ),
      ),
    );
  }
}

class _WalkInsTab extends StatelessWidget {
  final List walkIns;

  const _WalkInsTab({required this.walkIns});

  @override
  Widget build(BuildContext context) {
    if (walkIns.isEmpty) {
      return const EmptyStateWidget(
        title: 'NO WALK-INS',
        message: 'You have no recorded walk-in visits.',
        icon: Icons.calendar_today_outlined,
      );
    }

    return RefreshIndicator(
      onRefresh: () async {},
      child: ListView.separated(
        padding: const EdgeInsets.all(16),
        itemCount: walkIns.length,
        separatorBuilder: (context, index) => const SizedBox(height: 12),
        itemBuilder: (context, index) {
          final log = Map<String, dynamic>.from(walkIns[index]);
          final String visitorName = log['visitor_name'] ?? 'N/A';
          final String purpose = log['purpose'] ?? 'General visit';
          final String phone = log['phone'] ?? 'N/A';
          final String toMeet = log['person_to_meet'] ?? 'N/A';
          
          final String checkIn = log['in_time'] != null
              ? DateFormat('dd MMM yyyy, hh:mm a').format(DateTime.parse(log['in_time']))
              : 'N/A';
          final String checkOut = log['out_time'] != null
              ? DateFormat('dd MMM yyyy, hh:mm a').format(DateTime.parse(log['out_time']))
              : 'Not Checked Out';

          return Container(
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
                        backgroundColor: Theme.of(context).primaryColor.withAlpha((0.1 * 255).round()),
                        radius: 18,
                        child: Icon(Icons.directions_walk_rounded, color: Theme.of(context).primaryColor, size: 18),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              visitorName,
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 15,
                                color: Color(0xFF1E293B),
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Phone: $phone',
                              style: const TextStyle(fontSize: 12, color: Color(0xFF64748B)),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const Divider(height: 24, thickness: 0.8),
                  _buildDetailRow('Purpose of Visit', purpose),
                  const SizedBox(height: 6),
                  _buildDetailRow('Person to Meet', toMeet),
                  const SizedBox(height: 6),
                  _buildDetailRow('Check-in Time', checkIn),
                  const SizedBox(height: 6),
                  _buildDetailRow('Check-out Time', checkOut, isAccent: log['out_time'] == null),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildDetailRow(String label, String value, {bool isAccent = false}) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 120,
          child: Text(
            label,
            style: const TextStyle(fontSize: 12, color: Color(0xFF64748B), fontWeight: FontWeight.w600),
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.bold,
              color: isAccent ? const Color(0xFFBE123C) : const Color(0xFF1E293B),
            ),
          ),
        ),
      ],
    );
  }
}

class _AppointmentsTab extends StatelessWidget {
  final List appointments;

  const _AppointmentsTab({required this.appointments});

  @override
  Widget build(BuildContext context) {
    if (appointments.isEmpty) {
      return const EmptyStateWidget(
        title: 'NO APPOINTMENTS',
        message: 'You have no scheduled appointments.',
        icon: Icons.event_note_rounded,
      );
    }

    return RefreshIndicator(
      onRefresh: () async {},
      child: ListView.separated(
        padding: const EdgeInsets.all(16),
        itemCount: appointments.length,
        separatorBuilder: (context, index) => const SizedBox(height: 12),
        itemBuilder: (context, index) {
          final appt = Map<String, dynamic>.from(appointments[index]);
          final String visitorName = appt['visitor_name'] ?? 'N/A';
          final String purpose = appt['purpose'] ?? 'General discussion';
          final String personToMeet = appt['person_to_meet'] ?? 'N/A';
          final String status = (appt['status'] ?? 'scheduled').toString().toUpperCase();

          final String dateTimeStr = appt['appointment_datetime'] != null
              ? DateFormat('dd MMM yyyy, hh:mm a').format(DateTime.parse(appt['appointment_datetime']))
              : 'N/A';

          Color statusColor = const Color(0xFF3B82F6); // scheduled
          Color statusBg = const Color(0xFFDBEAFE);
          if (status == 'COMPLETED' || status == 'ARRIVED') {
            statusColor = const Color(0xFF10B981);
            statusBg = const Color(0xFFD1FAE5);
          } else if (status == 'CANCELLED') {
            statusColor = const Color(0xFFEF4444);
            statusBg = const Color(0xFFFEE2E2);
          }

          return Container(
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
                        backgroundColor: Theme.of(context).primaryColor.withAlpha((0.1 * 255).round()),
                        radius: 18,
                        child: Icon(Icons.calendar_month, color: Theme.of(context).primaryColor, size: 18),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              visitorName,
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 15,
                                color: Color(0xFF1E293B),
                              ),
                            ),
                          ],
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: statusBg,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          status,
                          style: TextStyle(
                            color: statusColor,
                            fontWeight: FontWeight.bold,
                            fontSize: 10,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const Divider(height: 24, thickness: 0.8),
                  Row(
                    children: [
                      const Icon(Icons.access_time_filled_rounded, size: 16, color: Color(0xFF64748B)),
                      const SizedBox(width: 8),
                      Text(
                        dateTimeStr,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF1E293B),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      const Icon(Icons.person, size: 16, color: Color(0xFF64748B)),
                      const SizedBox(width: 8),
                      Text(
                        'Meeting: $personToMeet',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                          color: Color(0xFF1E293B),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(Icons.chat_bubble_outline_rounded, size: 16, color: Color(0xFF64748B)),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          purpose,
                          style: const TextStyle(
                            fontSize: 12,
                            color: Color(0xFF64748B),
                            height: 1.3,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
