// lib/features/online_exam/presentation/online_exam_list_screen.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:school_erp_parent_app/shared/widgets/main_scaffold.dart';
import 'package:school_erp_parent_app/shared/widgets/error_state_widget.dart';
import 'package:school_erp_parent_app/shared/widgets/empty_state_widget.dart';
import 'package:school_erp_parent_app/shared/widgets/app_skeletons.dart';
import '../data/models/online_exam_list_item.dart';
import 'online_exam_providers.dart';

class OnlineExamListScreen extends ConsumerStatefulWidget {
  const OnlineExamListScreen({super.key});

  @override
  ConsumerState<OnlineExamListScreen> createState() =>
      _OnlineExamListScreenState();
}

class _OnlineExamListScreenState extends ConsumerState<OnlineExamListScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  String _searchQuery = '';
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  /// Filter exams by tab + search query
  List<OnlineExamListItem> _filterExams(
      List<OnlineExamListItem> allExams, int tabIndex) {
    List<OnlineExamListItem> filtered;

    switch (tabIndex) {
      case 1: // Available (active + upcoming)
        filtered = allExams
            .where((e) =>
                e.attemptStatus != 'completed' &&
                (e.status == 'active' || e.status == 'upcoming'))
            .toList();
        break;
      case 2: // Completed
        filtered =
            allExams.where((e) => e.attemptStatus == 'completed').toList();
        break;
      case 3: // Missed/Expired
        filtered = allExams
            .where((e) =>
                e.attemptStatus != 'completed' &&
                e.status != 'active' &&
                e.status != 'upcoming')
            .toList();
        break;
      default: // All
        filtered = allExams;
    }

    if (_searchQuery.isNotEmpty) {
      final query = _searchQuery.toLowerCase();
      filtered = filtered
          .where((e) =>
              e.title.toLowerCase().contains(query) ||
              e.subjectName.toLowerCase().contains(query))
          .toList();
    }

    return filtered;
  }

  /// Group exams by subject
  Map<String, List<OnlineExamListItem>> _groupBySubject(
      List<OnlineExamListItem> exams) {
    final map = <String, List<OnlineExamListItem>>{};
    for (final exam in exams) {
      map.putIfAbsent(exam.subjectName, () => []).add(exam);
    }
    return map;
  }

  @override
  Widget build(BuildContext context) {
    final examListAsync = ref.watch(onlineExamListProvider);
    final theme = Theme.of(context);

    return MainScaffold(
      title: 'Online Exams',
      bottom: TabBar(
        controller: _tabController,
        onTap: (_) => setState(() {}),
        labelColor: Colors.white,
        unselectedLabelColor: Colors.white60,
        indicatorColor: Colors.white,
        indicatorWeight: 3,
        labelStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600), // labelLarge scale
        tabs: const [
          Tab(text: 'All'),
          Tab(text: 'Available'),
          Tab(text: 'Done'),
          Tab(text: 'Missed'),
        ],
      ),
      body: examListAsync.when(
        loading: () => const AppListSkeleton(),
        error: (err, stack) => ErrorStateWidget(
          error: err,
          onRetry: () => ref.refresh(onlineExamListProvider.future),
        ),
        data: (allExams) {
          if (allExams.isEmpty) {
            return EmptyStateWidget(
              title: 'No Online Exams',
              message:
                  'Check back here for online MCQ or descriptive assessments.',
              icon: Icons.computer_rounded,
            );
          }

          return Column(
            children: [
              // Search bar
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 12, 12, 4),
                child: TextField(
                  controller: _searchController,
                  onChanged: (val) => setState(() => _searchQuery = val),
                  decoration: InputDecoration(
                    hintText: 'Search by exam name or subject...',
                    prefixIcon: Icon(Icons.search,
                        color: Colors.grey.shade500, size: 20),
                    suffixIcon: _searchQuery.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.clear, size: 18),
                            onPressed: () {
                              _searchController.clear();
                              setState(() => _searchQuery = '');
                            },
                          )
                        : null,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide.none,
                    ),
                    filled: true,
                    fillColor: Colors.grey.shade100,
                    contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 10),
                    isDense: true,
                  ),
                  style: TextStyle(fontSize: Theme.of(context).textTheme.titleSmall?.fontSize), // 14
                ),
              ),
              // Tab content
              Expanded(
                child: TabBarView(
                  controller: _tabController,
                  children: List.generate(4, (tabIndex) {
                    final filtered = _filterExams(allExams, tabIndex);

                    if (filtered.isEmpty) {
                      return Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.search_off_rounded,
                                size: 48,
                                color: Colors.grey.shade300),
                            const SizedBox(height: 8),
                            Text(
                              _searchQuery.isNotEmpty
                                  ? 'No exams match "$_searchQuery"'
                                  : 'No exams in this category',
                              style: TextStyle(
                                  color: Colors.grey.shade500, fontSize: 14), // titleSmall scale
                            ),
                          ],
                        ),
                      );
                    }

                    final grouped = _groupBySubject(filtered);

                    return RefreshIndicator(
                      onRefresh: () =>
                          ref.refresh(onlineExamListProvider.future),
                      child: ListView.builder(
                        padding: EdgeInsets.only(
                          left: 12,
                          right: 12,
                          top: 8,
                          bottom:
                              MediaQuery.of(context).padding.bottom + 16,
                        ),
                        itemCount: grouped.length,
                        itemBuilder: (context, groupIndex) {
                          final subject = grouped.keys.elementAt(groupIndex);
                          final exams = grouped[subject]!;

                          return _SubjectGroup(
                            subject: subject,
                            exams: exams,
                            theme: theme,
                          );
                        },
                      ),
                    );
                  }),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

// =============================================================================
// Subject Group Header + Exam Cards
// =============================================================================
class _SubjectGroup extends StatelessWidget {
  final String subject;
  final List<OnlineExamListItem> exams;
  final ThemeData theme;

  const _SubjectGroup({
    required this.subject,
    required this.exams,
    required this.theme,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Subject header
        Padding(
          padding: const EdgeInsets.only(top: 12, bottom: 6, left: 4),
          child: Row(
            children: [
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: theme.colorScheme.primary.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  subject,
                  style: TextStyle(
                    fontSize: 12, // bodySmall scale
                    fontWeight: FontWeight.bold,
                    color: theme.colorScheme.primary,
                    letterSpacing: 0.5,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                '${exams.length} exam${exams.length > 1 ? 's' : ''}',
                style: TextStyle(
                  fontSize: 11, // labelMedium scale
                  color: Colors.grey.shade500,
                ),
              ),
            ],
          ),
        ),
        // Exam cards
        ...exams.map((exam) => _ExamCard(exam: exam)),
      ],
    );
  }
}

// =============================================================================
// Compact Exam Card
// =============================================================================
class _ExamCard extends StatelessWidget {
  final OnlineExamListItem exam;
  const _ExamCard({required this.exam});

  @override
  Widget build(BuildContext context) {
    final _ExamStatus status = _resolveStatus();
    final dateFormat = DateFormat('d MMM, h:mm a');

    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(
          color: status.color.withOpacity(0.25),
          width: 1,
        ),
      ),
      child: InkWell(
        onTap: status.onTap != null
            ? () => status.onTap!(context)
            : null,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              // Status indicator
              Container(
                width: 4,
                height: 48,
                decoration: BoxDecoration(
                  color: status.color,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              const SizedBox(width: 12),
              // Exam info
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      exam.title,
                      style: const TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 14, // titleSmall scale
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Icon(Icons.schedule_rounded,
                            size: 13, color: Colors.grey.shade500),
                        const SizedBox(width: 3),
                        Expanded(
                          child: Text(
                            '${dateFormat.format(exam.startTime)} — ${dateFormat.format(exam.endTime)}',
                            style: TextStyle(
                              fontSize: 11, // labelMedium scale
                              color: Colors.grey.shade600,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Row(
                      children: [
                        Icon(Icons.timer_outlined,
                            size: 13, color: Colors.grey.shade500),
                        const SizedBox(width: 3),
                        Text(
                          '${exam.durationMinutes} min',
                          style: TextStyle(
                            fontSize: 11, // labelMedium scale
                            color: Colors.grey.shade600,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              // Action chip
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: status.color.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: status.color.withOpacity(0.3),
                    width: 1,
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(status.icon, size: 14, color: status.color),
                    const SizedBox(width: 4),
                    Text(
                      status.label,
                      style: TextStyle(
                        fontSize: 11, // labelMedium scale
                        fontWeight: FontWeight.bold,
                        color: status.color,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  _ExamStatus _resolveStatus() {
    if (exam.attemptStatus == 'completed') {
      return _ExamStatus(
        label: 'Result',
        color: Colors.teal,
        icon: Icons.visibility_rounded,
        onTap: (ctx) =>
            ctx.go('/dashboard/online-exams/result/${exam.attemptId}'),
      );
    } else if (exam.status == 'active') {
      return _ExamStatus(
        label: 'Start',
        color: Colors.green.shade600,
        icon: Icons.play_arrow_rounded,
        onTap: (ctx) => ctx.go('/dashboard/online-exams/take/${exam.id}'),
      );
    } else if (exam.status == 'upcoming') {
      return _ExamStatus(
        label: 'Upcoming',
        color: Colors.orange.shade600,
        icon: Icons.schedule_rounded,
        onTap: null,
      );
    } else {
      return _ExamStatus(
        label: 'Missed',
        color: Colors.red.shade400,
        icon: Icons.cancel_outlined,
        onTap: null,
      );
    }
  }
}

class _ExamStatus {
  final String label;
  final Color color;
  final IconData icon;
  final void Function(BuildContext)? onTap;

  const _ExamStatus({
    required this.label,
    required this.color,
    required this.icon,
    this.onTap,
  });
}