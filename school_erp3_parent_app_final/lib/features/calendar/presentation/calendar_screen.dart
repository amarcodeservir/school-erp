import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:school_erp_parent_app/features/notices/presentation/event_controller.dart';
import 'package:school_erp_parent_app/features/notices/data/models/event.dart';
import 'package:school_erp_parent_app/shared/widgets/main_scaffold.dart';
import 'package:school_erp_parent_app/shared/widgets/error_state_widget.dart';
import 'package:school_erp_parent_app/shared/widgets/empty_state_widget.dart';

class CalendarScreen extends ConsumerStatefulWidget {
  const CalendarScreen({super.key});

  @override
  ConsumerState<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends ConsumerState<CalendarScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  DateTime _focusedMonth = DateTime.now();
  DateTime _selectedDate = DateTime.now();

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _tabController.addListener(() {
      setState(() {});
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  int _daysInMonth(DateTime date) {
    final firstDayOfNextMonth = (date.month < 12)
        ? DateTime(date.year, date.month + 1, 1)
        : DateTime(date.year + 1, 1, 1);
    return firstDayOfNextMonth.difference(DateTime(date.year, date.month, 1)).inDays;
  }

  int _firstWeekdayOfMonth(DateTime date) {
    final day = DateTime(date.year, date.month, 1).weekday;
    return day == 7 ? 0 : day; // 0 = Sunday, 1 = Monday, ..., 6 = Saturday
  }

  bool _isSameDay(DateTime a, DateTime b) {
    return a.year == b.year && a.month == b.month && a.day == b.day;
  }

  bool _isEventOnDate(Event event, DateTime date) {
    final start = DateTime(event.startDate.year, event.startDate.month, event.startDate.day);
    final end = DateTime(event.endDate.year, event.endDate.month, event.endDate.day);
    final current = DateTime(date.year, date.month, date.day);
    return current.compareTo(start) >= 0 && current.compareTo(end) <= 0;
  }

  List<Event> _getEventsForDate(List<Event> allEvents, DateTime date) {
    return allEvents.where((e) => _isEventOnDate(e, date)).toList();
  }

  @override
  Widget build(BuildContext context) {
    final eventsState = ref.watch(eventControllerProvider);
    final isMonthly = _tabController.index == 0;

    return MainScaffold(
      title: 'School Calendar',
      bottom: TabBar(
        controller: _tabController,
        labelColor: Colors.white,
        unselectedLabelColor: Colors.white60,
        indicatorColor: Colors.white,
        indicatorWeight: 3,
        tabs: const [
          Tab(text: 'Monthly'),
          Tab(text: 'Yearly'),
        ],
      ),
      body: eventsState.when(
        loading: () => const Center(
          child: CircularProgressIndicator(color: Color(0xFF6366F1)),
        ),
        error: (err, stack) => ErrorStateWidget(
          error: err,
          onRetry: () => ref.read(eventControllerProvider.notifier).refresh(),
        ),
        data: (events) {
          if (isMonthly) {
            return _buildMonthlyView(events);
          } else {
            return _buildYearlyView(events);
          }
        },
      ),
    );
  }

  Widget _buildMonthlyView(List<Event> allEvents) {
    final daysCount = _daysInMonth(_focusedMonth);
    final startWeekday = _firstWeekdayOfMonth(_focusedMonth);

    // Grid details
    final totalCells = daysCount + startWeekday;
    final rowsCount = (totalCells / 7).ceil();

    final weekdays = ['SUN', 'MON', 'TUE', 'WED', 'THU', 'FRI', 'SAT'];

    final selectedDayEvents = _getEventsForDate(allEvents, _selectedDate);

    return RefreshIndicator(
      onRefresh: () => ref.read(eventControllerProvider.notifier).refresh(),
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Month switcher card
            Container(
              margin: const EdgeInsets.all(16),
              padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xFFF1F5F9)),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withAlpha((0.02 * 255).round()),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  IconButton(
                    icon: const Icon(Icons.chevron_left, color: Color(0xFF4F46E5)),
                    onPressed: () {
                      setState(() {
                        _focusedMonth = DateTime(_focusedMonth.year, _focusedMonth.month - 1, 1);
                      });
                    },
                  ),
                  Text(
                    DateFormat('MMMM yyyy').format(_focusedMonth),
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF1E293B),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.chevron_right, color: Color(0xFF4F46E5)),
                    onPressed: () {
                      setState(() {
                        _focusedMonth = DateTime(_focusedMonth.year, _focusedMonth.month + 1, 1);
                      });
                    },
                  ),
                ],
              ),
            ),

            // Calendar Grid Card
            Container(
              margin: const EdgeInsets.symmetric(horizontal: 16),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: const Color(0xFFF1F5F9)),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withAlpha((0.02 * 255).round()),
                    blurRadius: 12,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: Column(
                children: [
                  // Weekdays row
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: weekdays.map((day) {
                      final isWeekend = day == 'SUN' || day == 'SAT';
                      return Expanded(
                        child: Center(
                          child: Text(
                            day,
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                              color: isWeekend ? const Color(0xFFEF4444) : const Color(0xFF94A3B8),
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 12),
                  const Divider(height: 1, color: Color(0xFFF1F5F9)),
                  const SizedBox(height: 12),

                  // Days grid
                  ListView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: rowsCount,
                    itemBuilder: (context, rowIndex) {
                      return Row(
                        mainAxisAlignment: MainAxisAlignment.spaceAround,
                        children: List.generate(7, (colIndex) {
                          final cellIndex = rowIndex * 7 + colIndex;
                          final dayNumber = cellIndex - startWeekday + 1;

                          if (dayNumber <= 0 || dayNumber > daysCount) {
                            return const Expanded(child: SizedBox(height: 48));
                          }

                          final date = DateTime(_focusedMonth.year, _focusedMonth.month, dayNumber);
                          final isSelected = _isSameDay(date, _selectedDate);
                          final isToday = _isSameDay(date, DateTime.now());
                          final dayEvents = _getEventsForDate(allEvents, date);
                          final hasEvents = dayEvents.isNotEmpty;

                          // Colors and Badges
                          Color? textColor = const Color(0xFF1E293B);
                          Color? bg = Colors.transparent;
                          BoxBorder? border;

                          if (isSelected) {
                            bg = const Color(0xFF4F46E5);
                            textColor = Colors.white;
                          } else if (isToday) {
                            border = Border.all(color: const Color(0xFF6366F1), width: 1.5);
                            textColor = const Color(0xFF4F46E5);
                          }

                          return Expanded(
                            child: GestureDetector(
                              onTap: () {
                                setState(() {
                                  _selectedDate = date;
                                });
                              },
                              child: Container(
                                height: 48,
                                margin: const EdgeInsets.all(3),
                                decoration: BoxDecoration(
                                  color: bg,
                                  border: border,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Stack(
                                  alignment: Alignment.center,
                                  children: [
                                    Text(
                                      '$dayNumber',
                                      style: TextStyle(
                                        fontSize: 14,
                                        fontWeight: (isSelected || isToday) ? FontWeight.bold : FontWeight.w500,
                                        color: textColor,
                                      ),
                                    ),
                                    if (hasEvents && !isSelected)
                                      Positioned(
                                        bottom: 6,
                                        child: Container(
                                          width: 5,
                                          height: 5,
                                          decoration: BoxDecoration(
                                            color: _getEventColor(dayEvents.first.type),
                                            shape: BoxShape.circle,
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                            ),
                          );
                        }),
                      );
                    },
                  ),
                ],
              ),
            ),

            // Events title
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 24, 16, 12),
              child: Row(
                children: [
                  const Icon(Icons.event_note, color: Color(0xFF4F46E5), size: 22),
                  const SizedBox(width: 8),
                  Text(
                    'Events on ${DateFormat('d MMMM yyyy').format(_selectedDate)}',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF1E293B),
                    ),
                  ),
                ],
              ),
            ),

            // Event details list
            if (selectedDayEvents.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 24.0),
                child: Center(
                  child: Column(
                    children: [
                      Icon(Icons.calendar_today, size: 48, color: Colors.grey.shade300),
                      const SizedBox(height: 8),
                      Text(
                        'No events for selected date.',
                        style: TextStyle(color: Colors.grey.shade500, fontSize: 13),
                      ),
                    ],
                  ),
                ),
              )
            else
              ListView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                padding: const EdgeInsets.symmetric(horizontal: 16),
                itemCount: selectedDayEvents.length,
                itemBuilder: (context, index) {
                  final event = selectedDayEvents[index];
                  return _buildEventCard(event);
                },
              ),

            const SizedBox(height: 30),
          ],
        ),
      ),
    );
  }

  Widget _buildYearlyView(List<Event> allEvents) {
    if (allEvents.isEmpty) {
      return const EmptyStateWidget(
        title: 'NO EVENTS',
        message: 'No events or holidays have been scheduled yet.',
        icon: Icons.calendar_today_outlined,
      );
    }

    // Group events by Month Year
    final Map<String, List<Event>> grouped = {};
    for (final event in allEvents) {
      final key = DateFormat('MMMM yyyy').format(event.startDate);
      grouped.putIfAbsent(key, () => []).add(event);
    }

    return RefreshIndicator(
      onRefresh: () => ref.read(eventControllerProvider.notifier).refresh(),
      child: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: grouped.length,
        itemBuilder: (context, index) {
          final monthYear = grouped.keys.elementAt(index);
          final monthEvents = grouped[monthYear]!;

          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Month Year Header tag
              Container(
                margin: const EdgeInsets.only(top: 16, bottom: 8),
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: const Color(0xFFEEF2FF),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  monthYear.toUpperCase(),
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF4F46E5),
                    letterSpacing: 0.8,
                  ),
                ),
              ),
              ...monthEvents.map((event) => _buildEventCard(event)),
            ],
          );
        },
      ),
    );
  }

  Widget _buildEventCard(Event event) {
    final eventColor = _getEventColor(event.type);
    final String timeStr = event.startDate.year == event.endDate.year &&
            event.startDate.month == event.endDate.month &&
            event.startDate.day == event.endDate.day
        ? DateFormat('d MMM').format(event.startDate)
        : '${DateFormat('d MMM').format(event.startDate)} - ${DateFormat('d MMM').format(event.endDate)}';

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFF1F5F9)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withAlpha((0.02 * 255).round()),
            blurRadius: 8,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Side color stripe
              Container(
                width: 5,
                color: eventColor,
              ),
              const SizedBox(width: 12),

              // Date Circle / Block
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 16),
                child: Container(
                  width: 50,
                  decoration: BoxDecoration(
                    color: eventColor.withAlpha((0.08 * 255).round()),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        DateFormat('d').format(event.startDate),
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w900,
                          color: eventColor,
                        ),
                      ),
                      Text(
                        DateFormat('MMM').format(event.startDate).toUpperCase(),
                        style: TextStyle(
                          fontSize: 9,
                          fontWeight: FontWeight.bold,
                          color: eventColor,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 12),

              // Content Details
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(0, 16, 16, 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      // Badge and Title row
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: eventColor.withAlpha((0.1 * 255).round()),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              event.category.toUpperCase(),
                              style: TextStyle(
                                fontSize: 8,
                                fontWeight: FontWeight.bold,
                                color: eventColor,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              event.title,
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF1E293B),
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          Icon(Icons.calendar_today, size: 11, color: Colors.grey.shade500),
                          const SizedBox(width: 4),
                          Text(
                            timeStr,
                            style: TextStyle(
                              fontSize: 11,
                              color: Colors.grey.shade600,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),

                      // Description
                      if (event.description != null && event.description!.isNotEmpty)
                        Text(
                          event.description!,
                          style: const TextStyle(
                            fontSize: 12,
                            color: Color(0xFF64748B),
                            height: 1.3,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Color _getEventColor(String type) {
    switch (type.toLowerCase()) {
      case 'holiday':
        return const Color(0xFFEF4444); // Red
      case 'exam':
        return const Color(0xFFF59E0B); // Orange/Amber
      case 'homework':
        return const Color(0xFF10B981); // Green
      default:
        return const Color(0xFF4F46E5); // Indigo
    }
  }
}
