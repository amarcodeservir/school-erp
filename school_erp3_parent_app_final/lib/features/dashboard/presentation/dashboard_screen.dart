// lib/features/dashboard/presentation/dashboard_screen.dart
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/config/app_theme.dart';
import '../../../core/config/app_config.dart';
import '../../../shared/widgets/main_scaffold.dart' show AppDrawer;
import 'dashboard_controller.dart';
import '../../notifications/presentation/notification_providers.dart';
import '../../notices/presentation/news_alert.dart';
import 'birthday_popup.dart';
import '../../../shared/widgets/app_skeletons.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:flutter/services.dart';

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dashboardState = ref.watch(dashboardControllerProvider);

    return Scaffold(
      drawer: const AppDrawer(),
      floatingActionButton: dashboardState.maybeWhen(
        data: (state) {
          final isChatbotEnabled = state.modules['chatbot'] == true || 
                                   state.modules['chat_bot'] == true || 
                                   state.modules['ai_chat'] == true ||
                                   state.modules['ai_assistant'] == true ||
                                   state.modules['knowledge_base'] == true;
          if (!isChatbotEnabled) return null;

          final logoPath = state.chatbotLogo;
          Widget iconWidget = const Icon(Icons.smart_toy_outlined);
          
          if (logoPath != null && logoPath.isNotEmpty) {
             final fullLogoUrl = AppConfig.getImageUrl(logoPath);
             iconWidget = ClipOval(
                child: Image.network(
                  fullLogoUrl,
                  width: 32,
                  height: 32,
                  fit: BoxFit.cover,
                  errorBuilder: (ctx, err, stack) => const Icon(Icons.smart_toy_outlined),
                ),
             );
          }

          return FloatingActionButton(
            onPressed: () => context.go('/dashboard/chatbot'),
            tooltip: 'Ask AI Help',
            child: iconWidget,
          );
        },
        orElse: () => null,
      ),
      body: dashboardState.when(
        loading: () => const AppDashboardSkeleton(),
        error: (err, stack) => Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.error_outline, size: 48, color: AppColors.error),
              const SizedBox(height: 12),
              Text('Error: $err', textAlign: TextAlign.center),
            ],
          ),
        ),
        data: (state) {
          if (state.children.isEmpty) {
            return const Center(child: Text('No active student records found.'));
          }
          return _DashboardContent(state: state, ref: ref);
        },
      ),
    );
  }
}

// =============================================================================
// Dashboard Content (extracted for clarity)
// =============================================================================
class _DashboardContent extends StatelessWidget {
  final dynamic state;
  final WidgetRef ref;

  const _DashboardContent({required this.state, required this.ref});

  @override
  Widget build(BuildContext context) {
    final counts = state.counts as Map<String, dynamic>;
    final currencySymbol = state.currencySymbol as String;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle(
        statusBarColor: AppColors.primaryDark,
        statusBarIconBrightness: Brightness.light,
      ),
      child: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [AppColors.primary, AppColors.primaryLight],
          ),
        ),
        child: Stack(
          children: [
            // Decorative top right circle
            Positioned(
              top: -40,
              right: -40,
              child: Container(
                width: 200,
                height: 200,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white.withValues(alpha: 0.05),
                ),
              ),
            ),
            // Decorative lower right circle
            Positioned(
              top: 80,
              right: -80,
              child: Container(
                width: 250,
                height: 250,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white.withValues(alpha: 0.05),
                ),
              ),
            ),
            
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // ── Profile Header (fixed at top) ─────────
                _ProfileHeader(state: state, ref: ref),

                // ── Scrollable Body ─────────
                Expanded(
                  child: Container(
                    width: double.infinity,
                    decoration: const BoxDecoration(
                      color: AppColors.surfaceVariant,
                      borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
                    ),
                    child: ClipRRect(
                      borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
                      child: SingleChildScrollView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // ── Carousel Banner ────────────────────────────────────────────
                            // _CarouselBanner(state: state), // Currently hidden per user request

                            // ── Categorized Quick Actions ──────────────────────────────────
                            _CategorizedActionsWidget(
                              counts: counts, 
                              currencySymbol: currencySymbol,
                              modules: state.modules as Map<String, dynamic>,
                            ),

                            const SizedBox(height: 20),

                            // ── School Info Card ───────────────────────────────────────────
                            Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 20),
                              child: _SchoolInfoCard(state: state),
                            ),

                            const SizedBox(height: 12),

                            // ── Footer disclaimer ──────────────────────────────────────────
                            Padding(
                              padding: const EdgeInsets.fromLTRB(20, 0, 20, 100),
                              child: SizedBox(
                                width: double.infinity,
                                child: Text(
                                  'Dashboard data reflects current month status.',
                                  textAlign: TextAlign.center,
                                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                        color: AppColors.textHint,
                                      ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
            // Launch-time popups — birthday wish first, then News Alert.
            // Both funnel through LaunchPopups so they never stack.
            const BirthdayGate(),
            const NewsAlertGate(),
          ],
        ),
      ),
    );
  }
}

class _SearchItem {
  final String title;
  final IconData icon;
  final String route;
  const _SearchItem(this.title, this.icon, this.route);
}

class _SearchSheet extends StatefulWidget {
  final List<_SearchItem> items;
  const _SearchSheet({required this.items});

  @override
  State<_SearchSheet> createState() => _SearchSheetState();
}

class _SearchSheetState extends State<_SearchSheet> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final filtered = _query.isEmpty
        ? widget.items
        : widget.items.where((i) => i.title.toLowerCase().contains(_query.toLowerCase())).toList();

    return DraggableScrollableSheet(
      initialChildSize: 0.65,
      minChildSize: 0.4,
      maxChildSize: 0.85,
      expand: false,
      builder: (context, scrollController) {
        return Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
          child: Column(
            children: [
              // Drag handle
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.border,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 14),
              // Search input
              TextField(
                autofocus: true,
                onChanged: (v) => setState(() => _query = v),
                decoration: InputDecoration(
                  hintText: 'Search here',
                  prefixIcon: const Icon(Icons.search, color: AppColors.textHint, size: 22),
                  suffixIcon: _query.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.close, size: 18, color: AppColors.textHint),
                          onPressed: () => setState(() => _query = ''),
                        )
                      : null,
                  filled: true,
                  fillColor: AppColors.surfaceVariant,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide.none,
                  ),
                  contentPadding: const EdgeInsets.symmetric(vertical: 12),
                ),
              ),
              const SizedBox(height: 16),
              // Grid results
              Expanded(
                child: GridView.builder(
                  controller: scrollController,
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 4,
                    crossAxisSpacing: 8,
                    mainAxisSpacing: 12,
                    childAspectRatio: 0.82,
                  ),
                  itemCount: filtered.length,
                  itemBuilder: (context, index) {
                    final item = filtered[index];
                    return GestureDetector(
                      onTap: () {
                        Navigator.of(context).pop();
                        context.go(item.route);
                      },
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 52,
                            height: 52,
                            decoration: BoxDecoration(
                              color: AppColors.primary.withAlpha(18),
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: Icon(item.icon, color: AppColors.primary, size: 24),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            item.title,
                            textAlign: TextAlign.center,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w500,
                              color: AppColors.textPrimary,
                              height: 1.2,
                            ),
                          ),
                        ],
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

// =============================================================================
// Profile Header — Compact navy banner (inspired by reference design)
// =============================================================================
class _ProfileHeader extends StatelessWidget {
  final dynamic state;
  final WidgetRef ref;

  const _ProfileHeader({required this.state, required this.ref});

  @override
  Widget build(BuildContext context) {
    final student = state.selectedChild;
    if (student == null) return const SizedBox.shrink();

    final name = student['full_name'] as String? ?? 'Student';
    final className = student['class'] as String? ?? '';
    final initial = name.isNotEmpty ? name[0].toUpperCase() : '?';
    final hasMultipleChildren = (state.children as List<dynamic>).length > 1;

    // Build profile image URL (same logic as drawer)
    String? fullImageUrl;
    final relativePath = student['photo_url'];
    if (relativePath != null && (relativePath as String).isNotEmpty) {
      fullImageUrl = AppConfig.getImageUrl(relativePath);
    }

    return Container(
      width: double.infinity,
      color: Colors.transparent,
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(4, 16, 8, 14),
          child: Row(
            children: [
              // Hamburger menu (opens drawer)
              IconButton(
                onPressed: () => Scaffold.of(context).openDrawer(),
                icon: const Icon(Icons.menu, color: Colors.white, size: 24),
                padding: const EdgeInsets.all(8),
                constraints: const BoxConstraints(),
              ),
              const SizedBox(width: 8),
              // Avatar with profile image
              GestureDetector(
                onTap: () => context.go('/dashboard/profile'),
                child: Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: AppColors.tertiary,
                    border: Border.all(color: Colors.white.withAlpha(100), width: 2),
                    image: fullImageUrl != null
                        ? DecorationImage(
                            image: NetworkImage(fullImageUrl),
                            fit: BoxFit.cover,
                          )
                        : null,
                  ),
                  child: fullImageUrl == null
                      ? Center(
                          child: Text(
                            initial,
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: AppColors.primaryDark,
                            ),
                          ),
                        )
                      : null,
                ),
              ),
              const SizedBox(width: 10),
              // Name & class
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      name,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    Text(
                      'Class $className',
                      style: TextStyle(
                        fontSize: 11,
                        color: Colors.white.withAlpha(180),
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
              // Child switcher (compact icon)
              if (hasMultipleChildren)
                _ChildSwitchButton(state: state, ref: ref),
              // Search icon
              _HeaderIconButton(
                icon: Icons.search,
                onTap: () {
                  showModalBottomSheet(
                    context: context,
                    isScrollControlled: true,
                    backgroundColor: AppColors.surface,
                    shape: const RoundedRectangleBorder(
                      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
                    ),
                    builder: (ctx) => _SearchSheet(items: [
                      _SearchItem('Attendance', Icons.calendar_today_outlined, '/dashboard/attendance'),
                      _SearchItem('Homework', Icons.edit_note_outlined, '/dashboard/homework'),
                      _SearchItem('Exams & Reports', Icons.assessment_outlined, '/dashboard/exams'),
                      _SearchItem('Online Exams', Icons.laptop_chromebook_outlined, '/dashboard/online-exams'),
                      _SearchItem('Timetable', Icons.table_chart_outlined, '/dashboard/timetable'),
                      _SearchItem('Fees', Icons.account_balance_wallet_outlined, '/dashboard/fees'),
                      _SearchItem('Notice Board', Icons.campaign_outlined, '/dashboard/notices'),
                      _SearchItem('Transport', Icons.directions_bus_outlined, '/dashboard/transport'),
                      _SearchItem('Study Center', Icons.menu_book_outlined, '/dashboard/study-center'),
                      _SearchItem('Library', Icons.local_library_outlined, '/dashboard/library'),
                      _SearchItem('Calendar', Icons.calendar_month_outlined, '/dashboard/calendar'),
                      _SearchItem('Health', Icons.favorite_outline_rounded, '/dashboard/health'),
                      _SearchItem('Gallery', Icons.photo_library_outlined, '/dashboard/gallery'),
                      _SearchItem('Profile', Icons.person_outline, '/dashboard/profile'),
                      _SearchItem('SMS History', Icons.sms_outlined, '/dashboard/sms-history'),
                      _SearchItem('WhatsApp History', Icons.chat_bubble_outline_rounded, '/dashboard/whatsapp-history'),
                      _SearchItem('Email History', Icons.mail_outline_rounded, '/dashboard/email-history'),
                      _SearchItem('School Visits', Icons.school_outlined, '/dashboard/school-visits'),
                      _SearchItem('Parent–Teacher Meetings', Icons.groups_2_outlined, '/dashboard/ptm'),
                      _SearchItem('Evaluated Answer Sheets', Icons.fact_check_outlined, '/dashboard/evaluated-sheets'),
                      _SearchItem('Lesson Planner', Icons.menu_book_outlined, '/dashboard/lesson-plans'),
                      _SearchItem('Classwork & Logbook', Icons.history_edu_outlined, '/dashboard/classwork'),
                    ]),
                  );
                },
              ),
              // Notification bell with unread badge
              const _NotificationBell(),
            ],
          ),
        ),
      ),
    );
  }
}

/// Notification bell that shows an unread-count badge and opens the Notice Board.
class _NotificationBell extends ConsumerWidget {
  const _NotificationBell();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dashboardState = ref.watch(dashboardControllerProvider);
    final count = dashboardState.maybeWhen(
      data: (state) {
        final counts = state.counts as Map<String, dynamic>? ?? {};
        return (counts['notices'] as num?)?.toInt() ?? 0;
      },
      orElse: () => 0,
    );

    const bell = Icon(Icons.notifications_outlined, color: Colors.white, size: 22);

    return GestureDetector(
      onTap: () => context.go('/dashboard/notices'),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4),
        child: count > 0
            ? Badge(
                label: Text(count > 99 ? '99+' : '$count'),
                child: bell,
              )
            : bell,
      ),
    );
  }
}

/// Compact 36×36 icon button for header row
class _HeaderIconButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  const _HeaderIconButton({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4),
        child: Icon(icon, color: Colors.white, size: 22),
      ),
    );
  }
}

// =============================================================================
// Child Switch Button — Compact icon that opens bottom sheet picker
// =============================================================================
class _ChildSwitchButton extends StatelessWidget {
  final dynamic state;
  final WidgetRef ref;

  const _ChildSwitchButton({required this.state, required this.ref});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => _showChildPicker(context),
      child: const Padding(
        padding: EdgeInsets.symmetric(horizontal: 4),
        child: Icon(Icons.swap_horiz_rounded, color: Colors.white, size: 22),
      ),
    );
  }

  void _showChildPicker(BuildContext context) {
    final children = state.children as List<dynamic>;
    final selectedChild = state.selectedChild;

    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Drag handle
                Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.border,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  'Switch Student',
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 12),
                ...children.map((child) {
                  final isSelected = child == selectedChild;
                  final childName = child['full_name'] as String? ?? '';
                  final childClass = child['class'] as String? ?? '';
                  final childInitial = childName.isNotEmpty ? childName[0].toUpperCase() : '?';

                  // Build child image URL
                  String? childImageUrl;
                  final childPhoto = child['photo_url'];
                  if (childPhoto != null && (childPhoto as String).isNotEmpty) {
                    childImageUrl = AppConfig.getImageUrl(childPhoto);
                  }

                  return Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Material(
                      color: isSelected ? AppColors.primary.withAlpha(15) : Colors.transparent,
                      borderRadius: BorderRadius.circular(12),
                      child: ListTile(
                        onTap: () {
                          Navigator.of(ctx).pop();
                          if (!isSelected) {
                            ref.read(dashboardControllerProvider.notifier).selectChild(child);
                          }
                        },
                        leading: CircleAvatar(
                          radius: 20,
                          backgroundColor: AppColors.tertiary,
                          backgroundImage: childImageUrl != null ? NetworkImage(childImageUrl) : null,
                          child: childImageUrl == null
                              ? Text(childInitial, style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.primaryDark))
                              : null,
                        ),
                        title: Text(childName, style: TextStyle(
                          fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                          fontSize: 14,
                        )),
                        subtitle: Text('Class: $childClass', style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                        trailing: isSelected
                            ? Icon(Icons.check_circle, color: AppColors.primary, size: 20)
                            : const Icon(Icons.circle_outlined, color: AppColors.border, size: 20),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        dense: true,
                        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
                      ),
                    ),
                  );
                }),
                const SizedBox(height: 8),
              ],
            ),
          ),
        );
      },
    );
  }
}

// =============================================================================
// Carousel Banner — Auto-scrolling notices/events
// =============================================================================
class _CarouselBanner extends StatefulWidget {
  final dynamic state;
  const _CarouselBanner({required this.state});

  @override
  State<_CarouselBanner> createState() => _CarouselBannerState();
}

class _CarouselBannerState extends State<_CarouselBanner> {
  late final PageController _pageController;
  Timer? _autoScrollTimer;
  int _currentPage = 0;

  List<Map<String, String>> get _bannerItems {
    final items = <Map<String, String>>[];

    // Add school info as first banner
    final schoolName = widget.state.schoolDetails['name'] as String? ?? 'Welcome';
    final session = widget.state.academicSession as String? ?? '';
    items.add({
      'title': schoolName,
      'subtitle': 'Academic Session: $session',
      'icon': 'school',
    });

    // Add counts-based banners
    final counts = widget.state.counts as Map<String, dynamic>;
    final homeworkCount = counts['homework'] as num? ?? 0;
    if (homeworkCount > 0) {
      items.add({
        'title': '$homeworkCount Pending Homework',
        'subtitle': 'Complete your assignments on time',
        'icon': 'homework',
      });
    }

    final noticeCount = counts['notices'] as num? ?? 0;
    if (noticeCount > 0) {
      items.add({
        'title': '$noticeCount New Notices',
        'subtitle': 'Stay updated with school announcements',
        'icon': 'notice',
      });
    }

    final dueFees = counts['due_fees'] as num? ?? 0;
    if (dueFees > 0) {
      final symbol = widget.state.currencySymbol as String;
      items.add({
        'title': 'Fees Due: $symbol${dueFees.toStringAsFixed(0)}',
        'subtitle': 'Tap to view and pay pending fees',
        'icon': 'fees',
      });
    }

    if (items.length == 1) {
      items.add({
        'title': 'All Caught Up!',
        'subtitle': 'No pending items at the moment',
        'icon': 'check',
      });
    }

    return items;
  }

  @override
  void initState() {
    super.initState();
    _pageController = PageController(viewportFraction: 0.92);
    _startAutoScroll();
  }

  void _startAutoScroll() {
    _autoScrollTimer = Timer.periodic(const Duration(seconds: 4), (_) {
      if (!mounted || _bannerItems.length <= 1) return;
      _currentPage = (_currentPage + 1) % _bannerItems.length;
      _pageController.animateToPage(
        _currentPage,
        duration: const Duration(milliseconds: 400),
        curve: Curves.easeInOut,
      );
    });
  }

  @override
  void dispose() {
    _autoScrollTimer?.cancel();
    _pageController.dispose();
    super.dispose();
  }

  IconData _getIcon(String key) {
    switch (key) {
      case 'school': return Icons.school_outlined;
      case 'homework': return Icons.edit_note_outlined;
      case 'notice': return Icons.campaign_outlined;
      case 'fees': return Icons.account_balance_wallet_outlined;
      case 'check': return Icons.check_circle_outline;
      default: return Icons.info_outline;
    }
  }

  @override
  Widget build(BuildContext context) {
    final items = _bannerItems;

    return Column(
      children: [
        SizedBox(
          height: 100,
          child: PageView.builder(
            controller: _pageController,
            itemCount: items.length,
            onPageChanged: (index) => setState(() => _currentPage = index),
            itemBuilder: (context, index) {
              final item = items[index];
              return Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
                child: Container(
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppColors.border, width: 0.5),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withAlpha(12),
                        blurRadius: 8,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                    child: Row(
                      children: [
                        Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            color: AppColors.primary.withAlpha(20),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Icon(
                            _getIcon(item['icon'] ?? ''),
                            color: AppColors.primary,
                            size: 24,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                item['title'] ?? '',
                                style: const TextStyle(
                                  color: AppColors.textPrimary,
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              const SizedBox(height: 2),
                              Text(
                                item['subtitle'] ?? '',
                                style: const TextStyle(
                                  color: AppColors.textSecondary,
                                  fontSize: 11,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ),
                        ),
                        const Icon(Icons.arrow_forward_ios, size: 14, color: AppColors.textHint),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
        // Page indicators
        if (items.length > 1)
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(items.length, (index) {
              return AnimatedContainer(
                duration: const Duration(milliseconds: 300),
                margin: const EdgeInsets.symmetric(horizontal: 3),
                width: _currentPage == index ? 20 : 6,
                height: 6,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(3),
                  color: _currentPage == index
                      ? AppColors.primary
                      : AppColors.border,
                ),
              );
            }),
          ),
      ],
    );
  }
}

// =============================================================================
// Categorized Actions Sections
// =============================================================================
class _CategorizedActionsWidget extends StatelessWidget {
  final Map<String, dynamic> counts;
  final String currencySymbol;
  final Map<String, dynamic> modules;

  const _CategorizedActionsWidget({
    required this.counts, 
    required this.currencySymbol,
    required this.modules,
  });

  String? _formatCount(dynamic value) {
    if (value == null || value == 0) return null;
    return value.toString();
  }

  String? _formatFees(dynamic value, String symbol) {
    if (value == null || value == 0) return null;
    final num amount = value is num ? value : 0;
    if (amount <= 0) return null;
    return '$symbol${amount.toStringAsFixed(0)}';
  }

  @override
  Widget build(BuildContext context) {
    final quickAccess = [
      _QuickActionData('Attendance', Icons.calendar_today_outlined, AppColors.iconBgAttendance, AppColors.iconFgAttendance, '/dashboard/attendance', badge: _formatCount(counts['absent_days']), badgeLabel: 'Absent'),
      _QuickActionData('Homework', Icons.edit_note_outlined, AppColors.iconBgHomework, AppColors.iconFgHomework, '/dashboard/homework', badge: _formatCount(counts['homework'])),
      _QuickActionData('Classwork', Icons.history_edu_outlined, AppColors.iconBgClasswork, AppColors.iconFgClasswork, '/dashboard/classwork'),
      _QuickActionData('Notice Board', Icons.campaign_outlined, AppColors.iconBgNotices, AppColors.iconFgNotices, '/dashboard/notices', badge: _formatCount(counts['notices'])),
      _QuickActionData('Fees', Icons.account_balance_wallet_outlined, AppColors.iconBgFees, AppColors.iconFgFees, '/dashboard/fees', badge: _formatFees(counts['due_fees'], currencySymbol)),
      _QuickActionData('Timetable', Icons.table_chart_outlined, AppColors.iconBgTimetable, AppColors.iconFgTimetable, '/dashboard/timetable'),
      _QuickActionData('Exams', Icons.assessment_outlined, AppColors.iconBgExams, AppColors.iconFgExams, '/dashboard/exams', badge: _formatCount(counts['exams'])),
      _QuickActionData('Study Center', Icons.menu_book_outlined, AppColors.iconBgStudyCenter, AppColors.iconFgStudyCenter, '/dashboard/study-center'),
    ];

    final academics = [
      _QuickActionData('Attendance', Icons.calendar_today_outlined, AppColors.iconBgAttendance, AppColors.iconFgAttendance, '/dashboard/attendance', badge: _formatCount(counts['absent_days']), badgeLabel: 'Absent'),
      _QuickActionData('Homework', Icons.edit_note_outlined, AppColors.iconBgHomework, AppColors.iconFgHomework, '/dashboard/homework', badge: _formatCount(counts['homework'])),
      _QuickActionData('Exams', Icons.assessment_outlined, AppColors.iconBgExams, AppColors.iconFgExams, '/dashboard/exams', badge: _formatCount(counts['exams'])),
      if (modules['cbc'] == true)
        _QuickActionData('CBC Reports', Icons.workspace_premium_outlined, const Color(0xFFE3F2FD), const Color(0xFF1565C0), '/dashboard/cbc'),
      if (modules['assessment'] == true)
        _QuickActionData('Assessments', Icons.fact_check_outlined, const Color(0xFFEDE7F6), const Color(0xFF5E35B1), '/dashboard/assessment'),
      _QuickActionData('Timetable', Icons.table_chart_outlined, AppColors.iconBgTimetable, AppColors.iconFgTimetable, '/dashboard/timetable'),
      _QuickActionData('Evaluated Sheets', Icons.fact_check_outlined, AppColors.iconBgOsm, AppColors.iconFgOsm, '/dashboard/evaluated-sheets'),
      _QuickActionData('Lesson Planner', Icons.menu_book_outlined, AppColors.iconBgLessonPlan, AppColors.iconFgLessonPlan, '/dashboard/lesson-plans'),
      _QuickActionData('Syllabus', Icons.import_contacts_outlined, const Color(0xFFE8F5E9), const Color(0xFF2E7D32), '/dashboard/syllabus'),
    ];

    final elearning = [
      _QuickActionData('Classwork', Icons.history_edu_outlined, AppColors.iconBgClasswork, AppColors.iconFgClasswork, '/dashboard/classwork'),
      _QuickActionData('Study Center', Icons.menu_book_outlined, AppColors.iconBgStudyCenter, AppColors.iconFgStudyCenter, '/dashboard/study-center'),
      _QuickActionData('Online Exams', Icons.laptop_chromebook_outlined, AppColors.iconBgOnlineExam, AppColors.iconFgOnlineExam, '/dashboard/online-exams', badge: _formatCount(counts['online_exams'])),
      _QuickActionData('Library', Icons.local_library_outlined, AppColors.iconBgLibrary, AppColors.iconFgLibrary, '/dashboard/library'),
      _QuickActionData('Live Classes', Icons.live_tv_outlined, const Color(0xFFFFEBEE), const Color(0xFFD32F2F), '/dashboard/live-classes'),
    ];

    final communication = [
      _QuickActionData('Notice Board', Icons.campaign_outlined, AppColors.iconBgNotices, AppColors.iconFgNotices, '/dashboard/notices', badge: _formatCount(counts['notices'])),
      _QuickActionData('Events', Icons.event_note_outlined, const Color(0xFFFFF3E0), const Color(0xFFE65100), '/dashboard/events'),
      _QuickActionData('Calendar', Icons.calendar_month_outlined, AppColors.iconBgCalendar, AppColors.iconFgCalendar, '/dashboard/calendar'),
      _QuickActionData('Gallery', Icons.photo_library_outlined, AppColors.iconBgGallery, AppColors.iconFgGallery, '/dashboard/gallery'),
      _QuickActionData('SMS', Icons.sms_outlined, AppColors.iconBgSmsHistory, AppColors.iconFgSmsHistory, '/dashboard/sms-history'),
      _QuickActionData('WhatsApp', Icons.chat_bubble_outline_rounded, AppColors.iconBgWhatsappHistory, AppColors.iconFgWhatsappHistory, '/dashboard/whatsapp-history'),
      _QuickActionData('Email', Icons.mail_outline_rounded, AppColors.iconBgEmailHistory, AppColors.iconFgEmailHistory, '/dashboard/email-history'),
      _QuickActionData('PTM', Icons.groups_2_outlined, AppColors.iconBgPtm, AppColors.iconFgPtm, '/dashboard/ptm'),
    ];

    final campusAdmin = [
      _QuickActionData('Transport', Icons.directions_bus_outlined, AppColors.iconBgTransport, AppColors.iconFgTransport, '/dashboard/transport'),
      _QuickActionData('Health', Icons.favorite_outline_rounded, AppColors.iconBgHealth, AppColors.iconFgHealth, '/dashboard/health'),
      _QuickActionData('School Visits', Icons.school_outlined, AppColors.iconBgVisits, AppColors.iconFgVisits, '/dashboard/school-visits'),
      _QuickActionData('Profile', Icons.person_outline, AppColors.iconBgProfile, AppColors.iconFgProfile, '/dashboard/profile'),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSection(context, 'QUICK ACCESS', quickAccess, isFirst: true),
        _buildSection(context, 'ACADEMICS', academics),
        _buildSection(context, 'E-LEARNING', elearning),
        _buildSection(context, 'COMMUNICATION', communication),
        _buildSection(context, 'CAMPUS & ADMIN', campusAdmin),
      ],
    );
  }

  Widget _buildSection(BuildContext context, String title, List<_QuickActionData> actions, {bool isFirst = false}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (!isFirst)
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 20),
            child: Divider(height: 32, color: AppColors.border),
          ),
        Padding(
          padding: EdgeInsets.fromLTRB(20, isFirst ? 16 : 0, 20, 14),
          child: Text(
            title,
            style: Theme.of(context).textTheme.labelLarge?.copyWith(
                  color: AppColors.textSecondary,
                  letterSpacing: 1.2,
                  fontWeight: FontWeight.w700,
                ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: GridView.builder(
            padding: EdgeInsets.zero,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 4,
              crossAxisSpacing: 12,
              mainAxisSpacing: 16,
              childAspectRatio: 0.78,
            ),
            itemCount: actions.length,
            itemBuilder: (context, index) {
              return _QuickActionItem(data: actions[index]);
            },
          ),
        ),
        const SizedBox(height: 12),
        if (!isFirst) const SizedBox(height: 8),
      ],
    );
  }
}

class _QuickActionData {
  final String title;
  final IconData icon;
  final Color bgColor;
  final Color fgColor;
  final String route;
  final String? badge;
  final String? badgeLabel;

  const _QuickActionData(this.title, this.icon, this.bgColor, this.fgColor, this.route, {this.badge, this.badgeLabel});
}

class _QuickActionItem extends StatelessWidget {
  final _QuickActionData data;
  const _QuickActionItem({required this.data});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => context.go(data.route),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Stack(
            clipBehavior: Clip.none,
            children: [
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  // Gradient deepens toward the module colour for dimensionality.
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      data.bgColor,
                      Color.alphaBlend(
                          data.fgColor.withValues(alpha: 0.20), data.bgColor),
                    ],
                  ),
                  border: Border.all(
                      color: data.fgColor.withValues(alpha: 0.14), width: 1),
                  // Soft coloured shadow makes the icon lift off the page.
                  boxShadow: [
                    BoxShadow(
                      color: data.fgColor.withValues(alpha: 0.28),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Icon(data.icon, color: data.fgColor, size: 27),
              ),
              if (data.badge != null)
                Positioned(
                  top: -6,
                  right: -6,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                    decoration: BoxDecoration(
                      color: AppColors.secondary,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Colors.white, width: 1.5),
                    ),
                    child: Text(
                      data.badge!,
                      style: const TextStyle(color: Colors.white, fontSize: 9, fontWeight: FontWeight.bold),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            data.title,
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: AppColors.textPrimary,
                  fontWeight: FontWeight.w500,
                ),
          ),
        ],
      ),
    );
  }
}

// =============================================================================
// School Info Card
// =============================================================================
class _SchoolInfoCard extends StatelessWidget {
  final dynamic state;
  const _SchoolInfoCard({required this.state});

  Future<void> _launchUrl(String url) async {
    final uri = Uri.parse(url);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri);
    }
  }

  @override
  Widget build(BuildContext context) {
    final school = state.schoolDetails;
    
    String? fullLogoUrl;
    final logoPath = school['logo'] ?? school['logo_url'] ?? school['image'];
    if (logoPath != null && logoPath.toString().isNotEmpty) {
      fullLogoUrl = AppConfig.getImageUrl(logoPath.toString());
    }

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border, width: 0.5),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withAlpha(8),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: AppColors.tertiaryLight,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.tertiary.withAlpha(50)),
                  image: fullLogoUrl != null
                      ? DecorationImage(
                          image: NetworkImage(fullLogoUrl),
                          fit: BoxFit.contain,
                        )
                      : null,
                ),
                child: fullLogoUrl == null
                    ? Icon(Icons.school_outlined, color: AppColors.tertiary, size: 28)
                    : null,
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      school['name'] ?? 'School Name',
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                      decoration: BoxDecoration(
                        color: AppColors.primary.withAlpha(15),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        'Session: ${state.academicSession}',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                          color: AppColors.primary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          const Divider(height: 1, color: AppColors.border),
          const SizedBox(height: 16),
          
          if (school['address'] != null && school['address'].toString().isNotEmpty) ...[
            _infoRow(context, Icons.location_on_outlined, school['address'].toString()),
            const SizedBox(height: 12),
          ],
          
          Row(
            children: [
              if (school['phone'] != null && school['phone'].toString().isNotEmpty)
                Expanded(
                  child: GestureDetector(
                    onTap: () => _launchUrl('tel:${school['phone']}'),
                    child: _infoRow(context, Icons.phone_outlined, school['phone'].toString(), isLink: true),
                  ),
                ),
              if (school['email'] != null && school['email'].toString().isNotEmpty)
                Expanded(
                  child: GestureDetector(
                    onTap: () => _launchUrl('mailto:${school['email']}'),
                    child: _infoRow(context, Icons.email_outlined, school['email'].toString(), overflow: true, isLink: true),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _infoRow(BuildContext context, IconData icon, String text, {bool overflow = false, bool isLink = false}) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 2),
          child: Icon(icon, size: 16, color: isLink ? AppColors.primary : AppColors.textHint),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            text,
            style: TextStyle(
              fontSize: 12,
              color: isLink ? AppColors.primary : AppColors.textSecondary,
              fontWeight: isLink ? FontWeight.w500 : FontWeight.normal,
            ),
            overflow: overflow ? TextOverflow.ellipsis : null,
          ),
        ),
      ],
    );
  }
}