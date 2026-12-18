import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_html/flutter_html.dart';
import 'package:school_erp_parent_app/core/storage/secure_storage_service.dart';
import 'package:school_erp_parent_app/shared/presentation/launch_popups.dart';
import 'package:school_erp_parent_app/features/dashboard/presentation/dashboard_controller.dart';
import '../data/models/notice.dart';
import '../data/notice_repository.dart';
import 'notice_screen.dart' show PriorityBadge;

/// The active "News Alert" popup notice for the selected child (or null).
final popupNoticeProvider = FutureProvider.autoDispose<Notice?>((ref) async {
  final selectedChild =
      ref.watch(dashboardControllerProvider).value?.selectedChild;
  if (selectedChild == null) return null;
  return NoticeRepository().getPopupNotice(studentId: selectedChild['id']);
});

/// Invisible widget that, once the dashboard has a selected child, fetches the
/// active popup notice and shows it as a launch-time "News Alert" dialog —
/// unless the user previously tapped "Don't Show Again" for that notice.
///
/// Drop one instance into the dashboard tree. A per-run guard ensures the
/// dialog isn't re-shown when navigating back to the dashboard.
class NewsAlertGate extends ConsumerStatefulWidget {
  const NewsAlertGate({super.key});

  @override
  ConsumerState<NewsAlertGate> createState() => _NewsAlertGateState();
}

class _NewsAlertGateState extends ConsumerState<NewsAlertGate> {
  /// Popup ids already handled in this app run (shown or skipped).
  static final Set<int> _handledThisRun = {};

  @override
  Widget build(BuildContext context) {
    // Re-evaluate whenever the popup query resolves. The guard below keeps it
    // idempotent, so reading it from build is safe.
    ref.watch(popupNoticeProvider).whenData(_maybeShow);
    return const SizedBox.shrink();
  }

  Future<void> _maybeShow(Notice? notice) async {
    if (notice == null || _handledThisRun.contains(notice.id)) return;
    _handledThisRun.add(notice.id);

    final dismissed = await SecureStorageService().getDismissedPopupIds();
    if (dismissed.contains(notice.id)) return;
    if (!mounted) return;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      LaunchPopups.enqueue(() {
        if (!context.mounted) return Future<void>.value();
        return showDialog<void>(
          context: context,
          barrierDismissible: false,
          builder: (_) => NewsAlertDialog(notice: notice),
        );
      });
    });
  }
}

/// The "News Alert" modal: title + HTML body, with "Don't Show Again" / "Close".
class NewsAlertDialog extends StatelessWidget {
  final Notice notice;
  const NewsAlertDialog({super.key, required this.notice});

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).primaryColor;
    final size = MediaQuery.of(context).size;

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 40),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: size.height * 0.75),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.campaign_rounded, color: primary, size: 24),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      notice.title,
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: primary,
                        height: 1.2,
                      ),
                    ),
                  ),
                  if (notice.priority != 'normal') ...[
                    const SizedBox(width: 8),
                    PriorityBadge(priority: notice.priority),
                  ],
                ],
              ),
              const Divider(height: 20),
              Flexible(
                child: SingleChildScrollView(
                  child: Html(
                    data: notice.contentHtml,
                    style: {
                      "body": Style(
                        margin: Margins.zero,
                        fontSize: FontSize(14.5),
                        lineHeight: LineHeight.em(1.4),
                      ),
                    },
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: FilledButton(
                      onPressed: () async {
                        await SecureStorageService().addDismissedPopupId(notice.id);
                        if (context.mounted) Navigator.of(context).pop();
                      },
                      child: const Text("Don't Show Again"),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.of(context).pop(),
                      child: const Text('Close'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
