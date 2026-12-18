import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:school_erp_parent_app/core/config/app_theme.dart';
import 'package:school_erp_parent_app/shared/presentation/launch_popups.dart';
import 'dashboard_controller.dart';

/// Invisible widget that wishes the selected child a happy birthday with a
/// festive popup when today matches their date of birth. Shows once per app
/// run (so navigating around the app won't re-trigger it), and again on the
/// next launch — i.e. every time the app is opened on the birthday.
class BirthdayGate extends ConsumerStatefulWidget {
  const BirthdayGate({super.key});

  @override
  ConsumerState<BirthdayGate> createState() => _BirthdayGateState();
}

class _BirthdayGateState extends ConsumerState<BirthdayGate> {
  /// Keyed by "childId-yyyymmdd" so each child is celebrated once per run.
  static final Set<String> _handled = {};

  @override
  Widget build(BuildContext context) {
    final child = ref.watch(dashboardControllerProvider).value?.selectedChild;
    if (child is Map) {
      _maybeCelebrate(Map<String, dynamic>.from(child));
    }
    return const SizedBox.shrink();
  }

  void _maybeCelebrate(Map<String, dynamic> child) {
    final dobStr = child['date_of_birth']?.toString();
    if (dobStr == null || dobStr.isEmpty) return;

    final dob = DateTime.tryParse(dobStr);
    if (dob == null) return;

    final now = DateTime.now();
    if (dob.month != now.month || dob.day != now.day) return;

    final key = '${child['id']}-${now.year}${now.month}${now.day}';
    if (_handled.contains(key)) return;
    _handled.add(key);

    final name = (child['full_name'] ?? 'Student').toString();
    final age = now.year - dob.year;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!context.mounted) return;
      LaunchPopups.enqueue(() {
        if (!context.mounted) return Future<void>.value();
        return showDialog<void>(
          context: context,
          builder: (_) => BirthdayDialog(name: name, age: age),
        );
      });
    });
  }
}

/// The festive "Happy Birthday" dialog.
class BirthdayDialog extends StatelessWidget {
  final String name;
  final int age;
  const BirthdayDialog({super.key, required this.name, required this.age});

  @override
  Widget build(BuildContext context) {
    final firstName = name.trim().split(' ').first;

    return Dialog(
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      insetPadding: const EdgeInsets.symmetric(horizontal: 32, vertical: 40),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Festive gradient header
          Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(24, 28, 24, 24),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  AppColors.primaryDark,
                  AppColors.primary,
                  AppColors.primaryLight,
                ],
              ),
            ),
            child: Column(
              children: [
                const Text('🎉   🎈   🎊', style: TextStyle(fontSize: 26)),
                const SizedBox(height: 16),
                Container(
                  width: 84,
                  height: 84,
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(Icons.cake_rounded,
                      color: AppColors.primary, size: 44),
                ),
                const SizedBox(height: 16),
                const Text(
                  'Happy Birthday!',
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                    letterSpacing: 0.5,
                  ),
                ),
              ],
            ),
          ),
          // Message body
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 24, 24, 20),
            child: Column(
              children: [
                Text(
                  firstName,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: AppColors.primary,
                  ),
                ),
                if (age > 0) ...[
                  const SizedBox(height: 10),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                    decoration: BoxDecoration(
                      color: AppColors.tertiary.withAlpha(38),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                          color: AppColors.tertiary.withAlpha(120)),
                    ),
                    child: Text(
                      'Turning $age today 🎂',
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF8A6D1A),
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 14),
                Text(
                  'Wishing you a day full of joy, laughter and wonderful '
                  'surprises. Your whole school family is celebrating you today! 🎈',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 14,
                    height: 1.5,
                    color: Colors.grey.shade700,
                  ),
                ),
                const SizedBox(height: 22),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text(
                      'Thank you  🎉',
                      style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
