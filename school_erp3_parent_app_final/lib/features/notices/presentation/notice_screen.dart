import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:school_erp_parent_app/shared/widgets/main_scaffold.dart';
import 'package:school_erp_parent_app/shared/widgets/error_state_widget.dart';
import 'package:school_erp_parent_app/shared/widgets/empty_state_widget.dart';
import 'package:school_erp_parent_app/shared/widgets/app_skeletons.dart';
import '../data/models/notice.dart';
import 'notice_controller.dart';
import 'package:flutter_html/flutter_html.dart';
// 1. IMPORT THE INTL PACKAGE
import 'package:intl/intl.dart';

class NoticeScreen extends ConsumerWidget {
  const NoticeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return MainScaffold(
      title: 'Notice Board',
      body: _NoticeListTab(),
    );
  }
}

class _NoticeListTab extends ConsumerStatefulWidget {
  @override
  ConsumerState<_NoticeListTab> createState() => _NoticeListTabState();
}

class _NoticeListTabState extends ConsumerState<_NoticeListTab> {
  String _searchQuery = '';
  bool _isAscending = false;

  String _cleanHtmlText(String htmlString) {
    // Basic cleanup of HTML tags and common entities for preview
    return htmlString
        .replaceAll(RegExp(r'<[^>]*>'), ' ')
        .replaceAll(RegExp(r'&nbsp;|&amp;|&lt;|&gt;|&quot;|&#39;'), ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
  }

  @override
  Widget build(BuildContext context) {
    final noticeState = ref.watch(noticeControllerProvider);

    return noticeState.when(
      loading: () => const AppListSkeleton(hasLeading: false),
      error: (err, stack) => ErrorStateWidget(
        error: err,
        onRetry: () => ref.refresh(noticeControllerProvider.future),
      ),
      data: (notices) {
        if (notices.isEmpty) {
          return const EmptyStateWidget(
            title: 'Empty Notice Board',
            message: 'Important announcements and circulars will be posted here.',
            icon: Icons.campaign_rounded,
          );
        }

        var filteredNotices = _searchQuery.isEmpty
            ? List.of(notices)
            : notices
                .where((notice) =>
                    notice.title.toLowerCase().contains(_searchQuery.toLowerCase()))
                .toList();

        filteredNotices.sort((a, b) {
          // Priority always floats to the top (urgent → high → normal),
          // then date according to the ascending/descending toggle.
          final byPriority = b.priorityRank.compareTo(a.priorityRank);
          if (byPriority != 0) return byPriority;
          return _isAscending
              ? a.publishedAt.compareTo(b.publishedAt)
              : b.publishedAt.compareTo(a.publishedAt);
        });

        return RefreshIndicator(
          onRefresh: () => ref.refresh(noticeControllerProvider.future),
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
                          hintText: 'Search notices...',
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
                child: filteredNotices.isEmpty
                    ? const Center(child: Text('No matching notices found.'))
                    : ListView.separated(
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                        itemCount: filteredNotices.length,
                        separatorBuilder: (context, index) => const SizedBox(height: 14),
                        itemBuilder: (context, index) {
                          final notice = filteredNotices[index];
                          final formattedDate = DateFormat('d MMM, yyyy')
                              .format(notice.publishedAt.toLocal());
                          final primary = Theme.of(context).primaryColor;

                          return Container(
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(color: Colors.grey.shade200),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.04),
                                  blurRadius: 10,
                                  offset: const Offset(0, 3),
                                ),
                              ],
                            ),
                            clipBehavior: Clip.antiAlias,
                            child: InkWell(
                              onTap: () {
                                context.go('/dashboard/notices/detail', extra: notice);
                              },
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  // Tinted date header band
                                  Container(
                                    width: double.infinity,
                                    color: primary.withAlpha(18),
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 16, vertical: 10),
                                    child: Row(
                                      children: [
                                        Icon(Icons.calendar_today_rounded,
                                            size: 13, color: primary),
                                        const SizedBox(width: 6),
                                        Text(
                                          formattedDate,
                                          style: TextStyle(
                                            fontSize: 12.5,
                                            fontWeight: FontWeight.w700,
                                            color: primary,
                                          ),
                                        ),
                                        const Spacer(),
                                        if (notice.priority != 'normal')
                                          PriorityBadge(priority: notice.priority),
                                      ],
                                    ),
                                  ),
                                  // Body: title + preview
                                  Padding(
                                    padding: const EdgeInsets.all(16),
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          notice.title,
                                          style: TextStyle(
                                            fontSize: 15.5,
                                            fontWeight: FontWeight.w700,
                                            color: primary,
                                            height: 1.3,
                                          ),
                                        ),
                                        const SizedBox(height: 6),
                                        Text(
                                          _cleanHtmlText(notice.contentPreview),
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            fontSize: 13,
                                            height: 1.4,
                                            color: Colors.grey.shade600,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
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
    );
  }
}

// Events code has been moved to events_screen.dart


/// Small coloured pill shown on high/urgent notices.
class PriorityBadge extends StatelessWidget {
  final String priority;
  const PriorityBadge({super.key, required this.priority});

  @override
  Widget build(BuildContext context) {
    final isUrgent = priority == 'urgent';
    final color = isUrgent ? const Color(0xFFDC2626) : const Color(0xFFD97706);
    final label = isUrgent ? 'URGENT' : 'HIGH';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.4)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            isUrgent ? Icons.priority_high_rounded : Icons.flag_rounded,
            size: 12,
            color: color,
          ),
          const SizedBox(width: 3),
          Text(
            label,
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w700,
              color: color,
              letterSpacing: 0.3,
            ),
          ),
        ],
      ),
    );
  }
}

class NoticeDetailScreen extends StatelessWidget {
  final Notice notice;
  const NoticeDetailScreen({super.key, required this.notice});

  @override
  Widget build(BuildContext context) {
    // Also format the date on the detail screen
    final formattedDate = DateFormat('d MMMM, yyyy \'at\' h:mm a').format(notice.publishedAt.toLocal());

    return Scaffold(
      appBar: AppBar(
        title: Text(notice.title),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Use the new formatted date string here too
            Text(
              'Published on: $formattedDate',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const Divider(height: 24),
            Html(
              data: notice.contentHtml,
              style: { "body": Style(fontSize: FontSize(16.0), lineHeight: LineHeight.em(1.5))},
            ),
          ],
        ),
      ),
    );
  }
}