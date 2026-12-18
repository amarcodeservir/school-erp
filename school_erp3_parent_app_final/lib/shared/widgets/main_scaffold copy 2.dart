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
      child: ListView(
        padding: EdgeInsets.zero,
        children: [
          const DrawerProfileHeader(),
          ListTile(
            leading: const Icon(Icons.dashboard_outlined),
            title: const Text('Dashboard'),
            onTap: () {
              context.pop(); // Close the drawer
              context.go('/dashboard');
            },
          ),
          ListTile(
            leading: const Icon(Icons.person_outline),
            title: const Text('Profile'),
            onTap: () {
              context.pop();
              context.go('/profile');
            },
          ),
          ListTile(
            leading: const Icon(Icons.calendar_month_outlined),
            title: const Text('Attendance'),
            onTap: () {
              context.pop();
              context.go('/attendance');
            },
          ),
          ListTile(
            leading: const Icon(Icons.edit_document),
            title: const Text('Homework'),
            onTap: () {
              context.pop();
              context.go('/homework');
            },
          ),
          ListTile(
            leading: const Icon(Icons.assessment_outlined),
            title: const Text('Exams & Reports'),
            onTap: () {
              context.pop();
              context.go('/exams');
            },
          ),
          ListTile(
            leading: const Icon(Icons.laptop_chromebook_outlined),
            title: const Text('Online Exams'),
            onTap: () {
              context.pop();
              context.go('/online-exams');
            },
          ),
          ListTile(
            leading: const Icon(Icons.table_chart_outlined),
            title: const Text('Class Timetable'),
            onTap: () {
              context.pop();
              context.go('/timetable');
            },
          ),
          ListTile(
            leading: const Icon(Icons.account_balance_wallet_outlined),
            title: const Text('Fees'),
            onTap: () {
              context.pop();
              context.go('/fees');
            },
          ),
          ListTile(
            leading: const Icon(Icons.campaign_outlined),
            title: const Text('Notice Board'),
            onTap: () {
              context.pop();
              context.go('/notices');
            },
          ),
          ListTile(
            leading: const Icon(Icons.bus_alert_outlined),
            title: const Text('Transport Tracking'),
            onTap: () {
              context.pop();
              context.go('/transport');
            },
          ),
          ListTile(
            leading: const Icon(Icons.book_outlined),
            title: const Text('Study Center'),
            onTap: () {
              context.pop();
              context.go('/study-center');
            },
          ),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.logout, color: Colors.red),
            title: const Text('Logout', style: TextStyle(color: Colors.red)),
            onTap: () async {
              context.pop(); // Close the drawer first
              await ref.read(dashboardControllerProvider.notifier).logout();
              if (context.mounted) {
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

        // Step 1: Get the relative path from the API response
        String? fullImageUrl;
        final relativePath = student['photo_url'];

        // Step 2: Build the full URL if the path exists
        if (relativePath != null && relativePath.isNotEmpty) {
          if (relativePath.startsWith('http')) {
            fullImageUrl = relativePath;
          } else {
            fullImageUrl = AppConfig.storageBaseUrl + relativePath;
          }
        }
        
        // Optional: Print for debugging
        print('Drawer - Loading image from final URL: $fullImageUrl');

        return GestureDetector(
          onTap: () {
            context.pop(); // Close the drawer first
            context.go('/profile');
          },
          child: UserAccountsDrawerHeader(
            accountName: Text(student['full_name'], style: const TextStyle(fontWeight: FontWeight.bold)),
            accountEmail: Text('Class: ${student['class']}'),
            currentAccountPicture: CircleAvatar(
              backgroundColor: Theme.of(context).colorScheme.surface,
              // =============================================================
              // THE FIX: Use the new `fullImageUrl` variable here
              // =============================================================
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