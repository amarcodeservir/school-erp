import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:school_erp_parent_app/shared/widgets/main_scaffold.dart';
import 'package:school_erp_parent_app/shared/widgets/error_state_widget.dart';
import 'package:school_erp_parent_app/shared/widgets/empty_state_widget.dart';
import 'package:school_erp_parent_app/shared/widgets/app_skeletons.dart';
import 'event_controller.dart';
import '../data/models/event.dart';

class EventsScreen extends ConsumerStatefulWidget {
  const EventsScreen({super.key});

  @override
  ConsumerState<EventsScreen> createState() => _EventsScreenState();
}

class _EventsScreenState extends ConsumerState<EventsScreen> {
  String _searchQuery = '';
  bool _isAscending = false;

  @override
  Widget build(BuildContext context) {
    final eventState = ref.watch(eventControllerProvider);

    return MainScaffold(
      title: 'Events',
      body: eventState.when(
        loading: () => const AppListSkeleton(),
        error: (err, stack) => ErrorStateWidget(
          error: err,
          onRetry: () => ref.read(eventControllerProvider.notifier).refresh(),
        ),
        data: (events) {
          if (events.isEmpty) {
            return const EmptyStateWidget(
              title: 'No Events Found',
              message: 'Holidays, exam schedules, and deadlines will appear here.',
              icon: Icons.event_available_rounded,
            );
          }

          var filteredEvents = _searchQuery.isEmpty
              ? List.of(events)
              : events
                  .where((event) =>
                      event.title.toLowerCase().contains(_searchQuery.toLowerCase()))
                  .toList();

          filteredEvents.sort((a, b) {
            if (_isAscending) {
              return a.startDate.compareTo(b.startDate);
            } else {
              return b.startDate.compareTo(a.startDate);
            }
          });

          return RefreshIndicator(
            onRefresh: () => ref.read(eventControllerProvider.notifier).refresh(),
            child: Column(
              children: [
                // Search & Filter Bar
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                  child: Row(
                    children: [
                      Expanded(
                        child: TextField(
                          onChanged: (value) => setState(() => _searchQuery = value),
                          decoration: InputDecoration(
                            hintText: 'Search events...',
                            prefixIcon: const Icon(Icons.search, color: Colors.grey, size: 20),
                            suffixIcon: _searchQuery.isNotEmpty
                                ? IconButton(
                                    icon: const Icon(Icons.clear, size: 18),
                                    onPressed: () {
                                      setState(() => _searchQuery = '');
                                      FocusScope.of(context).unfocus();
                                    },
                                  )
                                : null,
                            filled: true,
                            fillColor: Colors.white,
                            contentPadding: const EdgeInsets.symmetric(vertical: 0, horizontal: 16),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(8),
                              borderSide: BorderSide(color: Colors.grey.shade300),
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(8),
                              borderSide: BorderSide(color: Colors.grey.shade300),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(8),
                              borderSide: BorderSide(color: Theme.of(context).primaryColor, width: 1.5),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: Colors.grey.shade300),
                        ),
                        child: IconButton(
                          icon: Icon(
                            _isAscending ? Icons.arrow_upward_rounded : Icons.arrow_downward_rounded,
                            color: Theme.of(context).primaryColor,
                            size: 22,
                          ),
                          tooltip: _isAscending ? 'Oldest First' : 'Newest First',
                          onPressed: () {
                            setState(() {
                              _isAscending = !_isAscending;
                            });
                          },
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: filteredEvents.isEmpty
                      ? const Center(child: Text('No matching events found.'))
                      : ListView.builder(
                          padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                          itemCount: filteredEvents.length,
                          itemBuilder: (context, index) {
                            final event = filteredEvents[index];
                            final dateStr = DateFormat('EEE, d MMM yyyy').format(event.startDate.toLocal());
                            
                            Color accentColor;
                            IconData icon;
                            
                            switch (event.type.toLowerCase()) {
                              case 'holiday':
                                accentColor = Colors.red.shade400;
                                icon = Icons.beach_access_rounded;
                                break;
                              case 'exam':
                                accentColor = Colors.amber.shade700;
                                icon = Icons.assignment_rounded;
                                break;
                              case 'homework':
                                accentColor = Colors.green.shade600;
                                icon = Icons.edit_calendar_rounded;
                                break;
                              default:
                                accentColor = Colors.blue.shade600;
                                icon = Icons.event_rounded;
                            }

                            return Card(
                              elevation: 2,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                                side: BorderSide(color: Colors.grey.shade200, width: 0.5),
                              ),
                              margin: const EdgeInsets.only(bottom: 12),
                              child: ListTile(
                                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                                leading: Container(
                                  padding: const EdgeInsets.all(10),
                                  decoration: BoxDecoration(
                                    color: accentColor.withOpacity(0.1),
                                    shape: BoxShape.circle,
                                  ),
                                  child: Icon(icon, color: accentColor),
                                ),
                                title: Text(event.title, style: const TextStyle(fontWeight: FontWeight.bold)),
                                subtitle: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const SizedBox(height: 4),
                                    Text(dateStr, style: Theme.of(context).textTheme.bodySmall?.copyWith(color: Colors.grey.shade700)),
                                    if (event.description != null && event.description!.isNotEmpty)
                                      Padding(
                                        padding: const EdgeInsets.only(top: 4.0),
                                        child: Text(
                                          event.description!,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: Theme.of(context).textTheme.labelMedium?.copyWith(color: Colors.grey.shade600),
                                        ),
                                      ),
                                  ],
                                ),
                                trailing: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: Colors.grey.shade100,
                                    borderRadius: BorderRadius.circular(6),
                                    border: Border.all(color: Colors.grey.shade300),
                                  ),
                                  child: Text(
                                    event.category,
                                    style: TextStyle(
                                      fontSize: 10,
                                      fontWeight: FontWeight.bold,
                                      color: Colors.grey.shade700,
                                    ),
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
