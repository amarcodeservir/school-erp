import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:barcode_widget/barcode_widget.dart';
import 'package:school_erp_parent_app/core/config/app_config.dart';
import 'package:school_erp_parent_app/shared/widgets/main_scaffold.dart';
import 'package:school_erp_parent_app/shared/widgets/app_skeletons.dart';
import 'package:go_router/go_router.dart';
import '../../auth/data/auth_repository.dart';
import '../../auth/presentation/face_enrollment_screen.dart';
import 'profile_controller.dart';

final _authRepoProvider = Provider((ref) => AuthRepository());

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profileState = ref.watch(profileControllerProvider);

    return MainScaffold(
      title: 'Student Profile',
      body: profileState.when(
        loading: () => const AppDetailSkeleton(),
        error: (err, stack) => Center(child: Text('Error: $err')),
        data: (profile) {
          return SingleChildScrollView(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header Section
                _ProfileHeader(profile: profile),
                const SizedBox(height: 24),

                // Barcode & QR Code (same as web — encodes Admission No)
                _StudentCodesSection(
                    admissionNo: profile['admission_no']?.toString()),

                // Academic & Personal Details Section
                _ProfileDetailSection(
                  title: 'Academic & Personal Details',
                  details: {
                    'Admission No': profile['admission_no'] ?? 'N/A',
                    'Roll Number': profile['roll_no'] ?? 'N/A',
                    'Admission Date': profile['admission_date'] ?? 'N/A',
                    'Gender': profile['gender'] ?? 'N/A',
                    'Date of Birth': profile['date_of_birth'] ?? 'N/A',
                    'Place of Birth': profile['place_of_birth'] ?? 'N/A',
                    'Nationality': profile['nationality'] ?? 'N/A',
                    'Biometric ID': profile['biometric_id']?.toString() ?? 'N/A',
                    'PEN Number': profile['pen_number'] ?? 'N/A',
                    'House': profile['house'] ?? 'N/A',
                    'Category': profile['category'] ?? 'N/A',
                    'Blood Group': profile['blood_group'] ?? 'N/A',
                    'Religion & Caste': '${profile['religion'] ?? 'N/A'} (Caste: ${profile['caste'] ?? 'N/A'}) (Sub-Caste: ${profile['sub_caste'] ?? 'N/A'})',
                    'Mother Tongue': profile['mother_tongue'] ?? 'N/A',
                    'National ID': profile['national_id_number'] ?? 'N/A',
                    'BPL Status': profile['is_bpl'] ?? 'N/A',
                    'RTE Status': profile['is_rte'] ?? 'N/A',
                  },
                ),

                // Family & Contact Details Section
                _ProfileDetailSection(
                  title: 'Family & Contact Details',
                  details: {
                    'Student Phone': profile['student_phone'] ?? 'N/A',
                    'Student Email': profile['student_email'] ?? 'N/A',
                    'Parent Email': profile['parent_email'] ?? 'N/A',
                    'Father\'s Name': profile['father_name'] ?? 'N/A',
                    'Father\'s Phone': profile['father_phone'] ?? 'N/A',
                    'Father\'s Occupation': profile['father_occupation'] ?? 'N/A',
                    'Father\'s Qualification': profile['father_qualification'] ?? 'N/A',
                    'Annual Income': profile['father_annual_income'] ?? 'N/A',
                    'Father\'s Aadhaar': profile['father_aadhaar'] ?? 'N/A',
                    'Mother\'s Name': profile['mother_name'] ?? 'N/A',
                    'Mother\'s Phone': profile['mother_phone'] ?? 'N/A',
                    'Mother\'s Occupation': profile['mother_occupation'] ?? 'N/A',
                    'Mother\'s Qualification': profile['mother_qualification'] ?? 'N/A',
                    'Mother\'s Aadhaar': profile['mother_aadhaar'] ?? 'N/A',
                    'Guardian Name': '${profile['guardian_name'] ?? 'N/A'} (${profile['guardian_relation'] ?? 'N/A'})',
                    'Guardian Phone': profile['guardian_phone'] ?? 'N/A',
                    'Guardian Email': profile['guardian_email'] ?? 'N/A',
                    'Guardian Occupation': profile['guardian_occupation'] ?? 'N/A',
                    'Guardian Address': profile['guardian_address'] ?? 'N/A',
                  },
                ),

                // Address & Emergency Section
                _ProfileDetailSection(
                  title: 'Address & Emergency',
                  details: {
                    'Emergency Contact': '${profile['emergency_contact_name'] ?? 'N/A'} (${profile['emergency_contact_phone'] ?? 'N/A'})',
                    'Current Address': profile['current_address'] ?? 'N/A',
                    'Permanent Address': profile['permanent_address'] ?? 'N/A',
                  },
                ),

                // Health & Medical Details Section
                _ProfileDetailSection(
                  title: 'Health & Medical Details',
                  details: {
                    'Height': profile['height'] ?? 'N/A',
                    'Weight': profile['weight'] ?? 'N/A',
                    'Medical History': profile['medical_history'] ?? 'N/A',
                  },
                ),

                // Bank Details Section
                _ProfileDetailSection(
                  title: 'Bank Details',
                  details: {
                    'Bank Name': profile['bank_name'] ?? 'N/A',
                    'Account No': profile['bank_account_no'] ?? 'N/A',
                    'IFSC Code': profile['ifsc_code'] ?? 'N/A',
                  },
                ),

                // Previous School Details Section
                _ProfileDetailSection(
                  title: 'Previous School Details',
                  details: {
                    'Details': profile['previous_school_details'] ?? 'N/A',
                  },
                ),

                // Security Section
                Card(
                  child: ListTile(
                    leading: const Icon(Icons.security_outlined, color: Colors.blue),
                    title: const Text('Security & Password'),
                    subtitle: const Text('Update your account password'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () {
                      context.push('/dashboard/profile/change-password');
                    },
                  ),
                ),
                
                // Face Enrollment Section
                FutureBuilder<Map<String, dynamic>>(
                  future: ref.read(_authRepoProvider).checkFaceStatus(),
                  builder: (context, snapshot) {
                    if (!snapshot.hasData || snapshot.data?['face_login_enabled'] != true) {
                      return const SizedBox.shrink();
                    }
                    
                    final isEnrolled = snapshot.data?['enrolled'] == true;
                    
                    return Padding(
                      padding: const EdgeInsets.only(top: 8.0),
                      child: Card(
                        child: ListTile(
                          leading: Icon(
                            Icons.face,
                            color: isEnrolled ? Colors.green : Colors.orange,
                          ),
                          title: const Text('Face Login'),
                          subtitle: Text(
                            isEnrolled ? 'Face enrolled' : 'Setup Face Login',
                            style: TextStyle(
                              color: isEnrolled ? Colors.green : Colors.orange,
                            ),
                          ),
                          trailing: const Icon(Icons.chevron_right),
                          onTap: () async {
                            final result = await Navigator.of(context).push(
                              MaterialPageRoute(builder: (_) => const FaceEnrollmentScreen()),
                            );
                            if (result == true) {
                              // Refresh the screen if needed
                            }
                          },
                        ),
                      ),
                    );
                  },
                ),
                const SizedBox(height: 32),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _ProfileHeader extends StatelessWidget {
  final Map<String, dynamic> profile;
  const _ProfileHeader({required this.profile});

  @override
  Widget build(BuildContext context) {
    // Step 1: Get the relative path from the API response
    String? fullImageUrl;
    final relativePath = profile['photo_url'];

    // Step 2: Build the full URL if the path exists
    if (relativePath != null && relativePath.isNotEmpty) {
      fullImageUrl = AppConfig.getImageUrl(relativePath);
    }
    
    return Center(
      child: Column(
        children: [
          CircleAvatar(
            radius: 50,
            backgroundImage: fullImageUrl != null
                ? NetworkImage(fullImageUrl)
                : null,
            child: fullImageUrl == null
                ? const Icon(Icons.person, size: 50)
                : null,
          ),
          const SizedBox(height: 16),
          Text(profile['full_name'], style: Theme.of(context).textTheme.headlineSmall),
          Text('Class: ${profile['class']} - ${profile['section']}'),
          const SizedBox(height: 8),
          Chip(
            label: Text(
              (profile['status'] ?? 'Active').toString().toUpperCase(),
              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
            ),
            backgroundColor: profile['status'] == 'active' ? Colors.green : Colors.orange,
          ),
        ],
      ),
    );
  }
}

/// Barcode + QR code card, mirroring the web student profile.
/// Both codes encode the student's Admission No and are generated locally
/// (offline) with `barcode_widget` — nothing is sent to any external service.
class _StudentCodesSection extends StatelessWidget {
  final String? admissionNo;
  const _StudentCodesSection({required this.admissionNo});

  @override
  Widget build(BuildContext context) {
    final code = admissionNo?.trim() ?? '';
    if (code.isEmpty) return const SizedBox.shrink();

    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.badge_outlined,
                    size: 20, color: Color(0xFF64748B)),
                const SizedBox(width: 8),
                Text('Student Codes',
                    style: Theme.of(context).textTheme.titleLarge),
              ],
            ),
            const Divider(height: 24),
            // QR + Barcode, centered as a clean ID block.
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  flex: 4,
                  child: _CodeTile(
                    label: 'QR Code',
                    child: BarcodeWidget(
                      barcode: Barcode.qrCode(),
                      data: code,
                      height: 110,
                      width: 110,
                      color: Colors.black,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  flex: 6,
                  child: _CodeTile(
                    label: 'Barcode',
                    child: BarcodeWidget(
                      barcode: Barcode.code128(),
                      data: code,
                      height: 70,
                      drawText: false,
                      color: Colors.black,
                      errorBuilder: (ctx, err) => const SizedBox(
                        height: 70,
                        child: Center(
                          child: Text('Invalid code',
                              style:
                                  TextStyle(color: Colors.grey, fontSize: 12)),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            // Canonical admission number, centered.
            Center(
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                decoration: BoxDecoration(
                  color: const Color(0xFFF1F5F9),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  code,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.5,
                    color: Color(0xFF1E293B),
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

/// A bordered, centered tile holding one code (QR or barcode) with a caption.
class _CodeTile extends StatelessWidget {
  final String label;
  final Widget child;
  const _CodeTile({required this.label, required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade200, width: 1.5),
      ),
      child: Column(
        children: [
          Text(
            label.toUpperCase(),
            style: const TextStyle(
              color: Color(0xFF64748B),
              fontSize: 10,
              fontWeight: FontWeight.w600,
              letterSpacing: 0.5,
            ),
          ),
          const SizedBox(height: 10),
          Center(child: child),
        ],
      ),
    );
  }
}

class _ProfileDetailSection extends StatelessWidget {
  final String title;
  final Map<String, String> details;
  const _ProfileDetailSection({required this.title, required this.details});

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: Theme.of(context).textTheme.titleLarge),
            const Divider(height: 20),
            ...details.entries.map((entry) => Padding(
              padding: const EdgeInsets.only(bottom: 8.0),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(entry.key, style: const TextStyle(color: Colors.grey)),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      entry.value,
                      style: const TextStyle(fontWeight: FontWeight.w500),
                      textAlign: TextAlign.right,
                    ),
                  ),
                ],
              ),
            )),
          ],
        ),
      ),
    );
  }
}