// lib/features/dashboard/presentation/dashboard_screen.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:school_erp_parent_app/shared/widgets/main_scaffold.dart';
import 'package:school_erp_parent_app/core/config/app_config.dart';
import 'dashboard_controller.dart';
import 'package:url_launcher/url_launcher.dart';

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dashboardState = ref.watch(dashboardControllerProvider);

    return Scaffold(
      backgroundColor: Colors.grey.shade100, // Light background for the grid area
      drawer: const AppDrawer(),
      body: dashboardState.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (err, stack) => Center(child: Text('Error: $err')),
          data: (state) {
            return Column(
              children: [
                // --- CUSTOM HEADER ---
                Container(
                  padding: const EdgeInsets.only(top: 0, bottom: 20),
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.centerLeft,
                      end: Alignment.centerRight,
                      colors: [Color(0xFFFF512F), Color(0xFFDD2476)], // Orange-Pink/Red Gradient
                    ),
                    borderRadius: BorderRadius.only(
                      bottomLeft: Radius.circular(30),
                      bottomRight: Radius.circular(30),
                    ),
                  ),
                  child: SafeArea(
                    bottom: false,
                    child: Column(
                      children: [
                        // ToolBar
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 10),
                          child: Row(
                            children: [
                              Builder(
                                builder: (context) => IconButton(
                                  icon: const Icon(Icons.menu, color: Colors.white),
                                  onPressed: () => Scaffold.of(context).openDrawer(),
                                ),
                              ),
                              const Expanded(
                                child: Text(
                                  'Dashboard',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 20,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                              // Placeholder for right action or balance
                              const SizedBox(width: 48), 
                            ],
                          ),
                        ),
                        
                        // Child Selector (Integrated into Header)
                         Container(
                           margin: const EdgeInsets.symmetric(horizontal: 24),
                           padding: const EdgeInsets.symmetric(horizontal: 16),
                           decoration: BoxDecoration(
                             color: Colors.white.withOpacity(0.2),
                             borderRadius: BorderRadius.circular(12),
                             border: Border.all(color: Colors.white.withOpacity(0.4)),
                           ),
                           child: DropdownButtonHideUnderline(
                             child: DropdownButton<dynamic>(
                               value: state.selectedChild,
                               dropdownColor: const Color(0xFFDD2476),
                               icon: const Icon(Icons.arrow_drop_down, color: Colors.white),
                               isExpanded: true,
                               style: const TextStyle(color: Colors.white, fontSize: 16),
                               items: state.children.map<DropdownMenuItem<dynamic>>((child) {
                                  return DropdownMenuItem<dynamic>(
                                    value: child,
                                    child: Text(child['full_name'], style: const TextStyle(fontWeight: FontWeight.w600)),
                                  );
                                }).toList(),
                               onChanged: (newValue) {
                                  if (newValue != null) {
                                    ref.read(dashboardControllerProvider.notifier).selectChild(newValue);
                                  }
                               },
                             ),
                           ),
                         ),

                        const SizedBox(height: 20),

                        // Tabs (Visual Only for now)
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Column(
                              children: [
                                const Text(
                                  'DASHBOARD',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 15,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Container(height: 3, width: 40, color: Colors.white),
                              ],
                            ),
                            const SizedBox(width: 40),
                            Column(
                              children: [
                                Text(
                                  'TIMELINE',
                                  style: TextStyle(
                                    color: Colors.white.withOpacity(0.7),
                                    fontWeight: FontWeight.bold,
                                    fontSize: 15,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                const SizedBox(height: 3, width: 40), // spacer
                              ],
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),

                // --- MAIN GRID ---
                Expanded(
                  child: SingleChildScrollView(
                     padding: const EdgeInsets.all(20),
                     child: Column(
                       children: [
                         GridView.count(
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            crossAxisCount: 3,
                            childAspectRatio: 1.0,
                            mainAxisSpacing: 15,
                            crossAxisSpacing: 15,
                            children: [
                              _MenuCard(
                                title: 'Attendance',
                                icon: Icons.calendar_today_outlined,
                                onTap: () => context.go('/dashboard/attendance'),
                                badge: state.counts['absent_days']?.toString(),
                                badgeColor: Colors.red,
                              ),
                              _MenuCard(
                                title: 'Homework',
                                icon: Icons.edit_note_outlined,
                                onTap: () => context.go('/dashboard/homework'),
                                badge: state.counts['homework']?.toString(),
                              ),
                              _MenuCard(
                                title: 'Exams',
                                icon: Icons.grid_view,
                                onTap: () => context.go('/dashboard/exams'),
                              ),
                              _MenuCard(
                                title: 'Time Table',
                                icon: Icons.table_chart_outlined,
                                onTap: () => context.go('/dashboard/timetable'),
                              ),
                              // Notice Board (Mapped to "Circular" in design)
                              _MenuCard(
                                title: 'Circular', 
                                icon: Icons.feed_outlined,
                                onTap: () => context.go('/dashboard/notices'),
                                badge: state.counts['notices']?.toString(),
                              ),
                              _MenuCard(
                                title: 'Online Exams',
                                icon: Icons.laptop_chromebook,
                                onTap: () => context.go('/dashboard/online-exams'),
                              ),
                               _MenuCard(
                                title: 'Fee',
                                icon: Icons.receipt_long_outlined,
                                onTap: () => context.go('/dashboard/fees'),
                              ),
                              _MenuCard(
                                title: 'Transport',
                                icon: Icons.directions_bus_outlined,
                                onTap: () => context.go('/dashboard/transport'),
                              ),
                              _MenuCard(
                                title: 'Library',
                                icon: Icons.menu_book_outlined,
                                onTap: () => context.go('/dashboard/study-center'),
                              ),
                              // Extra placeholders to fill grid if needed
                              _MenuCard(
                                title: 'Profile',
                                icon: Icons.person_outline,
                                onTap: () => context.go('/dashboard/profile'),
                              ),
                            ],
                         ),
                         
                         const SizedBox(height: 30),
                         Text(
                             '${state.schoolDetails['name'] ?? 'School Name'}', 
                             style: const TextStyle(color: Colors.grey, fontWeight: FontWeight.bold)
                         ),
                         Text(
                             'Session: ${state.academicSession}', 
                             style: const TextStyle(color: Colors.grey, fontSize: 12)
                         ),
                       ],
                     ),
                  ),
                ),
              ],
            );
          }),
    );
  }
}

class _MenuCard extends StatelessWidget {
  final String title;
  final IconData icon;
  final VoidCallback onTap;
  final String? badge;
  final Color badgeColor;

  const _MenuCard({
    required this.title,
    required this.icon,
    required this.onTap,
    this.badge,
    this.badgeColor = Colors.orange,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(15),
          boxShadow: [
            BoxShadow(
              color: Colors.grey.withOpacity(0.08), // Softer shadow
              spreadRadius: 2,
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Stack(
          alignment: Alignment.center, // Ensure stack aligns children to center
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4.0), // Prevent text from hitting edges
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                mainAxisSize: MainAxisSize.min, // Wrap content height
                children: [
                  // Icon without container, larger size
                  Icon(icon, size: 36, color: const Color(0xFF444444)),
                  const SizedBox(height: 12), // Adjusted spacing
                  Text(
                    title,
                    textAlign: TextAlign.center,
                    maxLines: 2, // Allow 2 lines for longer text
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF555555),
                      height: 1.1, // Tighter line height
                    ),
                  ),
                ],
              ),
            ),
            if (badge != null && badge != '0')
              Positioned(
                top: 8,
                right: 8,
                child: Container(
                  padding: const EdgeInsets.all(5),
                  decoration: BoxDecoration(
                    color: badgeColor,
                    shape: BoxShape.circle,
                  ),
                  child: Text(
                    badge!,
                    style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}