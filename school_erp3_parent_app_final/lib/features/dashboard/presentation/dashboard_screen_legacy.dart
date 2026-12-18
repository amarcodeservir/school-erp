// lib/features/dashboard/presentation/dashboard_screen.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../shared/widgets/main_scaffold.dart';
import 'dashboard_controller.dart';
import 'package:url_launcher/url_launcher.dart';

class DashboardScreenLegacy extends ConsumerWidget {
  const DashboardScreenLegacy({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dashboardState = ref.watch(dashboardControllerProvider);

    return MainScaffold(
      title: 'Dashboard',
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Colors.grey.shade50,
              Colors.grey.shade200,
            ],
          ),
        ),
        child: dashboardState.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (err, stack) => Center(child: Text('Error: $err')),
          data: (state) {
            if (state.children.isEmpty) {
              return const Center(child: Text('No active student records found.'));
            }

            final counts = state.counts;
            final currencySymbol = state.currencySymbol;

            // ✅ THE FIX: Wrap the entire layout for the data view in a SafeArea.
            // This will protect it from the system navigation bar at the bottom.
            return SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  children: [
                    // Child Selector Dropdown
                    DropdownButtonFormField<dynamic>(
                      value: state.selectedChild,
                      items: state.children.map<DropdownMenuItem<dynamic>>((child) {
                        return DropdownMenuItem<dynamic>(
                          value: child,
                          child: Text(child['full_name']),
                        );
                      }).toList(),
                      onChanged: (newValue) {
                        if (newValue != null) {
                          ref.read(dashboardControllerProvider.notifier).selectChild(newValue);
                        }
                      },
                      decoration: InputDecoration(
                        labelText: 'Viewing Profile For',
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide.none,
                        ),
                        filled: true,
                        fillColor: Colors.white,
                        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                      ),
                    ),
                    const SizedBox(height: 20),

                    // Dashboard Grid
                    GridView.count(
                      crossAxisCount: 3,
                      crossAxisSpacing: 12,
                      mainAxisSpacing: 12,
                      childAspectRatio: 1.0,
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      children: [
                        // ... All _DashboardCard widgets remain the same
                         _DashboardCard(
                        title: 'Attendance',
                        icon: Icons.calendar_today_outlined,
                        color: Colors.green,
                        count: counts['absent_days'],
                        countLabel: 'Absent',
                        onTap: () => context.go('/dashboard/attendance'),
                      ),
                      _DashboardCard(
                        title: 'Homework',
                        icon: Icons.edit_note_outlined,
                        color: Colors.purple.shade400,
                        count: counts['homework'],
                        onTap: () => context.go('/dashboard/homework'),
                      ),
                      _DashboardCard(
                        title: 'Exams',
                        icon: Icons.assessment_outlined,
                        color: Colors.blue.shade700,
                        count: counts['exams'],
                        onTap: () => context.go('/dashboard/exams'),
                      ),
                      _DashboardCard(
                        title: 'Online Exams',
                        icon: Icons.laptop_chromebook_outlined,
                        color: Colors.deepOrange.shade400,
                        count: counts['online_exams'],
                        onTap: () => context.go('/dashboard/online-exams'),
                      ),
                      _DashboardCard(
                        title: 'Notice Board',
                        icon: Icons.campaign_outlined,
                        color: Colors.pinkAccent,
                        count: counts['notices'],
                        onTap: () => context.go('/dashboard/notices'),
                      ),
                      _DashboardCard(
                        title: 'Fees',
                        icon: Icons.account_balance_wallet_outlined,
                        color: Colors.red.shade600,
                        count: counts['due_fees']?.toDouble() ?? 0.0,
                        isCurrency: true,
                        currencySymbol: currencySymbol,
                        onTap: () => context.go('/dashboard/fees'),
                      ),
                      _DashboardCard(
                        title: 'Timetable',
                        icon: Icons.table_chart_outlined,
                        color: Colors.indigo.shade400,
                        onTap: () => context.go('/dashboard/timetable'),
                      ),
                      _DashboardCard(
                        title: 'Transport',
                        icon: Icons.directions_bus_outlined,
                        color: Colors.brown.shade400,
                        onTap: () => context.go('/dashboard/transport'),
                      ),
                       _DashboardCard(
                        title: 'Study Center',
                        icon: Icons.menu_book_outlined,
                        color: Colors.cyan.shade600,
                        onTap: () => context.go('/dashboard/study-center'),
                      ),
                      ],
                    ),
                    
                    const SizedBox(height: 20),
                    
                    // School Details Section
                    Container(
                       padding: const EdgeInsets.all(12.0),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                         boxShadow: [
                          BoxShadow(
                            color: Colors.grey.withOpacity(0.15),
                            spreadRadius: 1,
                            blurRadius: 5,
                          ),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            state.schoolDetails['name'] ?? 'School Name',
                            style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Session: ${state.academicSession}',
                            style: Theme.of(context).textTheme.bodySmall,
                            textAlign: TextAlign.center,
                          ),
                          const Divider(height: 16),
                          Row(
                            children: [
                              const Icon(Icons.location_on_outlined, size: 16, color: Colors.grey),
                              const SizedBox(width: 8),
                              Expanded(child: Text(state.schoolDetails['address'] ?? '', style: Theme.of(context).textTheme.bodySmall)),
                            ],
                          ),
                          const SizedBox(height: 14),
                          Row(
                            children: [
                              if (state.schoolDetails['phone'] != null)
                                Expanded(
                                  child: InkWell(
                                    onTap: () => _launchUrl('tel:${state.schoolDetails['phone']}'),
                                    child: Row(
                                      children: [
                                        const Icon(Icons.phone_outlined, size: 16, color: Colors.grey),
                                        const SizedBox(width: 8),
                                        Text(state.schoolDetails['phone'], style: Theme.of(context).textTheme.bodySmall),
                                      ],
                                    ),
                                  ),
                                ),
                              if (state.schoolDetails['email'] != null)
                                Expanded(
                                  child: InkWell(
                                    onTap: () => _launchUrl('mailto:${state.schoolDetails['email']}'),
                                    child: Row(
                                      children: [
                                        const Icon(Icons.email_outlined, size: 16, color: Colors.grey),
                                        const SizedBox(width: 8),
                                        Expanded(child: Text(state.schoolDetails['email'], style: Theme.of(context).textTheme.bodySmall, overflow: TextOverflow.ellipsis)),
                                      ],
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),

                    // Use Spacer to push the disclaimer to the absolute bottom
                    const Spacer(), 

                    // Disclaimer Text
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8.0),
                      child: Column(
                        children: [
                          Text(
                            '(Dashboard data reflects current month status)',
                            textAlign: TextAlign.center,
                            style: Theme.of(context).textTheme.bodySmall?.copyWith(color: Colors.grey.shade700),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Tap on any card to view details.',
                            textAlign: TextAlign.center,
                            style: Theme.of(context).textTheme.bodySmall?.copyWith(color: Colors.grey.shade700),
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
    );
  }

  Future<void> _launchUrl(String url) async {
    final uri = Uri.parse(url);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri);
    }
  }
}

// _DashboardCard Widget remains the same
class _DashboardCard extends StatelessWidget {
    final String title;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;
  final num? count;
  final String? countLabel;
  final bool isCurrency;
  final String currencySymbol;

  const _DashboardCard({
    required this.title,
    required this.icon,
    required this.color,
    required this.onTap,
    this.count,
    this.countLabel,
    this.isCurrency = false,
    this.currencySymbol = '\$',
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(16),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              color,
              Color.lerp(color, Colors.black, 0.2)!,
            ],
          ),
          boxShadow: [
            BoxShadow(
              color: color.withOpacity(0.4),
              spreadRadius: 1,
              blurRadius: 10,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Padding(
              padding: const EdgeInsets.all(8.0),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Icon(icon, size: 32, color: Colors.white),
                  const SizedBox(height: 6),
                  Text(
                    title,
                    textAlign: TextAlign.center,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                    ),
                  ),
                  if (countLabel != null)
                    Text(
                      '${count ?? 0} $countLabel',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.white.withOpacity(0.8), fontSize: 10),
                    ),
                  if (isCurrency && count != null && count! > 0)
                     Text(
                      '$currencySymbol${count!.toStringAsFixed(0)}',
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold),
                    ),
                ],
              ),
            ),
            if (count != null && count! > 0 && !isCurrency && countLabel == null)
              Positioned(
                top: -4,
                right: -4,
                child: Container(
                  padding: const EdgeInsets.all(2),
                  decoration: BoxDecoration(
                    color: Colors.redAccent,
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 1.5),
                  ),
                  constraints: const BoxConstraints(minWidth: 20, minHeight: 20),
                  child: Center(
                    child: Text(
                      count.toString(),
                      style: const TextStyle(color: Colors.white, fontSize: 9, fontWeight: FontWeight.bold),
                      textAlign: TextAlign.center,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}