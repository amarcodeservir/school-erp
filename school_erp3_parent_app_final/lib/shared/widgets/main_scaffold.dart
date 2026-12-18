import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:school_erp_parent_app/core/error/app_exception.dart';
import 'package:go_router/go_router.dart';
import 'package:school_erp_parent_app/features/dashboard/presentation/dashboard_controller.dart';
import 'package:school_erp_parent_app/features/auth/presentation/auth_controller.dart';
import 'package:school_erp_parent_app/core/storage/secure_storage_service.dart';
import 'package:school_erp_parent_app/core/config/app_config.dart';
import 'package:school_erp_parent_app/core/config/app_theme.dart';

class MainScaffold extends ConsumerWidget {
  final String title;
  final Widget body;
  final List<Widget>? actions;
  final Widget? floatingActionButton;
  final PreferredSizeWidget? bottom;

  const MainScaffold({
    super.key,
    required this.title,
    required this.body,
    this.actions,
    this.floatingActionButton,
    this.bottom,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      appBar: AppBar(
        title: Text(title),
        backgroundColor: Theme.of(context).colorScheme.primary,
        foregroundColor: Theme.of(context).colorScheme.onPrimary,
        actions: actions,
        bottom: bottom,
      ),
      drawer: const AppDrawer(),
      body: body,
      floatingActionButton: floatingActionButton,
    );
  }
}

class AppDrawer extends ConsumerWidget {
  const AppDrawer({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Drawer(
      child: SafeArea(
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
                      context.go('/dashboard');
                    },
                  ),
                  ListTile(
                    leading: const Icon(Icons.person_outline),
                    title: const Text('Profile'),
                    onTap: () {
                      context.pop();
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
                    leading: const Icon(Icons.history_edu_outlined),
                    title: const Text('Communication History'),
                    onTap: () {
                      context.pop();
                      context.go('/dashboard/communication-history');
                    },
                  ),
                  ListTile(
                    leading: const Icon(Icons.favorite_outline_rounded),
                    title: const Text('Health Records'),
                    onTap: () {
                      context.pop();
                      context.go('/dashboard/health');
                    },
                  ),
                  ListTile(
                    leading: const Icon(Icons.calendar_month_outlined),
                    title: const Text('School Visits'),
                    onTap: () {
                      context.pop();
                      context.go('/dashboard/school-visits');
                    },
                  ),
                  ListTile(
                    leading: const Icon(Icons.calendar_today_outlined),
                    title: const Text('Calendar'),
                    onTap: () {
                      context.pop();
                      context.go('/dashboard/calendar');
                    },
                  ),
                  ListTile(
                    leading: const Icon(Icons.photo_library_outlined),
                    title: const Text('Image Gallery'),
                    onTap: () {
                      context.pop();
                      context.go('/dashboard/gallery');
                    },
                  ),
                  ListTile(
                    leading: const Icon(Icons.local_library_outlined),
                    title: const Text('Library'),
                    onTap: () {
                      context.pop();
                      context.go('/dashboard/library');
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
                  const Divider(),
                  const SecuritySection(),
                ],
              ),
            ),
            
            const Divider(),
            ListTile(
              leading: const Icon(Icons.logout, color: Colors.red),
              title: const Text('Logout', style: TextStyle(color: Colors.red)),
              onTap: () async {
                // Close the drawer first using Navigator to avoid context issues
                Navigator.of(context).pop();
                // Logout clears session and triggers AuthNotifier → router redirect handles /login
                await ref.read(authControllerProvider.notifier).logout();
              },
            ),
          ],
        ),
      ),
    );
  }
}

class SecuritySection extends ConsumerWidget {
  const SecuritySection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final storage = SecureStorageService();
    
    return FutureBuilder<bool>(
      future: storage.isBiometricEnabled(),
      builder: (context, snapshot) {
        final isEnabled = snapshot.data ?? false;
        
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
              child: Text(
                'SECURITY',
                style: TextStyle(
                  fontSize: Theme.of(context).textTheme.bodySmall?.fontSize, // 12 — bodySmall scale
                  fontWeight: FontWeight.bold,
                  color: Colors.grey.shade600,
                  letterSpacing: 1.1,
                ),
              ),
            ),
            SwitchListTile(
              secondary: const Icon(Icons.fingerprint),
              title: const Text('Biometric Login'),
              subtitle: Text(
                isEnabled ? 'Enabled' : 'Disabled',
                style: TextStyle(fontSize: Theme.of(context).textTheme.bodySmall?.fontSize), // bodySmall scale
              ),
              value: isEnabled,
              onChanged: (value) async {
                try {
                  await ref.read(authControllerProvider.notifier).toggleBiometric(value);
                  // Trigger a rebuild
                  (context as Element).markNeedsBuild();
                } catch (e) {
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text(AppException.from(e).message), backgroundColor: Colors.red),
                    );
                  }
                }
              },
            ),
          ],
        );
      },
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

        String? fullImageUrl;
        final relativePath = student['photo_url'];

        if (relativePath != null && relativePath.isNotEmpty) {
          fullImageUrl = AppConfig.getImageUrl(relativePath);
        }
        
        return GestureDetector(
          onTap: () {
            context.pop();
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
                      fontSize: Theme.of(context).textTheme.headlineMedium?.fontSize, // 24 — headlineMedium scale
                      color: Theme.of(context).colorScheme.onSurface,
                    ),
                  ) 
                : null,
            ),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [AppColors.primary, AppColors.primaryLight],
              ),
            ),
          ),
        );
      },
    );
  }
}