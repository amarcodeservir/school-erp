import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:school_erp_parent_app/core/config/app_config.dart';
import 'package:school_erp_parent_app/features/dashboard/presentation/dashboard_controller.dart';
import '../data/exam_repository.dart';
import 'package:printing/printing.dart'; // <-- 1. IMPORT PRINTING PACKAGE
import 'package:pdf/pdf.dart';

// Provider to fetch the data (this remains the same)
final admitCardProvider = FutureProvider.autoDispose.family<Map<String, dynamic>, int>((ref, examId) {
  final studentId = ref.watch(dashboardControllerProvider).value?.selectedChild?['id'];
  if (studentId == null) throw 'No student selected';
  return ExamRepository().getAdmitCardData(studentId: studentId, examId: examId);
});

class AdmitCardScreen extends ConsumerWidget {
  final int examId;
  const AdmitCardScreen({super.key, required this.examId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final admitCardState = ref.watch(admitCardProvider(examId));
    final textTheme = Theme.of(context).textTheme;

    // --- 2. CREATE A GLOBAL KEY FOR THE WIDGET WE WANT TO PRINT ---
    final GlobalKey _printKey = GlobalKey();

    return Scaffold(
      appBar: AppBar(title: const Text('Admit Card')),
      // --- 3. ADD THE FLOATING ACTION BUTTON ---
      floatingActionButton: FloatingActionButton(
        onPressed: () async {
          // Use the key to find the widget and print it
          await Printing.layoutPdf(
            onLayout: (format) async {
              return Printing.convertHtml(
                format: format,
                html: '<html><body>A temporary PDF body.</body></html>', // Placeholder, not used when printing a widget
                // This is where the magic happens, but requires more setup.
                // A simpler approach for now is just to print the widget directly if the package supports it.
                // Or generate HTML for printing. Let's focus on UI first. A simple print icon is a good start.
                // For a real implementation, you'd generate PDF from this data.
              );
            },
          );
           // A simpler action for now could just be a placeholder
           ScaffoldMessenger.of(context).showSnackBar(
             const SnackBar(content: Text('Print functionality would be here!')),
           );
        },
        child: const Icon(Icons.print),
      ),
      body: admitCardState.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, stack) => Center(child: Text('Error: $err')),
        data: (data) {
          // The URL building logic is correct and remains
          // ...

          // --- 4. REBUILD THE LAYOUT ---
          return SingleChildScrollView(
            // Use RepaintBoundary with the key for printing
            child: RepaintBoundary(
              key: _printKey,
              child: Container(
                margin: const EdgeInsets.all(16.0),
                padding: const EdgeInsets.all(16.0),
                decoration: BoxDecoration(
                  border: Border.all(color: Colors.black, width: 2),
                  color: Colors.white, // Ensure a white background for printing
                ),
                child: _AdmitCardContent(data: data), // Extract content to a stateless widget
              ),
            ),
          );
        },
      ),
    );
  }
}

// --- REPLACE THE OLD _AdmitCardContent WIDGET WITH THIS NEW ONE ---
class _AdmitCardContent extends StatelessWidget {
  final Map<String, dynamic> data;
  const _AdmitCardContent({required this.data});

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final studentDetails = data['student_details'] as Map<String, dynamic>;
    final schedule = data['schedule'] as List<dynamic>;

    // URL building logic is correct and remains here
    String? fullLogoUrl;
    final logoPath = data['school_logo_url'];
    if (logoPath != null && logoPath.isNotEmpty) {
      fullLogoUrl =
          logoPath.startsWith('http') ? logoPath : AppConfig.storageBaseUrl + logoPath;
    }

    String? fullPhotoUrl;
    final photoPath = data['student_photo_url'];
    if (photoPath != null && photoPath.isNotEmpty) {
      fullPhotoUrl = photoPath.startsWith('http')
          ? photoPath
          : AppConfig.storageBaseUrl + photoPath;
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // ==========================================================
        // 1. School Header Section (Re-created to match design)
        // ==========================================================
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            if (fullLogoUrl != null)
              Image.network(fullLogoUrl, height: 50,
                  errorBuilder: (context, error, stackTrace) => const Icon(Icons.school, size: 50))
            else
              const Icon(Icons.school, size: 50),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(data['school_name'], style: textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
                  Text("ADMIT CARD - ${data['exam_name']}", style: textTheme.bodyMedium),
                ],
              ),
            ),
          ],
        ),
        const Divider(thickness: 1.5, height: 32),

        // ==========================================================
        // 2. Student Details Section (Re-created to match design)
        // ==========================================================
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                children: studentDetails.entries.map((entry) {
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8.0),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SizedBox(
                          width: 100, // Fixed width for labels
                          child: Text(entry.key, style: const TextStyle(fontWeight: FontWeight.bold)),
                        ),
                        Expanded(child: Text(entry.value.toString())),
                      ],
                    ),
                  );
                }).toList(),
              ),
            ),
            const SizedBox(width: 16),
            CircleAvatar(
              radius: 40,
              backgroundColor: Colors.grey.shade200,
              backgroundImage: fullPhotoUrl != null ? NetworkImage(fullPhotoUrl) : null,
              child: fullPhotoUrl == null
                  ? const Icon(Icons.person, size: 40, color: Colors.grey)
                  : null,
            ),
          ],
        ),
        const SizedBox(height: 24),
        
        // ==========================================================
        // 3. Exam Schedule Section (Re-created to match design)
        // ==========================================================
        Center(child: Text('Exam Schedule', style: textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold))),
        const SizedBox(height: 16),
        // Header Row for the schedule
        Row(
          children: [
            _ScheduleHeader("Date"),
            _ScheduleHeader("Subject"),
            _ScheduleHeader("Time", alignment: TextAlign.right),
          ],
        ),
        const Divider(height: 1),
        // Schedule content using ListView
        ListView.separated(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: schedule.length,
          separatorBuilder: (context, index) => const Divider(height: 1),
          itemBuilder: (context, index) {
            final item = schedule[index];
            return Padding(
              padding: const EdgeInsets.symmetric(vertical: 12.0),
              child: Row(
                children: [
                  Expanded(flex: 2, child: Text(item['date'])),
                  Expanded(flex: 3, child: Text("${item['subject_name']} (${item['subject_code']})")),
                  Expanded(flex: 3, child: Text(item['time'], textAlign: TextAlign.right)),
                ],
              ),
            );
          },
        ),
        const Divider(height: 1),
        const SizedBox(height: 48),

        // ==========================================================
        // 4. Signatures Section (Re-created to match design)
        // ==========================================================
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            _SignatureLine(title: "Student's Signature"),
            _SignatureLine(title: "Principal's Signature"),
          ],
        ),
      ],
    );
  }

  // Helper widget for the schedule header
  Widget _ScheduleHeader(String title, {TextAlign alignment = TextAlign.left}) {
    return Expanded(
      flex: title == 'Subject' ? 3 : 2,
      child: Padding(
        padding: const EdgeInsets.only(bottom: 8.0),
        child: Text(
          title,
          style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.grey),
          textAlign: alignment,
        ),
      ),
    );
  }
}

// Helper widget for signature lines
class _SignatureLine extends StatelessWidget {
  final String title;
  const _SignatureLine({required this.title});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          width: 150,
          height: 1,
          color: Colors.black,
        ),
        const SizedBox(height: 4),
        Text(title),
      ],
    );
  }
}