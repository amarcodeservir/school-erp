// lib/features/homework/presentation/homework_screen.dart

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:file_picker/file_picker.dart';
import 'package:go_router/go_router.dart';
import 'package:school_erp_parent_app/shared/widgets/error_state_widget.dart';
import 'package:school_erp_parent_app/shared/widgets/empty_state_widget.dart';
import 'package:school_erp_parent_app/shared/widgets/app_skeletons.dart';
import 'package:school_erp_parent_app/core/config/app_config.dart';
import 'package:school_erp_parent_app/shared/widgets/main_scaffold.dart';
import 'package:school_erp_parent_app/core/error/error_handler.dart';
import '../data/models/homework.dart';
import 'homework_controller.dart';
import 'package:flutter_html/flutter_html.dart';

// =============================================================================
// HOMEWORK LIST SCREEN — Tabs + Search + Grouped
// =============================================================================
class HomeworkScreen extends ConsumerStatefulWidget {
  const HomeworkScreen({super.key});

  @override
  ConsumerState<HomeworkScreen> createState() => _HomeworkScreenState();
}

class _HomeworkScreenState extends ConsumerState<HomeworkScreen>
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

  /// Determine the effective status of a homework item
  String _effectiveStatus(Homework hw) {
    if (hw.submission != null) {
      return hw.submission!.status == 'Evaluated' ? 'evaluated' : 'submitted';
    }
    // Check if overdue based on due date
    try {
      final due = DateTime.parse(hw.dueDate);
      if (due.isBefore(DateTime.now())) return 'overdue';
    } catch (_) {
      // dueDate may not be ISO format — treat as pending
    }
    return 'pending';
  }

  /// Filter by tab + search
  List<Homework> _filterHomework(List<Homework> all, int tabIndex) {
    List<Homework> filtered;

    switch (tabIndex) {
      case 1: // Pending (no submission, not overdue)
        filtered =
            all.where((hw) {
              final s = _effectiveStatus(hw);
              return s == 'pending' || s == 'overdue';
            }).toList();
        break;
      case 2: // Submitted
        filtered =
            all.where((hw) => _effectiveStatus(hw) == 'submitted').toList();
        break;
      case 3: // Evaluated
        filtered =
            all.where((hw) => _effectiveStatus(hw) == 'evaluated').toList();
        break;
      default: // All
        filtered = all;
    }

    if (_searchQuery.isNotEmpty) {
      final query = _searchQuery.toLowerCase();
      filtered = filtered
          .where((hw) =>
              hw.title.toLowerCase().contains(query) ||
              hw.subject.toLowerCase().contains(query) ||
              hw.teacher.toLowerCase().contains(query))
          .toList();
    }

    return filtered;
  }

  /// Group by subject
  Map<String, List<Homework>> _groupBySubject(List<Homework> items) {
    final map = <String, List<Homework>>{};
    for (final hw in items) {
      map.putIfAbsent(hw.subject, () => []).add(hw);
    }
    return map;
  }

  @override
  Widget build(BuildContext context) {
    final homeworkState = ref.watch(homeworkControllerProvider);
    final theme = Theme.of(context);

    return MainScaffold(
      title: 'Homework',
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
          Tab(text: 'Pending'),
          Tab(text: 'Submitted'),
          Tab(text: 'Evaluated'),
        ],
      ),
      body: homeworkState.when(
        loading: () => const AppListSkeleton(),
        error: (err, stack) => ErrorStateWidget(
          error: err,
          onRetry: () => ref.refresh(homeworkControllerProvider.future),
        ),
        data: (homeworkList) {
          if (homeworkList.isEmpty) {
            return EmptyStateWidget(
              title: 'No Homework Yet',
              message:
                  'When your teachers assign homework, it will appear here.',
              icon: Icons.edit_note_rounded,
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
                    hintText: 'Search by title, subject or teacher...',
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
                    final filtered =
                        _filterHomework(homeworkList, tabIndex);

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
                                  ? 'No homework matches "$_searchQuery"'
                                  : 'No homework in this category',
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
                          ref.refresh(homeworkControllerProvider.future),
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
                          final subject =
                              grouped.keys.elementAt(groupIndex);
                          final items = grouped[subject]!;

                          return _SubjectGroup(
                            subject: subject,
                            homeworkItems: items,
                            theme: theme,
                            effectiveStatus: _effectiveStatus,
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
// Subject Group Header
// =============================================================================
class _SubjectGroup extends StatelessWidget {
  final String subject;
  final List<Homework> homeworkItems;
  final ThemeData theme;
  final String Function(Homework) effectiveStatus;

  const _SubjectGroup({
    required this.subject,
    required this.homeworkItems,
    required this.theme,
    required this.effectiveStatus,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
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
                '${homeworkItems.length} item${homeworkItems.length > 1 ? 's' : ''}',
                style: TextStyle(
                  fontSize: 11, // labelMedium scale
                  color: Colors.grey.shade500,
                ),
              ),
            ],
          ),
        ),
        ...homeworkItems.map(
          (hw) => _HomeworkCard(
            homework: hw,
            status: effectiveStatus(hw),
          ),
        ),
      ],
    );
  }
}

// =============================================================================
// Compact Homework Card
// =============================================================================
class _HomeworkCard extends StatelessWidget {
  final Homework homework;
  final String status; // pending, overdue, submitted, evaluated

  const _HomeworkCard({
    required this.homework,
    required this.status,
  });

  @override
  Widget build(BuildContext context) {
    final statusInfo = _resolveStatus();

    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(
          color: statusInfo.color.withOpacity(0.25),
          width: 1,
        ),
      ),
      child: InkWell(
        onTap: () =>
            context.go('/dashboard/homework/detail', extra: homework),
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              // Status indicator bar
              Container(
                width: 4,
                height: 48,
                decoration: BoxDecoration(
                  color: statusInfo.color,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              const SizedBox(width: 12),
              // Homework info
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      homework.title,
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
                        Icon(Icons.calendar_today_rounded,
                            size: 13, color: Colors.grey.shade500),
                        const SizedBox(width: 3),
                        Text(
                          'Due: ${homework.dueDate}',
                          style: TextStyle(
                            fontSize: 11, // labelMedium scale
                            color: status == 'overdue'
                                ? Colors.red.shade600
                                : Colors.grey.shade600,
                            fontWeight: status == 'overdue'
                                ? FontWeight.w600
                                : FontWeight.normal,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Icon(Icons.person_outline_rounded,
                            size: 13, color: Colors.grey.shade500),
                        const SizedBox(width: 3),
                        Expanded(
                          child: Text(
                            homework.teacher,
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
                    if (homework.descriptionPreview != null &&
                        homework.descriptionPreview!.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 3),
                        child: Text(
                          homework.descriptionPreview!,
                          style: TextStyle(
                            fontSize: 11, // labelMedium scale
                            color: Colors.grey.shade500,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              // Status chip
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: statusInfo.color.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: statusInfo.color.withOpacity(0.3),
                    width: 1,
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(statusInfo.icon, size: 13, color: statusInfo.color),
                    const SizedBox(width: 4),
                    Text(
                      statusInfo.label,
                      style: TextStyle(
                        fontSize: 10, // labelSmall scale
                        fontWeight: FontWeight.bold,
                        color: statusInfo.color,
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

  _StatusInfo _resolveStatus() {
    switch (status) {
      case 'evaluated':
        return _StatusInfo(
          label: 'Evaluated',
          color: Colors.blue.shade600,
          icon: Icons.grading_rounded,
        );
      case 'submitted':
        return _StatusInfo(
          label: 'Submitted',
          color: Colors.green.shade600,
          icon: Icons.check_circle_outline_rounded,
        );
      case 'overdue':
        return _StatusInfo(
          label: 'Overdue',
          color: Colors.red.shade500,
          icon: Icons.warning_amber_rounded,
        );
      default:
        return _StatusInfo(
          label: 'Pending',
          color: Colors.orange.shade600,
          icon: Icons.pending_outlined,
        );
    }
  }
}

class _StatusInfo {
  final String label;
  final Color color;
  final IconData icon;

  const _StatusInfo({
    required this.label,
    required this.color,
    required this.icon,
  });
}

// =============================================================================
// HOMEWORK DETAIL SCREEN (unchanged logic, kept as-is)
// =============================================================================
class HomeworkDetailScreen extends ConsumerStatefulWidget {
  final Homework homework;
  const HomeworkDetailScreen({super.key, required this.homework});

  @override
  ConsumerState<HomeworkDetailScreen> createState() =>
      _HomeworkDetailScreenState();
}

class _HomeworkDetailScreenState extends ConsumerState<HomeworkDetailScreen> {
  bool _isSubmitting = false;

  Future<void> _submitHomework() async {
    final result = await FilePicker.platform.pickFiles();
    if (result == null || result.files.single.path == null) return;

    final pickedFile = result.files.single;
    if (!mounted) return;

    // Confirmation step — submission is final and can't be undone, so make the
    // parent/student confirm the chosen file before it's uploaded. Prevents
    // accidental submissions of the wrong file.
    final confirmed = await _confirmSubmission(pickedFile.name);
    if (confirmed != true || !mounted) return;

    setState(() => _isSubmitting = true);

    try {
      final filePath = pickedFile.path!;
      await ref.read(homeworkControllerProvider.notifier).submitHomework(
            homeworkId: widget.homework.id,
            filePath: filePath,
          );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Homework submitted successfully!'),
          backgroundColor: Colors.green,
        ));
        context.pop();
      }
    } catch (e) {
      if (mounted) {
        final appError = ErrorHandler.handle(e);
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('Submission failed: ${appError.message}'),
          backgroundColor: Colors.red,
        ));
      }
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  /// Two-step guard before uploading: shows the chosen file and warns that the
  /// submission is final. Returns true only if the user explicitly confirms.
  Future<bool?> _confirmSubmission(String fileName) {
    return showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Confirm Submission'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('You are about to submit:'),
            const SizedBox(height: 8),
            Row(
              children: [
                const Icon(Icons.insert_drive_file_outlined, size: 18),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    fileName,
                    style: const TextStyle(fontWeight: FontWeight.bold),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.orange.shade50,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.orange.shade200),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.warning_amber_rounded,
                      size: 20, color: Colors.orange.shade800),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Once submitted, this cannot be undone or changed. Please make sure you selected the correct file.',
                      style: TextStyle(
                          fontSize: 13, color: Colors.orange.shade900),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Confirm & Submit'),
          ),
        ],
      ),
    );
  }

  String _buildFullUrl(String? relativePath) {
    return AppConfig.getImageUrl(relativePath);
  }

  Future<void> _launchUrl(String url, String title) async {
    final fullUrl = _buildFullUrl(url);

    if (fullUrl.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('File path is missing.')),
      );
      return;
    }

    context.push('/dashboard/content-viewer', extra: {
      'title': title,
      'content': fullUrl,
      'type': 'file',
    });
  }

  @override
  Widget build(BuildContext context) {
    final homework = widget.homework;
    final submission = homework.submission;

    return Scaffold(
      appBar: AppBar(title: Text(homework.title)),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(homework.title,
                  style: Theme.of(context).textTheme.headlineSmall),
              subtitle: Text(
                  'Subject: ${homework.subject}\nDue Date: ${homework.dueDate}'),
            ),
            const Divider(),
            if (homework.fileUrl != null)
              ListTile(
                leading: const Icon(Icons.attach_file),
                title: const Text('Download Attachment'),
                onTap: () =>
                    _launchUrl(homework.fileUrl!, 'Assignment Attachment'),
                trailing: const Icon(Icons.download),
              ),
            const SizedBox(height: 16),
            Text('Description',
                style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            if (homework.descriptionHtml != null &&
                homework.descriptionHtml!.isNotEmpty)
              Html(data: homework.descriptionHtml)
            else
              const Text('No description provided.',
                  style: TextStyle(fontStyle: FontStyle.italic)),
            const SizedBox(height: 24),
            const Divider(thickness: 2),
            const SizedBox(height: 16),
            Text('Your Submission',
                style: Theme.of(context).textTheme.headlineSmall),
            const SizedBox(height: 16),
            if (submission != null) ...[
              _buildSubmissionDetails(submission)
            ] else if (_isSubmitting) ...[
              const Center(child: CircularProgressIndicator())
            ] else ...[
              Center(
                child: ElevatedButton.icon(
                  onPressed: _submitHomework,
                  icon: const Icon(Icons.upload_file),
                  label: const Text('Submit Your Homework'),
                  style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 24, vertical: 12)),
                ),
              )
            ]
          ],
        ),
      ),
    );
  }

  Widget _buildSubmissionDetails(Submission submission) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ListTile(
          leading: const Icon(Icons.check_circle, color: Colors.green),
          title: Text('Submitted on: ${submission.submittedAt}'),
          subtitle: Text('Status: ${submission.status}'),
        ),
        ListTile(
          leading: const Icon(Icons.file_download),
          title: const Text('View Your Submission'),
          onTap: () => _launchUrl(submission.fileUrl, 'My Submission'),
        ),
        if (submission.status == 'Evaluated')
          Card(
            color: Theme.of(context).colorScheme.surfaceContainerHighest,
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Evaluation',
                      style: Theme.of(context).textTheme.titleMedium),
                  const Divider(),
                  Text('Marks: ${submission.marks ?? "Not awarded"}'),
                  const SizedBox(height: 8),
                  Text('Remarks: ${submission.remarks ?? "No remarks."}'),
                ],
              ),
            ),
          )
      ],
    );
  }
}