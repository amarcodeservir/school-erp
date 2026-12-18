import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:school_erp_parent_app/core/config/app_config.dart';
import 'package:school_erp_parent_app/shared/widgets/main_scaffold.dart';
import 'package:school_erp_parent_app/shared/widgets/error_state_widget.dart';
import 'package:school_erp_parent_app/shared/widgets/empty_state_widget.dart';
import 'package:school_erp_parent_app/shared/widgets/app_skeletons.dart';
import 'health_controller.dart';

// Clean Medical Theme Colors
class MedicalColors {
  static const Color primary = Color(0xFF0F766E); // Clinical Deep Teal
  static const Color primaryLight = Color(0xFFE0F2F1); // Soft clinical teal background
  static const Color accent = Color(0xFF0D9488); // Medical Cyan
  static const Color redAlert = Color(0xFFBE123C); // Warm Medical Red
  static const Color redBg = Color(0xFFFFF1F2); // Soft Red alert background
  static const Color textDark = Color(0xFF1E293B); // Charcoal body text
  static const Color textLight = Color(0xFF64748B); // Slate grey subtitle text
}

class HealthScreen extends ConsumerWidget {
  const HealthScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final healthState = ref.watch(healthRecordsProvider);

    return DefaultTabController(
      length: 3,
      child: Theme(
        data: Theme.of(context).copyWith(
          colorScheme: Theme.of(context).colorScheme.copyWith(
            primary: MedicalColors.primary,
            secondary: MedicalColors.accent,
          ),
        ),
        child: MainScaffold(
          title: 'Health Records',
          bottom: TabBar(
            labelColor: Colors.white,
            unselectedLabelColor: Colors.white.withAlpha((0.7 * 255).round()),
            indicatorColor: Colors.white,
            tabs: const [
              Tab(icon: Icon(Icons.health_and_safety_outlined), text: 'Overview'),
              Tab(icon: Icon(Icons.history_toggle_off_outlined), text: 'Checkups'),
              Tab(icon: Icon(Icons.vaccines_outlined), text: 'Vaccines'),
            ],
          ),
          body: healthState.when(
            loading: () => const AppListSkeleton(),
            error: (err, stack) => ErrorStateWidget(
              error: err,
              onRetry: () => ref.refresh(healthRecordsProvider.future),
            ),
            data: (data) {
              final student = Map<String, dynamic>.from(data['student'] ?? {});
              final healthProfile = Map<String, dynamic>.from(data['health_profile'] ?? {});
              final List checkups = data['checkups'] ?? [];
              final List vaccinations = data['vaccinations'] ?? [];

              return TabBarView(
                children: [
                  _HealthOverviewTab(student: student, healthProfile: healthProfile),
                  _HealthCheckupsTab(checkups: checkups),
                  _HealthVaccinationsTab(vaccinations: vaccinations),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _HealthOverviewTab extends StatelessWidget {
  final Map<String, dynamic> student;
  final Map<String, dynamic> healthProfile;

  const _HealthOverviewTab({required this.student, required this.healthProfile});

  @override
  Widget build(BuildContext context) {
    final String bloodGroup = student['blood_group'] ?? 'N/A';
    final String height = student['height'] != null ? '${student['height']} cm' : 'N/A';
    final String weight = student['weight'] != null ? '${student['weight']} kg' : 'N/A';

    final String allergies = healthProfile['allergies'] ?? 'None reported';
    final String medications = healthProfile['regular_medications'] ?? 'None reported';
    final String chronic = healthProfile['chronic_conditions'] ?? 'None reported';
    final String specialNeeds = healthProfile['special_needs'] ?? 'None reported';
    final String emergencyInstructions = healthProfile['emergency_instructions'] ?? 'No specific emergency instructions provided.';

    // Profile photo resolution
    String? fullPhotoUrl;
    final relativePath = student['photo_url'];
    if (relativePath != null && relativePath.toString().isNotEmpty) {
      fullPhotoUrl = AppConfig.getImageUrl(relativePath.toString());
    }

    return RefreshIndicator(
      onRefresh: () async {},
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Student Profile Header & Image
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [MedicalColors.primary, MedicalColors.accent],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(
                    color: MedicalColors.primary.withAlpha((0.25 * 255).round()),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Row(
                children: [
                  Container(
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 3),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withAlpha((0.1 * 255).round()),
                          blurRadius: 6,
                        ),
                      ],
                    ),
                    child: CircleAvatar(
                      radius: 34,
                      backgroundColor: Colors.white.withAlpha((0.2 * 255).round()),
                      backgroundImage: fullPhotoUrl != null ? NetworkImage(fullPhotoUrl) : null,
                      child: fullPhotoUrl == null
                          ? const Icon(Icons.person, color: Colors.white, size: 36)
                          : null,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${student['first_name'] ?? ''} ${student['last_name'] ?? ''}',
                          style: const TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 4),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: Colors.white.withAlpha((0.15 * 255).round()),
                            borderRadius: BorderRadius.circular(30),
                          ),
                          child: const Text(
                            'Active Health Record',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // Vitals Row - 3 dynamic columns (No overflow guarantee!)
            Row(
              children: [
                Expanded(
                  child: _buildVitalCard(
                    context: context,
                    label: 'Blood Group',
                    value: bloodGroup,
                    icon: Icons.bloodtype,
                    color: Colors.red,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _buildVitalCard(
                    context: context,
                    label: 'Height',
                    value: height,
                    icon: Icons.straighten,
                    color: Colors.blue,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _buildVitalCard(
                    context: context,
                    label: 'Weight',
                    value: weight,
                    icon: Icons.scale_outlined,
                    color: Colors.orange,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),

            // Profile info items
            const Text(
              'Medical Profile & History',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: MedicalColors.textDark,
              ),
            ),
            const SizedBox(height: 12),
            _buildHistoryTile(
              context: context,
              title: 'Known Allergies',
              value: allergies,
              icon: Icons.warning_amber_rounded,
              color: Colors.red,
            ),
            const SizedBox(height: 12),
            _buildHistoryTile(
              context: context,
              title: 'Regular Medications',
              value: medications,
              icon: Icons.healing_outlined,
              color: Colors.teal,
            ),
            const SizedBox(height: 12),
            _buildHistoryTile(
              context: context,
              title: 'Chronic Conditions',
              value: chronic,
              icon: Icons.description_outlined,
              color: Colors.orange,
            ),
            const SizedBox(height: 12),
            _buildHistoryTile(
              context: context,
              title: 'Special Needs',
              value: specialNeeds,
              icon: Icons.accessibility_new_outlined,
              color: Colors.blue,
            ),
            const SizedBox(height: 20),

            // Emergency Medical Instructions
            Container(
              decoration: BoxDecoration(
                color: MedicalColors.redBg,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: MedicalColors.redAlert.withAlpha((0.2 * 255).round()), width: 1.5),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Container(
                        width: 6,
                        color: MedicalColors.redAlert,
                      ),
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.all(16.0),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: const [
                                  Icon(Icons.emergency_share_outlined, color: MedicalColors.redAlert, size: 20),
                                  SizedBox(width: 8),
                                  Text(
                                    'Emergency Instructions',
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 14,
                                      color: MedicalColors.redAlert,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Text(
                                emergencyInstructions,
                                style: const TextStyle(
                                  fontSize: 13,
                                  color: Color(0xFF9F1239),
                                  height: 1.4,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Card(
              elevation: 0,
              color: Colors.blue.shade50,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              child: Padding(
                padding: const EdgeInsets.all(12.0),
                child: Row(
                  children: [
                    Icon(Icons.info_outline_rounded, color: Colors.blue.shade700, size: 18),
                    const SizedBox(width: 10),
                    const Expanded(
                      child: Text(
                        'To update health records, please contact the school nurse or administration office.',
                        style: TextStyle(fontSize: 12, color: Color(0xFF1E3A8A)),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildVitalCard({
    required BuildContext context,
    required String label,
    required String value,
    required IconData icon,
    required MaterialColor color,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.shade200, width: 1.5),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withAlpha((0.02 * 255).round()),
            blurRadius: 5,
            offset: const Offset(0, 3),
          )
        ],
      ),
      child: Column(
        children: [
          CircleAvatar(
            backgroundColor: color.withAlpha((0.1 * 255).round()),
            radius: 20,
            child: Icon(icon, color: color.shade700, size: 20),
          ),
          const SizedBox(height: 10),
          Text(
            value,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: MedicalColors.textDark,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: const TextStyle(
              fontSize: 10,
              color: MedicalColors.textLight,
              fontWeight: FontWeight.w600,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildHistoryTile({
    required BuildContext context,
    required String title,
    required String value,
    required IconData icon,
    required MaterialColor color,
  }) {
    final bool isEmpty = value.toLowerCase() == 'none reported';

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.shade200, width: 1.5),
      ),
      clipBehavior: Clip.antiAlias,
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(width: 4, color: isEmpty ? Colors.grey.shade300 : color),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(14.0),
                child: Row(
                  children: [
                    CircleAvatar(
                      backgroundColor: (isEmpty ? Colors.grey : color).withAlpha((0.08 * 255).round()),
                      radius: 18,
                      child: Icon(icon, color: isEmpty ? Colors.grey : color, size: 18),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            title,
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                              color: MedicalColors.textLight,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            value,
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: isEmpty ? Colors.grey.shade400 : MedicalColors.textDark,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _HealthCheckupsTab extends StatelessWidget {
  final List checkups;

  const _HealthCheckupsTab({required this.checkups});

  @override
  Widget build(BuildContext context) {
    if (checkups.isEmpty) {
      return const EmptyStateWidget(
        title: 'No Checkups Logged',
        message: 'Records of routine medical evaluations will display here.',
        icon: Icons.assignment_outlined,
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.all(16.0),
      itemCount: checkups.length,
      separatorBuilder: (context, index) => const SizedBox(height: 16),
      itemBuilder: (context, index) {
        final checkup = checkups[index];
        final String date = checkup['checkup_date'] != null
            ? DateFormat('dd MMM yyyy').format(DateTime.parse(checkup['checkup_date']))
            : 'N/A';
        final String examiner = checkup['examined_by'] ?? 'School Medical Officer';
        final String generalStatus = checkup['general_health_status'] ?? 'Normal';
        final String comment = checkup['comments'] ?? 'Routine parameters normal.';

        final String height = checkup['height'] != null ? '${checkup['height']} cm' : 'N/A';
        final String weight = checkup['weight'] != null ? '${checkup['weight']} kg' : 'N/A';
        final String bmi = checkup['bmi'] != null ? '${checkup['bmi']}' : 'N/A';

        final String leftVision = checkup['vision_left'] ?? 'N/A';
        final String rightVision = checkup['vision_right'] ?? 'N/A';
        final String dental = checkup['dental_status'] ?? 'N/A';

        Color statusColor = Colors.teal;
        if (generalStatus.toLowerCase().contains('need') || generalStatus.toLowerCase().contains('concern')) {
          statusColor = Colors.orange;
        }

        return Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.teal.withAlpha((0.15 * 255).round()), width: 1.5),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withAlpha((0.02 * 255).round()),
                blurRadius: 6,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          clipBehavior: Clip.antiAlias,
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(width: 6, color: MedicalColors.primary),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              date,
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 16,
                                color: MedicalColors.textDark,
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                              decoration: BoxDecoration(
                                color: statusColor.withAlpha((0.08 * 255).round()),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(color: statusColor.withAlpha((0.25 * 255).round())),
                              ),
                              child: Text(
                                generalStatus,
                                style: TextStyle(
                                  color: statusColor,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 10,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            _buildCompactMetric('Height', height),
                            _buildCompactMetric('Weight', weight),
                            _buildCompactMetric('BMI Score', bmi),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            _buildCompactMetric('Vision (L)', leftVision),
                            _buildCompactMetric('Vision (R)', rightVision),
                            _buildCompactMetric('Dental', dental),
                          ],
                        ),
                        const Divider(height: 24, thickness: 0.8),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Examiner: ',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 12,
                                color: MedicalColors.textLight,
                              ),
                            ),
                            Expanded(
                              child: Text(
                                examiner,
                                style: const TextStyle(fontSize: 12, color: MedicalColors.textDark),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Medical Comments: ',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 12,
                                color: MedicalColors.textLight,
                              ),
                            ),
                            Expanded(
                              child: Text(
                                comment,
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: MedicalColors.textDark,
                                  height: 1.3,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildCompactMetric(String label, String value) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(fontSize: 10, color: MedicalColors.textLight, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: MedicalColors.textDark),
          ),
        ],
      ),
    );
  }
}

class _HealthVaccinationsTab extends StatelessWidget {
  final List vaccinations;

  const _HealthVaccinationsTab({required this.vaccinations});

  @override
  Widget build(BuildContext context) {
    if (vaccinations.isEmpty) {
      return const EmptyStateWidget(
        title: 'No Vaccinations Logged',
        message: 'Immunization tracking history will be recorded here.',
        icon: Icons.vaccines_outlined,
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.all(16.0),
      itemCount: vaccinations.length,
      separatorBuilder: (context, index) => const SizedBox(height: 16),
      itemBuilder: (context, index) {
        final vaccination = vaccinations[index];
        final String vaccineName = vaccination['vaccine_name'] ?? 'N/A';
        final String dose = vaccination['dose_number'] != null ? 'Dose ${vaccination['dose_number']}' : 'Dose N/A';
        final String adminDate = vaccination['administered_date'] != null
            ? DateFormat('dd MMM yyyy').format(DateTime.parse(vaccination['administered_date']))
            : 'N/A';
        final String dueDate = vaccination['next_due_date'] != null
            ? DateFormat('dd MMM yyyy').format(DateTime.parse(vaccination['next_due_date']))
            : 'N/A';
        final String adminBy = vaccination['administered_by'] ?? 'Medical Staff';
        final String notes = vaccination['notes'] ?? 'No extra notes.';

        return Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.teal.withAlpha((0.15 * 255).round()), width: 1.5),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withAlpha((0.02 * 255).round()),
                blurRadius: 6,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          clipBehavior: Clip.antiAlias,
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(width: 6, color: Colors.teal),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Text(
                                vaccineName,
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 16,
                                  color: MedicalColors.textDark,
                                ),
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                              decoration: BoxDecoration(
                                color: Colors.teal.withAlpha((0.08 * 255).round()),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(color: Colors.teal.withAlpha((0.25 * 255).round())),
                              ),
                              child: Text(
                                dose,
                                style: const TextStyle(
                                  color: Colors.teal,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 10,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'Administered Date',
                                    style: TextStyle(
                                        fontSize: 10, color: MedicalColors.textLight, fontWeight: FontWeight.w600),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    adminDate,
                                    style: const TextStyle(
                                        fontSize: 13, fontWeight: FontWeight.bold, color: MedicalColors.textDark),
                                  ),
                                ],
                              ),
                            ),
                            if (dueDate != 'N/A')
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Text(
                                      'Next Due Date',
                                      style: TextStyle(
                                          fontSize: 10, color: MedicalColors.textLight, fontWeight: FontWeight.w600),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      dueDate,
                                      style: const TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.bold,
                                        color: MedicalColors.redAlert,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                          ],
                        ),
                        const Divider(height: 24, thickness: 0.8),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Administered By: ',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 12,
                                color: MedicalColors.textLight,
                              ),
                            ),
                            Expanded(
                              child: Text(
                                adminBy,
                                style: const TextStyle(fontSize: 12, color: MedicalColors.textDark),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Notes: ',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 12,
                                color: MedicalColors.textLight,
                              ),
                            ),
                            Expanded(
                              child: Text(
                                notes,
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: MedicalColors.textDark,
                                  height: 1.3,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
