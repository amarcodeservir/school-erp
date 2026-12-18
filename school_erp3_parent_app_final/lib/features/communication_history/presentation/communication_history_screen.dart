import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:school_erp_parent_app/shared/widgets/main_scaffold.dart';
import 'package:school_erp_parent_app/shared/widgets/error_state_widget.dart';
import 'package:school_erp_parent_app/shared/widgets/empty_state_widget.dart';
import 'package:school_erp_parent_app/shared/widgets/app_skeletons.dart';
import 'communication_history_controller.dart';

/// Combined view with tabs — kept for backward compatibility but no longer
/// linked from the dashboard (the dashboard now links to individual screens).
class CommunicationHistoryScreen extends ConsumerWidget {
  const CommunicationHistoryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return DefaultTabController(
      length: 3,
      child: MainScaffold(
        title: 'Communication History',
        bottom: TabBar(
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white.withAlpha((0.7 * 255).round()),
          indicatorColor: Colors.white,
          tabs: const [
            Tab(icon: Icon(Icons.sms_outlined), text: 'SMS'),
            Tab(icon: Icon(Icons.chat_outlined), text: 'WhatsApp'),
            Tab(icon: Icon(Icons.email_outlined), text: 'Email'),
          ],
        ),
        body: const TabBarView(
          children: [
            CommunicationListView(channel: 'sms'),
            CommunicationListView(channel: 'whatsapp'),
            CommunicationListView(channel: 'mail'),
          ],
        ),
      ),
    );
  }
}

/// Standalone screen for a single communication channel.
/// Used by the dashboard's individual SMS / WhatsApp / Email History routes.
class SingleChannelHistoryScreen extends ConsumerWidget {
  final String channel;
  final String title;

  const SingleChannelHistoryScreen({
    super.key,
    required this.channel,
    required this.title,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return MainScaffold(
      title: title,
      body: CommunicationListView(channel: channel),
    );
  }
}

/// Reusable list view for a single communication channel.
/// Extracted from the old _CommunicationListTab so it can be used both in the
/// tabbed view and in standalone screens.
class CommunicationListView extends ConsumerStatefulWidget {
  final String channel;

  const CommunicationListView({super.key, required this.channel});

  @override
  ConsumerState<CommunicationListView> createState() => _CommunicationListViewState();
}

class _CommunicationListViewState extends ConsumerState<CommunicationListView> {
  int _currentPage = 1;
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final historyState = ref.watch(communicationHistoryProvider('${widget.channel}:$_currentPage'));

    return Column(
      children: [
        // Premium Search Bar (Matching Homework Layout)
        Padding(
          padding: const EdgeInsets.fromLTRB(16.0, 16.0, 16.0, 8.0),
          child: TextField(
            controller: _searchController,
            onChanged: (val) {
              setState(() {
                _searchQuery = val.trim().toLowerCase();
              });
            },
            decoration: InputDecoration(
              hintText: 'Search by recipient, content or status...',
              prefixIcon: const Icon(Icons.search, size: 20),
              suffixIcon: _searchQuery.isNotEmpty
                  ? IconButton(
                      icon: const Icon(Icons.clear, size: 18),
                      onPressed: () {
                        _searchController.clear();
                        setState(() {
                          _searchQuery = '';
                        });
                      },
                    )
                  : null,
              contentPadding: const EdgeInsets.symmetric(vertical: 0, horizontal: 16),
              filled: true,
              fillColor: Colors.grey.shade100,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: Colors.grey.shade300),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: Colors.grey.shade200),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: Theme.of(context).colorScheme.primary, width: 1.5),
              ),
            ),
          ),
        ),

        Expanded(
          child: historyState.when(
            loading: () => const AppListSkeleton(),
            error: (err, stack) => ErrorStateWidget(
              error: err,
              onRetry: () => ref.refresh(communicationHistoryProvider('${widget.channel}:$_currentPage').future),
            ),
            data: (response) {
              List logs = response['data'] ?? [];
              final Map meta = response['meta'] ?? {};
              final int currentPage = meta['current_page'] ?? 1;
              final int lastPage = meta['last_page'] ?? 1;
              final int total = meta['total'] ?? 0;

              // Locally filter logs based on search query
              if (_searchQuery.isNotEmpty) {
                logs = logs.where((logItem) {
                  final recipient = (logItem['recipient'] ?? '').toString().toLowerCase();
                  final content = (logItem['message_content'] ?? '').toString().toLowerCase();
                  final status = (logItem['status'] ?? '').toString().toLowerCase();
                  final subject = (logItem['subject'] ?? '').toString().toLowerCase();
                  return recipient.contains(_searchQuery) ||
                      content.contains(_searchQuery) ||
                      status.contains(_searchQuery) ||
                      subject.contains(_searchQuery);
                }).toList();
              }

              if (logs.isEmpty) {
                IconData icon;
                String title;
                String msg;
                if (widget.channel == 'sms') {
                  icon = Icons.sms_failed_outlined;
                  title = _searchQuery.isNotEmpty ? 'No Search Results' : 'No SMS History';
                  msg = _searchQuery.isNotEmpty
                      ? 'No SMS match your search query.'
                      : 'All SMS notifications sent to you will appear here.';
                } else if (widget.channel == 'whatsapp') {
                  icon = Icons.chat_bubble_outline_rounded;
                  title = _searchQuery.isNotEmpty ? 'No Search Results' : 'No WhatsApp History';
                  msg = _searchQuery.isNotEmpty
                      ? 'No WhatsApp messages match your search query.'
                      : 'All WhatsApp notifications sent to you will appear here.';
                } else {
                  icon = Icons.mail_outline_rounded;
                  title = _searchQuery.isNotEmpty ? 'No Search Results' : 'No Email History';
                  msg = _searchQuery.isNotEmpty
                      ? 'No emails match your search query.'
                      : 'All email notifications sent to you will appear here.';
                }
                return EmptyStateWidget(
                  title: title,
                  message: msg,
                  icon: icon,
                );
              }

              return RefreshIndicator(
                onRefresh: () async {
                  ref.invalidate(communicationHistoryProvider('${widget.channel}:$_currentPage'));
                },
                child: Column(
                  children: [
                    // Subheader showing total item count
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
                      key: ValueKey('${widget.channel}_count'),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: Theme.of(context).colorScheme.primary.withAlpha((0.1 * 255).round()),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              '${widget.channel.toUpperCase()} logs',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                                color: Theme.of(context).colorScheme.primary,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            '$total items',
                            style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                          ),
                        ],
                      ),
                    ),
                    Expanded(
                      child: ListView.separated(
                        padding: const EdgeInsets.fromLTRB(16.0, 4.0, 16.0, 16.0),
                        itemCount: logs.length,
                        separatorBuilder: (context, index) => const SizedBox(height: 12),
                        itemBuilder: (context, index) {
                          final logItem = logs[index];
                          return _buildPremiumLogCard(context, logItem);
                        },
                      ),
                    ),
                    if (lastPage > 1 && _searchQuery.isEmpty)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 8.0, horizontal: 16.0),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            ElevatedButton(
                              onPressed: currentPage > 1
                                  ? () {
                                      setState(() {
                                        _currentPage = currentPage - 1;
                                      });
                                    }
                                  : null,
                              child: const Text('Previous'),
                            ),
                            Text('Page $currentPage of $lastPage'),
                            ElevatedButton(
                              onPressed: currentPage < lastPage
                                  ? () {
                                      setState(() {
                                        _currentPage = currentPage + 1;
                                      });
                                    }
                                  : null,
                              child: const Text('Next'),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildPremiumLogCard(BuildContext context, Map<String, dynamic> logItem) {
    final String recipient = logItem['recipient'] ?? 'N/A';
    final String status = logItem['status'] ?? 'Sent';
    final String subject = logItem['subject'] ?? '';
    final String content = logItem['message_content'] ?? '';
    final String date = logItem['created_at'] ?? 'N/A';

    // Channel-specific colors and visual decorations
    Color channelColor;
    IconData avatarIcon;
    Widget avatarWidget;

    if (widget.channel == 'sms') {
      channelColor = const Color(0xFF1A73E8); // Android Messages Blue
      avatarIcon = Icons.sms_outlined;
      avatarWidget = CircleAvatar(
        backgroundColor: channelColor.withAlpha((0.12 * 255).round()),
        radius: 20,
        child: Icon(avatarIcon, color: channelColor, size: 20),
      );
    } else if (widget.channel == 'whatsapp') {
      channelColor = const Color(0xFF075E54); // WhatsApp Dark Green
      avatarIcon = Icons.chat_bubble_outline_rounded;
      avatarWidget = CircleAvatar(
        backgroundColor: const Color(0xFF25D366).withAlpha((0.15 * 255).round()),
        radius: 20,
        child: const Icon(Icons.chat_outlined, color: Color(0xFF075E54), size: 20),
      );
    } else {
      channelColor = const Color(0xFFEA4335); // Gmail Red
      // Gmail-style solid colored avatar with first character
      final String firstChar = recipient.isNotEmpty ? recipient[0].toUpperCase() : 'M';
      avatarIcon = Icons.mail_outline_rounded;
      avatarWidget = CircleAvatar(
        backgroundColor: channelColor,
        radius: 20,
        child: Text(
          firstChar,
          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16),
        ),
      );
    }

    // Status colors
    Color statusColor = Colors.green.shade600;
    IconData statusIcon = Icons.check_circle_outline_rounded;
    if (status.toLowerCase().contains('fail') || status.toLowerCase().contains('skip')) {
      statusColor = Colors.red.shade600;
      statusIcon = Icons.error_outline_rounded;
    } else if (status.toLowerCase().contains('pend')) {
      statusColor = Colors.orange.shade700;
      statusIcon = Icons.watch_later_outlined;
    }

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        // Matching Homework card border styling
        border: Border.all(color: channelColor.withAlpha((0.15 * 255).round()), width: 1.5),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withAlpha((0.03 * 255).round()),
            blurRadius: 6,
            offset: const Offset(0, 3),
          )
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Thick Accent left border bar (matching Homework screen design)
            Container(
              width: 5,
              color: channelColor,
            ),
            Expanded(
              child: InkWell(
                onTap: () => _showDetailsDialog(context, widget.channel, logItem),
                child: Padding(
                  padding: const EdgeInsets.all(14.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Header Row: Avatar, Recipient, and Status Badge
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          avatarWidget,
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  widget.channel == 'mail' ? 'Recipient' : 'To Number',
                                  style: TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.grey.shade500,
                                    letterSpacing: 0.5,
                                  ),
                                ),
                                Text(
                                  recipient,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 14,
                                    color: Color(0xFF202124),
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ],
                            ),
                          ),
                          // Status Badge
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                              color: statusColor.withAlpha((0.08 * 255).round()),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: statusColor.withAlpha((0.25 * 255).round())),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(statusIcon, size: 12, color: statusColor),
                                const SizedBox(width: 4),
                                Text(
                                  status,
                                  style: TextStyle(
                                    color: statusColor,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 10,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),

                      // Card Content (Styled specifically per channel type)
                      if (widget.channel == 'mail') ...[
                        // Email Subject Styling
                        if (subject.isNotEmpty) ...[
                          Text(
                            subject,
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 13,
                              color: Color(0xFF202124),
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 4),
                        ],
                        Text(
                          content,
                          style: TextStyle(
                            color: Colors.grey.shade600,
                            fontSize: 12.5,
                            height: 1.4,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ] else if (widget.channel == 'whatsapp') ...[
                        // WhatsApp Bubbles Style inside card
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: const Color(0xFFDCF8C6), // WhatsApp light green bubble
                            borderRadius: const BorderRadius.only(
                              topLeft: Radius.circular(0),
                              topRight: Radius.circular(12),
                              bottomLeft: Radius.circular(12),
                              bottomRight: Radius.circular(12),
                            ),
                            border: Border.all(color: const Color(0xFFD4E8C4)),
                          ),
                          child: Text(
                            content,
                            style: const TextStyle(
                              color: Color(0xFF303030),
                              fontSize: 12.5,
                              height: 1.4,
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ] else ...[
                        // Android SMS Bubble Style inside card
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: const Color(0xFFE8F0FE), // Android messages soft blue bubble
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: const Color(0xFFD2E3FC)),
                          ),
                          child: Text(
                            content,
                            style: const TextStyle(
                              color: Color(0xFF1967D2),
                              fontSize: 12.5,
                              height: 1.4,
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],

                      const Divider(height: 24, thickness: 0.8),

                      // Card Footer: Timestamp and Detail Action
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            children: [
                              Icon(Icons.access_time, size: 13, color: Colors.grey.shade400),
                              const SizedBox(width: 4),
                              Text(
                                date,
                                style: TextStyle(
                                  color: Colors.grey.shade500,
                                  fontSize: 11,
                                ),
                              ),
                            ],
                          ),
                          Row(
                            children: [
                              Text(
                                'View details',
                                style: TextStyle(
                                  color: channelColor,
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              Icon(
                                Icons.chevron_right,
                                size: 14,
                                color: channelColor,
                              ),
                            ],
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showDetailsDialog(BuildContext context, String channel, Map<String, dynamic> logItem) {
    showDialog(
      context: context,
      builder: (context) {
        final String recipient = logItem['recipient'] ?? 'N/A';
        final String status = logItem['status'] ?? 'Sent';
        final String reason = logItem['reason'] ?? 'N/A';
        final String subject = logItem['subject'] ?? '';
        final String content = logItem['message_content'] ?? 'N/A';
        final String date = logItem['created_at'] ?? 'N/A';

        Color themeColor = const Color(0xFF1A73E8);
        if (channel == 'whatsapp') {
          themeColor = const Color(0xFF075E54);
        } else if (channel == 'mail') {
          themeColor = const Color(0xFFEA4335);
        }

        return AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          titlePadding: const EdgeInsets.all(0),
          title: Container(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            decoration: BoxDecoration(
              color: themeColor,
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(16),
                topRight: Radius.circular(16),
              ),
            ),
            child: Row(
              children: [
                Icon(
                  channel == 'sms'
                      ? Icons.sms_outlined
                      : channel == 'whatsapp'
                          ? Icons.chat_bubble_outline_rounded
                          : Icons.mail_outline_rounded,
                  color: Colors.white,
                  size: 22,
                ),
                const SizedBox(width: 10),
                Text(
                  '${channel.toUpperCase()} Log Details',
                  style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
                ),
              ],
            ),
          ),
          content: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                _buildDialogField('Recipient', recipient),
                _buildDialogField('Status', status),
                _buildDialogField('Timestamp', date),
                if (reason.isNotEmpty && reason != 'N/A')
                  _buildDialogField('Reason/Details', reason),
                if (channel == 'mail' && subject.isNotEmpty)
                  _buildDialogField('Email Subject', subject),
                const SizedBox(height: 14),
                const Text(
                  'Message Body:',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: Colors.grey),
                ),
                const SizedBox(height: 6),
                Container(
                  width: double.maxFinite,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.grey.shade500.withAlpha((0.06 * 255).round()),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: Colors.grey.shade200),
                  ),
                  child: Text(
                    content,
                    style: TextStyle(
                      fontFamily: 'monospace',
                      fontSize: 12.5,
                      color: Colors.grey.shade800,
                      height: 1.4,
                    ),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(
                'Close',
                style: TextStyle(color: themeColor, fontWeight: FontWeight.bold),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildDialogField(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '$label: ',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Colors.grey.shade700),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(fontSize: 13, color: Colors.black87),
            ),
          ),
        ],
      ),
    );
  }
}
