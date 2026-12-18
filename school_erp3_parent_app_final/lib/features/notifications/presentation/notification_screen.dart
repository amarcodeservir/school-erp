import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:school_erp_parent_app/shared/widgets/main_scaffold.dart';
import 'package:school_erp_parent_app/shared/widgets/error_state_widget.dart';
import 'package:school_erp_parent_app/shared/widgets/empty_state_widget.dart';
import 'package:school_erp_parent_app/shared/widgets/app_skeletons.dart';
import '../../../core/error/app_exception.dart';
import '../data/models/app_notification.dart';
import 'notification_providers.dart';

class NotificationScreen extends ConsumerWidget {
  const NotificationScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(notificationsProvider);

    return MainScaffold(
      title: 'Notifications',
      actions: [
        state.maybeWhen(
          data: (page) => page.unreadCount > 0
              ? IconButton(
                  tooltip: 'Mark all as read',
                  icon: const Icon(Icons.done_all_rounded),
                  onPressed: () => _markAllRead(context, ref),
                )
              : const SizedBox.shrink(),
          orElse: () => const SizedBox.shrink(),
        ),
      ],
      body: state.when(
        loading: () => const AppListSkeleton(),
        error: (err, _) => ErrorStateWidget(
          error: err,
          onRetry: () => ref.refresh(notificationsProvider.future),
        ),
        data: (page) {
          if (page.items.isEmpty) {
            return const EmptyStateWidget(
              title: 'No Notifications',
              message:
                  'Notices and announcements from the school will appear here.',
              icon: Icons.notifications_none_rounded,
            );
          }

          return RefreshIndicator(
            onRefresh: () async {
              ref.invalidate(notificationsProvider);
              ref.invalidate(unreadNotificationCountProvider);
              await ref.read(notificationsProvider.future);
            },
            child: ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
              itemCount: page.items.length,
              separatorBuilder: (_, __) => const SizedBox(height: 12),
              itemBuilder: (context, index) => _NotificationCard(
                notification: page.items[index],
                onTap: () => _open(context, ref, page.items[index]),
              ),
            ),
          );
        },
      ),
    );
  }

  Future<void> _markAllRead(BuildContext context, WidgetRef ref) async {
    try {
      await ref.read(notificationRepositoryProvider).markAllRead();
      ref.invalidate(notificationsProvider);
      ref.invalidate(unreadNotificationCountProvider);
    } on AppException catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.message)));
      }
    }
  }

  Future<void> _open(
      BuildContext context, WidgetRef ref, AppNotification n) async {
    // Mark as read in the background (best-effort) and refresh the badge.
    if (!n.isRead) {
      ref.read(notificationRepositoryProvider).markRead(n.id).then((_) {
        ref.invalidate(notificationsProvider);
        ref.invalidate(unreadNotificationCountProvider);
      }).catchError((_) {});
    }

    if (!context.mounted) return;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => _NotificationDetailSheet(notification: n),
    );
  }
}

class _NotificationCard extends StatelessWidget {
  final AppNotification notification;
  final VoidCallback onTap;
  const _NotificationCard({required this.notification, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).primaryColor;
    final unread = !notification.isRead;

    return Card(
      elevation: 0,
      color: unread ? primary.withValues(alpha: 0.05) : Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: unread ? primary.withValues(alpha: 0.25) : Colors.grey.shade200,
          width: 1.5,
        ),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CircleAvatar(
                radius: 22,
                backgroundColor: primary.withValues(alpha: 0.12),
                child: Icon(_iconFor(notification), color: primary, size: 22),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      notification.title,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: unread ? FontWeight.w700 : FontWeight.w600,
                        color: const Color(0xFF1E293B),
                      ),
                    ),
                    if (notification.body.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        notification.body,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 13,
                          color: Color(0xFF64748B),
                        ),
                      ),
                    ],
                    const SizedBox(height: 6),
                    Text(
                      notification.createdAtHuman,
                      style: TextStyle(
                        fontSize: 11,
                        color: Colors.grey.shade500,
                      ),
                    ),
                  ],
                ),
              ),
              if (unread)
                Container(
                  margin: const EdgeInsets.only(left: 8, top: 4),
                  width: 9,
                  height: 9,
                  decoration: BoxDecoration(
                    color: primary,
                    shape: BoxShape.circle,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NotificationDetailSheet extends StatelessWidget {
  final AppNotification notification;
  const _NotificationDetailSheet({required this.notification});

  @override
  Widget build(BuildContext context) {
    final isNotice = notification.type == 'new_notice';

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              notification.title,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Color(0xFF1E293B),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              notification.createdAtHuman,
              style: TextStyle(fontSize: 12, color: Colors.grey.shade500),
            ),
            const Divider(height: 28),
            if (notification.body.isNotEmpty)
              Text(
                notification.body,
                style: const TextStyle(fontSize: 15, height: 1.5, color: Color(0xFF334155)),
              ),
            const SizedBox(height: 20),
            if (isNotice)
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  icon: const Icon(Icons.campaign_outlined),
                  label: const Text('View on Notice Board'),
                  onPressed: () {
                    Navigator.of(context).pop();
                    context.go('/dashboard/notices');
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }
}

IconData _iconFor(AppNotification n) {
  switch (n.icon ?? n.type) {
    case 'campaign':
    case 'new_notice':
      return Icons.campaign_rounded;
    case 'broadcast':
    case 'manual_broadcast':
      return Icons.podcasts_rounded;
    default:
      return Icons.notifications_rounded;
  }
}
