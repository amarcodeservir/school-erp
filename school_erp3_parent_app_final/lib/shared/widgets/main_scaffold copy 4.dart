import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:school_erp_parent_app/features/dashboard/presentation/dashboard_controller.dart';
import 'package:school_erp_parent_app/core/config/app_config.dart';

class MainScaffold extends ConsumerWidget {
  final String title;
  final Widget body;

  const MainScaffold({super.key, required this.title, required this.body});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      appBar: AppBar(
        title: Text(title),
        backgroundColor: Theme.of(context).colorScheme.primary,
        foregroundColor: Theme.of(context).colorScheme.onPrimary,
      ),
      drawer: const AppDrawer(),
      body: body,
    );
  }
}

class AppDrawer extends ConsumerWidget {
  const AppDrawer({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Drawer(
      child: Column(
        children: [
          Expanded(
            child: ListView(
              padding: EdgeInsets.zero,
              children: [
                const DrawerProfileHeader(),
                ListTile(
                  leading: const Icon(Icons.dashboard_outlined),
                  title: const Text('Dashboard'),
                  onTap: () {
                    context.pop(); 
                    // This one stays the same as it's the root
                    context.go('/dashboard');
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.person_outline),
                  title: const Text('Profile'),
                  onTap: () {
                    context.pop();
                    // ✅ All paths are now prefixed with /dashboard
                    context.go('/dashboard/profile'); 
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.calendar_month_outlined),
                  title: const Text('Attendance'),
                  onTap: () {
                    context.pop();
                    context.go('/dashboard/attendance');
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.edit_document),
                  title: const Text('Homework'),
                  onTap: () {
                    context.pop();
                    context.go('/dashboard/homework');
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.assessment_outlined),
                  title: const Text('Exams & Reports'),
                  onTap: () {
                    context.pop();
                    context.go('/dashboard/exams');
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.laptop_chromebook_outlined),
                  title: const Text('Online Exams'),
                  onTap: () {
                    context.pop();
                    context.go('/dashboard/online-exams');
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.table_chart_outlined),
                  title: const Text('Class Timetable'),
                  onTap: () {
                    context.pop();
                    context.go('/dashboard/timetable');
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.account_balance_wallet_outlined),
                  title: const Text('Fees'),
                  onTap: () {
                    context.pop();
                    context.go('/dashboard/fees');
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.campaign_outlined),
                  title: const Text('Notice Board'),
                  onTap: () {
                    context.pop();
                    context.go('/dashboard/notices');
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.bus_alert_outlined),
                  title: const Text('Transport Tracking'),
                  onTap: () {
                    context.pop();
                    context.go('/dashboard/transport');
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.book_outlined),
                  title: const Text('Study Center'),
                  onTap: () {
                    context.pop();
                    context.go('/dashboard/study-center');
                  },
                ),
              ],
            ),
          ),
          
          const Divider(),
          ListTile(
            leading: const Icon(Icons.logout, color: Colors.red),
            title: const Text('Logout', style: TextStyle(color: Colors.red)),
            onTap: () async {
              context.pop(); 
              await ref.read(dashboardControllerProvider.notifier).logout();
              if (context.mounted) {
                // Logout goes to the top-level /login route
                context.go('/login');
              }
            },
          ),
          const SizedBox(height: 16),
        ],
      ),
    );
  }
}

// The DrawerProfileHeader does not need changes, but is included for completeness
class DrawerProfileHeader extends ConsumerWidget {
  const DrawerProfileHeader({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dashboardState = ref.watch(dashboardControllerProvider);
    return dashboardState.when(
      loading: () => const DrawerHeader(child: Center(child: CircularProgressIndicator())),
      error: (err, stack) => const DrawerHeader(child: Text('Could not load profile')),
      data: (state) {
        final student = state.selectedChild;
        if (student == null) return const SizedBox.shrink();

        String? fullImageUrl;
        final relativePath = student['photo_url'];

        if (relativePath != null && relativePath.isNotEmpty) {
          fullImageUrl = relativePath.startsWith('http')
              ? relativePath
              : AppConfig.storageBaseUrl + relativePath;
        }
        
        return GestureDetector(
          onTap: () {
            context.pop();
            // Also update the profile link here
            context.go('/dashboard/profile');
          },
          child: UserAccountsDrawerHeader(
            accountName: Text(student['full_name'], style: const TextStyle(fontWeight: FontWeight.bold)),
            accountEmail: Text('Class: ${student['class']}'),
            currentAccountPicture: CircleAvatar(
              backgroundColor: Theme.of(context).colorScheme.surface,
              backgroundImage: fullImageUrl != null ? NetworkImage(fullImageUrl) : null,
              child: fullImageUrl == null 
                ? Text(
                    student['full_name'][0],
                    style: TextStyle(
                      fontSize: 24,
                      color: Theme.of(context).colorScheme.onSurface,
                    ),
                  ) 
                : null,
            ),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.primary,
            ),
          ),
        );
      },
    );
  }
}