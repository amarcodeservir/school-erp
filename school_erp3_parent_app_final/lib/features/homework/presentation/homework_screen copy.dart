// lib/features/homework/presentation/homework_screen.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:file_picker/file_picker.dart';
import 'package:go_router/go_router.dart';
import 'package:school_erp_parent_app/shared/widgets/main_scaffold.dart';
import '../data/models/homework.dart';
import 'homework_controller.dart';
import 'package:flutter_html/flutter_html.dart';
import 'package:url_launcher/url_launcher.dart';

class HomeworkScreen extends ConsumerWidget {
  const HomeworkScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final homeworkState = ref.watch(homeworkControllerProvider);

    return MainScaffold(
      title: 'Homework',
      body: homeworkState.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, stack) => Center(child: Text('Error: $err')),
        data: (homeworkList) {
          if (homeworkList.isEmpty) {
            return const Center(child: Text('No homework found.'));
          }
          return ListView.builder(
            padding: const EdgeInsets.all(8.0),
            itemCount: homeworkList.length,
            itemBuilder: (context, index) {
              return HomeworkCard(homework: homeworkList[index]);
            },
          );
        },
      ),
    );
  }
}

class HomeworkCard extends StatelessWidget {
  final Homework homework;
  const HomeworkCard({super.key, required this.homework});

  @override
  Widget build(BuildContext context) {
    final bool isSubmitted = homework.submission != null;
    final String statusText = homework.submission?.status ?? 'Pending';
    final Color statusColor = isSubmitted ? (statusText == 'Evaluated' ? Colors.blue : Colors.green) : Colors.orange;

    return Card(
      margin: const EdgeInsets.symmetric(vertical: 8.0),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => context.go('/dashboard/homework/detail', extra: homework),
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
                      homework.title,
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                  ),
                  Chip(
                    label: Text(statusText),
                    backgroundColor: statusColor.withOpacity(0.2),
                    side: BorderSide.none,
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text('Subject: ${homework.subject}'),
              Text('Due Date: ${homework.dueDate}'),
              const Divider(height: 24),
              if (homework.descriptionPreview != null && homework.descriptionPreview!.isNotEmpty)
                Text(
                  homework.descriptionPreview!,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                )
              else
                const Text('No description.', style: TextStyle(fontStyle: FontStyle.italic)),
            ],
          ),
        ),
      ),
    );
  }
}

// <<< NEW WIDGET: HomeworkDetailScreen >>>
class HomeworkDetailScreen extends ConsumerStatefulWidget {
  final Homework homework;
  const HomeworkDetailScreen({super.key, required this.homework});

  @override
  ConsumerState<HomeworkDetailScreen> createState() => _HomeworkDetailScreenState();
}

class _HomeworkDetailScreenState extends ConsumerState<HomeworkDetailScreen> {
  bool _isSubmitting = false;

  Future<void> _submitHomework() async {
    final result = await FilePicker.platform.pickFiles();
    if (result == null || result.files.single.path == null) return;

    setState(() => _isSubmitting = true);

    try {
      final filePath = result.files.single.path!;
      await ref.read(homeworkControllerProvider.notifier).submitHomework(
        homeworkId: widget.homework.id,
        filePath: filePath,
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Homework submitted successfully!'),
          backgroundColor: Colors.green,
        ));
        // Go back to the list screen after successful submission
        context.pop();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('Submission failed: $e'),
          backgroundColor: Colors.red,
        ));
      }
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  Future<void> _launchUrl(String url) async {
    final uri = Uri.parse(url);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } else {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not open file: $url')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final homework = widget.homework;
    final submission = homework.submission;

    return Scaffold(
      appBar: AppBar(title: Text(homework.title)),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Homework Details
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(homework.title, style: Theme.of(context).textTheme.headlineSmall),
              subtitle: Text('Subject: ${homework.subject}\nDue Date: ${homework.dueDate}'),
            ),
            const Divider(),
            if (homework.fileUrl != null)
              ListTile(
                leading: const Icon(Icons.attach_file),
                title: const Text('Download Attachment'),
                onTap: () => _launchUrl(homework.fileUrl!),
                trailing: const Icon(Icons.download),
              ),
            const SizedBox(height: 16),
            Text('Description', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            if (homework.descriptionHtml != null && homework.descriptionHtml!.isNotEmpty)
              Html(data: homework.descriptionHtml)
            else
              const Text('No description provided.', style: TextStyle(fontStyle: FontStyle.italic)),
            
            const SizedBox(height: 24),
            
            // Submission Section
            const Divider(thickness: 2),
            const SizedBox(height: 16),
            Text('Your Submission', style: Theme.of(context).textTheme.headlineSmall),
            const SizedBox(height: 16),

            if (submission != null) ...[
              // Display submission details
              _buildSubmissionDetails(submission)
            ] else if (_isSubmitting) ...[
              const Center(child: CircularProgressIndicator())
            ] else ...[
              // Show submission button
              Center(
                child: ElevatedButton.icon(
                  onPressed: _submitHomework,
                  icon: const Icon(Icons.upload_file),
                  label: const Text('Submit Your Homework'),
                  style: ElevatedButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12)),
                ),
              )
            ]
          ],
        ),
      ),
    );
  }

  Widget _buildSubmissionDetails(Submission submission) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ListTile(
          leading: const Icon(Icons.check_circle, color: Colors.green),
          title: Text('Submitted on: ${submission.submittedAt}'),
          subtitle: Text('Status: ${submission.status}'),
        ),
        ListTile(
          leading: const Icon(Icons.file_download),
          title: const Text('View Your Submission'),
          onTap: () => _launchUrl(submission.fileUrl),
        ),
        if (submission.status == 'Evaluated')
          Card(
            color: Theme.of(context).colorScheme.surfaceVariant,
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Evaluation', style: Theme.of(context).textTheme.titleMedium),
                  const Divider(),
                  Text('Marks: ${submission.marks ?? "Not awarded"}'),
                  const SizedBox(height: 8),
                  Text('Remarks: ${submission.remarks ?? "No remarks."}'),
                ],
              ),
            ),
          )
      ],
    );
  }
}