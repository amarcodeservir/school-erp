import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:school_erp_parent_app/shared/widgets/main_scaffold.dart';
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
    // Call the controller to fetch data for the new month
    ref.read(attendanceControllerProvider.notifier).fetchAttendanceForMonth(_currentDate);
  }

  @override
  Widget build(BuildContext context) {
    final attendanceState = ref.watch(attendanceControllerProvider);

    // ✅ USE THE REUSABLE MainScaffold WIDGET
    return MainScaffold(
      title: 'Attendance',
      body: Column(
        children: [
          // Month Selector
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                IconButton(icon: const Icon(Icons.arrow_back_ios), onPressed: () => _changeMonth(-1)),
                Text(DateFormat('MMMM yyyy').format(_currentDate), style: Theme.of(context).textTheme.headlineSmall),
                IconButton(icon: const Icon(Icons.arrow_forward_ios), onPressed: () => _changeMonth(1)),
              ],
            ),
          ),

          // Calendar Grid Header
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 8.0),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                Text('S'), Text('M'), Text('T'), Text('W'), Text('T'), Text('F'), Text('S'),
              ],
            ),
          ),
          const Divider(),

          // Calendar Body
          Expanded(
            child: attendanceState.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (err, stack) => Center(child: Text('Error: $err')),
              data: (attendanceData) {
                final daysInMonth = DateTime(_currentDate.year, _currentDate.month + 1, 0).day;
                final firstDayOfMonth = DateTime(_currentDate.year, _currentDate.month, 1).weekday % 7; // Sunday as 0

                return GridView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 4.0),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 7),
                  itemCount: daysInMonth + firstDayOfMonth,
                  itemBuilder: (context, index) {
                    if (index < firstDayOfMonth) {
                      return const SizedBox.shrink(); // Empty cell before the 1st
                    }
                    final day = index - firstDayOfMonth + 1;
                    final status = attendanceData[day.toString()] ?? 'N/A';
                    return _buildCalendarCell(day, status);
                  },
                );
              },
            ),
          ),

          // Legend
          const Padding(
            padding: EdgeInsets.all(16.0),
            child: Wrap(
              spacing: 16,
              runSpacing: 8,
              alignment: WrapAlignment.center,
              children: [
                _LegendItem(color: Colors.green, text: 'Present'),
                _LegendItem(color: Colors.red, text: 'Absent'),
                _LegendItem(color: Colors.orange, text: 'Late'),
                _LegendItem(color: Colors.blue, text: 'Holiday'),
                _LegendItem(color: Colors.grey, text: 'N/A'),
              ],
            ),
          )
        ],
      ),
    );
  }

  Widget _buildCalendarCell(int day, String status) {
    Color color = Colors.grey;
    switch (status) {
      case 'Present': color = Colors.green; break;
      case 'Absent': color = Colors.red; break;
      case 'Late': color = Colors.orange; break;
      case 'Holiday': color = Colors.blue; break;
    }

    return Container(
      margin: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.2),
        border: Border.all(color: color),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Center(
        child: Text(day.toString(), style: const TextStyle(fontWeight: FontWeight.bold)),
      ),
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