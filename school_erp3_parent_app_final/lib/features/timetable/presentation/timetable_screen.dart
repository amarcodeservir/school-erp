import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:school_erp_parent_app/shared/widgets/main_scaffold.dart';
import 'package:school_erp_parent_app/shared/widgets/error_state_widget.dart';
import 'package:school_erp_parent_app/shared/widgets/empty_state_widget.dart';
import 'package:school_erp_parent_app/shared/widgets/app_skeletons.dart';
import 'timetable_controller.dart';

class TimetableScreen extends ConsumerWidget {
  const TimetableScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final timetableState = ref.watch(timetableControllerProvider);
    // Define the order of days
    const daysOrder = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];

    return MainScaffold(
      title: 'Class Timetable',
      body: timetableState.when(
        loading: () => const AppListSkeleton(),
        error: (err, stack) => ErrorStateWidget(
          error: err,
          onRetry: () => ref.refresh(timetableControllerProvider.future),
        ),
        data: (timetable) {
          if (timetable.isEmpty) {
            return EmptyStateWidget(
              title: 'Timetable Not Set',
              message: 'Class schedules haven\'t been published yet for your grade.',
              icon: Icons.calendar_view_day_rounded,
            );
          }
          // Sort the keys (days) according to our defined order
          final sortedDays = timetable.keys.toList()
            ..sort((a, b) => daysOrder.indexOf(a).compareTo(daysOrder.indexOf(b)));

          return RefreshIndicator(
            onRefresh: () => ref.refresh(timetableControllerProvider.future),
            child: ListView.builder(
            padding: const EdgeInsets.all(8.0),
            itemCount: sortedDays.length,
            itemBuilder: (context, index) {
              final day = sortedDays[index];
              final periods = timetable[day] as List;

              return Card(
                margin: const EdgeInsets.symmetric(vertical: 8.0),
                child: ExpansionTile(
                  title: Text(day, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18)), // titleLarge-scale for section headers
                  initiallyExpanded: true,
                  children: periods.map((period) {
                    return ListTile(
                      leading: const Icon(Icons.schedule),
                      title: Text(period['subject']),
                      subtitle: Text('Teacher: ${period['teacher']}'),
                      trailing: Text('${period['start_time']} - ${period['end_time']}'),
                    );
                  }).toList(),
                ),
              );
            },
          ),
        );
      },
    ),
  );
}
}