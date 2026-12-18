import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:school_erp_parent_app/shared/widgets/main_scaffold.dart';
import 'package:school_erp_parent_app/shared/widgets/error_state_widget.dart';
import 'package:school_erp_parent_app/shared/widgets/app_skeletons.dart';
import 'attendance_controller.dart';

class AttendanceScreen extends ConsumerStatefulWidget {
  const AttendanceScreen({super.key});

  @override
  ConsumerState<AttendanceScreen> createState() => _AttendanceScreenState();
}

class _AttendanceScreenState extends ConsumerState<AttendanceScreen> {
  late DateTime _currentDate;

  @override
  void initState() {
    super.initState();
    _currentDate = DateTime.now();
  }

  void _changeMonth(int monthIncrement) {
    setState(() {
      _currentDate = DateTime(_currentDate.year, _currentDate.month + monthIncrement, 1);
    });
    ref.read(attendanceControllerProvider.notifier).fetchAttendanceForMonth(_currentDate);
  }

  @override
  Widget build(BuildContext context) {
    final attendanceState = ref.watch(attendanceControllerProvider);

    return MainScaffold(
      title: 'Attendance History',
      body: attendanceState.when(
        loading: () => const AppListSkeleton(),
        error: (err, stack) => ErrorStateWidget(
          error: err,
          onRetry: () => ref.read(attendanceControllerProvider.notifier).fetchAttendanceForMonth(_currentDate),
        ),
        data: (attendanceData) {
          final daysData = attendanceData['days'] as Map<String, dynamic>;
          final summaryData = attendanceData['summary'] as Map<String, dynamic>;
          
          final daysInMonth = DateTime(_currentDate.year, _currentDate.month + 1, 0).day;
          final firstDayOfMonth = DateTime(_currentDate.year, _currentDate.month, 1).weekday % 7;

          return Column(
            children: [
              // 1. Dashboard Metrics at the Top
              _AttendanceDashboard(
                summary: summaryData,
                overallPercentage: (attendanceData['overall_percentage'] as num?)?.toDouble() ?? 0.0,
                presentDays: (attendanceData['overall_present_days'] as num?) ?? 0,
                totalDays: (attendanceData['overall_total_days'] as num?) ?? 0,
              ),
              
              // 2. Month Navigation Card
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: Card(
                  elevation: 0,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15), side: BorderSide(color: Colors.grey.shade200)),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      IconButton(icon: Icon(Icons.chevron_left, color: Colors.blue.shade800), onPressed: () => _changeMonth(-1)),
                      Text(
                        DateFormat('MMMM yyyy').format(_currentDate),
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold, letterSpacing: -0.5),
                      ),
                      IconButton(icon: Icon(Icons.chevron_right, color: Colors.blue.shade800), onPressed: () => _changeMonth(1)),
                    ],
                  ),
                ),
              ),

              // 3. Main Calendar Card
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16.0),
                  child: Card(
                    elevation: 4,
                    shadowColor: Colors.black12,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                    child: Column(
                      children: [
                        const SizedBox(height: 16),
                        // Day Headers
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceAround,
                          children: ['Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat']
                              .map((day) => Expanded(
                                    child: Center(child: Text(day, style: TextStyle(fontWeight: FontWeight.bold, fontSize: Theme.of(context).textTheme.bodyMedium?.fontSize, color: Colors.grey))),
                                  ))
                              .toList(),
                        ),
                        const Padding(padding: EdgeInsets.symmetric(horizontal: 16), child: Divider()),
                        Expanded(
                          child: GridView.builder(
                            padding: const EdgeInsets.all(8.0),
                            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: 7,
                              childAspectRatio: 0.9,
                            ),
                            itemCount: daysInMonth + firstDayOfMonth,
                            itemBuilder: (context, index) {
                              if (index < firstDayOfMonth) return const SizedBox.shrink();
                              final day = index - firstDayOfMonth + 1;
                              final dayData = daysData[day.toString()] ?? {'status': 'N/A'};
                              return _buildCalendarCell(day, dayData);
                            },
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),

              // 4. Compact Legend
              Padding(
                padding: const EdgeInsets.all(16.0),
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      _LegendDot(color: Colors.green, label: 'Present'),
                      const SizedBox(width: 12),
                      _LegendDot(color: Colors.red, label: 'Absent'),
                      const SizedBox(width: 12),
                      _LegendDot(color: Colors.purple, label: 'Half Day'),
                      const SizedBox(width: 12),
                      _LegendDot(color: Colors.orange, label: 'Late'),
                    ],
                  ),
                ),
              )
            ],
          );
        },
      ),
    );
  }

  Widget _buildCalendarCell(int day, dynamic dayData) {
    if (dayData is String) dayData = {'status': dayData};
    final String statusRaw = dayData['status'] ?? 'N/A';
    final String status = statusRaw.toLowerCase();

    Color color = Colors.transparent;
    Color textColor = Colors.black87;
    
    switch (status) {
      case 'present': color = Colors.green; break;
      case 'absent': color = Colors.red; break;
      case 'late': color = Colors.orange; break;
      case 'half day':
      case 'half_day': color = Colors.purple; break;
      case 'holiday': color = Colors.blue; break;
    }

    return InkWell(
      onTap: () => _showDayDetails(day, dayData),
      child: Container(
        margin: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          color: color.withOpacity(0.08),
          borderRadius: BorderRadius.circular(12),
          border: color != Colors.transparent ? Border.all(color: color.withOpacity(0.5), width: 1.5) : Border.all(color: Colors.grey.shade100),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(day.toString(), style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: color == Colors.transparent ? textColor : color)),  // titleMedium size
            if (color != Colors.transparent)
              Container(margin: const EdgeInsets.only(top: 2), width: 4, height: 4, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
          ],
        ),
      ),
    );
  }

  void _showDayDetails(int day, dynamic dayData) {
    if (dayData is String) dayData = {'status': dayData};
    final status = dayData['status'] ?? 'N/A';
    final punchIn = dayData['punch_in'];
    final punchOut = dayData['punch_out'];
    final method = dayData['method'];

    showModalBottomSheet(
      context: context,
      useSafeArea: true,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
          ),
          padding: EdgeInsets.only(left: 24, right: 24, top: 12, bottom: MediaQuery.of(context).padding.bottom + 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(width: 48, height: 5, decoration: BoxDecoration(color: Colors.grey.shade300, borderRadius: BorderRadius.circular(10))),
              const SizedBox(height: 24),
              // Header Row
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Attendance Details', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.grey.shade500, letterSpacing: 0.5)),
                      const SizedBox(height: 4),
                      Text(
                        '$day ${DateFormat('MMM yyyy').format(_currentDate)}',
                        style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: Colors.black87),
                      ),
                    ],
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    decoration: BoxDecoration(
                      color: _getColorForStatus(status).withOpacity(0.12),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: _getColorForStatus(status).withOpacity(0.5), width: 1.5),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(status.toLowerCase() == 'present' ? Icons.check_circle : status.toLowerCase() == 'absent' ? Icons.cancel : Icons.info, color: _getColorForStatus(status), size: 16),
                        const SizedBox(width: 6),
                        Text(
                          status.toUpperCase(),
                          style: TextStyle(color: _getColorForStatus(status), fontWeight: FontWeight.bold, fontSize: 13, letterSpacing: 0.5),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              // Main Data Card
              if (punchIn != null || punchOut != null) ...[
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(color: Colors.grey.shade50, borderRadius: BorderRadius.circular(24), border: Border.all(color: Colors.grey.shade200)),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceAround,
                        children: [
                          if (punchIn != null) _TimelineItem(icon: Icons.login_rounded, label: 'PUNCH IN', time: punchIn, color: Colors.green),
                          if (punchIn != null && punchOut != null) Container(width: 1, height: 40, color: Colors.grey.shade300),
                          if (punchOut != null) _TimelineItem(icon: Icons.logout_rounded, label: 'PUNCH OUT', time: punchOut, color: Colors.red),
                        ],
                      ),
                      const Padding(padding: EdgeInsets.symmetric(vertical: 20), child: Divider(height: 1)),
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(color: Colors.blue.withOpacity(0.12), shape: BoxShape.circle),
                            child: Icon(method?.toString().toLowerCase() == 'biometric' ? Icons.fingerprint : Icons.edit_document, color: Colors.blue.shade700, size: 22),
                          ),
                          const SizedBox(width: 16),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('MARKING METHOD', style: TextStyle(fontSize: 11, color: Colors.grey.shade500, fontWeight: FontWeight.bold, letterSpacing: 0.5)),
                              const SizedBox(height: 2),
                              Text(method ?? 'Manual Entry', style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: Colors.black87)),
                            ],
                          )
                        ],
                      ),
                    ],
                  ),
                ),
              ] else ...[
                // Empty State Card
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(vertical: 32, horizontal: 20),
                  decoration: BoxDecoration(
                    color: Colors.grey.shade50,
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(color: Colors.grey.shade200),
                  ),
                  child: Column(
                    children: [
                      Icon(Icons.event_busy_rounded, color: Colors.grey.shade300, size: 56),
                      const SizedBox(height: 16),
                      Text('No Logs Available', style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: Colors.grey.shade700)),
                      const SizedBox(height: 4),
                      Text('There is no detailed punch data for this day.', style: TextStyle(fontSize: 14, color: Colors.grey.shade500)),
                    ],
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }

  Color _getColorForStatus(String status) {
    switch (status.toLowerCase()) {
      case 'present': return Colors.green;
      case 'absent': return Colors.red;
      case 'late': return Colors.orange;
      case 'half day': 
      case 'half_day': return Colors.purple;
      case 'holiday': return Colors.blue;
      default: return Colors.grey;
    }
  }
}

// --- NEW PROFESSIONAL DASHBOARD WIDGET ---
class _AttendanceDashboard extends StatelessWidget {
  final Map<String, dynamic> summary;
  final double overallPercentage;
  final num presentDays;
  final num totalDays;
  
  const _AttendanceDashboard({
    required this.summary, 
    required this.overallPercentage,
    required this.presentDays,
    required this.totalDays,
  });

  @override
  Widget build(BuildContext context) {
    // Format the present days nicely (e.g. 42 or 42.5)
    final formattedPresent = presentDays % 1 == 0 ? presentDays.toInt().toString() : presentDays.toString();
    
    return Column(
      children: [
        // Overall Percentage Card
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: LinearGradient(colors: [Colors.blue.shade700, Colors.blue.shade900]),
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(color: Colors.blue.withOpacity(0.3), blurRadius: 8, offset: const Offset(0, 4)),
              ],
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(color: Colors.white.withOpacity(0.2), shape: BoxShape.circle),
                  child: const Icon(Icons.analytics_outlined, color: Colors.white, size: 32),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Overall Attendance', style: TextStyle(color: Colors.white70, fontSize: 13, fontWeight: FontWeight.bold, letterSpacing: 0.5)),
                      const SizedBox(height: 4),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text('${overallPercentage.toStringAsFixed(1)}%', style: const TextStyle(color: Colors.white, fontSize: 28, fontWeight: FontWeight.w900, height: 1)),
                          const SizedBox(width: 12),
                          Padding(
                            padding: const EdgeInsets.only(bottom: 4),
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                              decoration: BoxDecoration(
                                color: Colors.white.withOpacity(0.15),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Text(
                                '$formattedPresent / ${totalDays.toInt()} Days', 
                                style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold)
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(4),
                        child: LinearProgressIndicator(
                          value: overallPercentage / 100,
                          backgroundColor: Colors.white.withOpacity(0.2),
                          valueColor: AlwaysStoppedAnimation<Color>(
                            overallPercentage >= 75 ? Colors.greenAccent : (overallPercentage >= 50 ? Colors.orangeAccent : Colors.redAccent)
                          ),
                          minHeight: 6,
                        ),
                      )
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        
        // Monthly Summary Cards
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                SizedBox(width: 85, child: _DashboardCard(label: 'Present', value: summary['present'] ?? 0, color: Colors.green, icon: Icons.check_circle_outline)),
                SizedBox(width: 85, child: _DashboardCard(label: 'Absent', value: summary['absent'] ?? 0, color: Colors.red, icon: Icons.cancel_outlined)),
                SizedBox(width: 85, child: _DashboardCard(label: 'Half Day', value: summary['half_day'] ?? 0, color: Colors.purple, icon: Icons.timelapse)),
                SizedBox(width: 85, child: _DashboardCard(label: 'Late', value: summary['late'] ?? 0, color: Colors.orange, icon: Icons.access_time)),
                SizedBox(width: 85, child: _DashboardCard(label: 'Holidays', value: summary['holiday'] ?? 0, color: Colors.blue, icon: Icons.calendar_today_outlined)),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _DashboardCard extends StatelessWidget {
  final String label;
  final int value;
  final Color color;
  final IconData icon;

  const _DashboardCard({required this.label, required this.value, required this.color, required this.icon});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 4),
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
      decoration: BoxDecoration(
        color: color.withOpacity(0.05),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withOpacity(0.15)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 18),
          const SizedBox(height: 8),
          Text(
            value.toString(),
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: color, height: 1),  // intentionally larger for dashboard metric
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: TextStyle(fontSize: Theme.of(context).textTheme.labelSmall?.fontSize, color: Colors.grey, fontWeight: FontWeight.w600, height: 1),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}

class _TimelineItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final String time;
  final Color color;

  const _TimelineItem({required this.icon, required this.label, required this.time, required this.color});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Icon(icon, color: color, size: 28),
        const SizedBox(height: 8),
        Text(label, style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Colors.grey.shade400)),  // labelSmall
        Text(time, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),  // matches dashboard metric size
      ],
    );
  }
}

class _LegendDot extends StatelessWidget {
  final Color color;
  final String label;
  const _LegendDot({required this.color, required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(width: 8, height: 8, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
        const SizedBox(width: 6),
        Text(label, style: TextStyle(fontSize: Theme.of(context).textTheme.bodySmall?.fontSize, color: Colors.grey)),
      ],
    );
  }
}

class _LegendItem extends StatelessWidget {
  final Color color;
  final String text;
  const _LegendItem({required this.color, required this.text});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(width: 16, height: 16, color: color),
        const SizedBox(width: 4),
        Text(text),
      ],
    );
  }
}