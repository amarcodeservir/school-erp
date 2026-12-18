// lib/features/study_center/presentation/study_center_screen.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:school_erp_parent_app/shared/widgets/main_scaffold.dart';
import 'package:school_erp_parent_app/features/study_center/data/models/study_material.dart';
import 'package:school_erp_parent_app/features/study_center/data/models/syllabus_topic.dart';
import 'package:school_erp_parent_app/features/study_center/data/models/general_material_group.dart'; // <<< ADDED THIS IMPORT
import 'study_center_controller.dart';

class StudyCenterScreen extends ConsumerWidget {
  const StudyCenterScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final studyCenterState = ref.watch(studyCenterControllerProvider);

    return MainScaffold(
      title: 'Study Center',
      body: studyCenterState.when(
        loading: () => const Center(child: CircularProgressIndicator()), // <<< FIXED TYPO HERE
        error: (err, stack) => Center(child: Text('Error: $err')),
        data: (state) {
          if (state.syllabus.isEmpty && state.generalMaterials.isEmpty) {
            return const Center(child: Text('No study materials or syllabus found.'));
          }
          return SingleChildScrollView(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (state.syllabus.isNotEmpty) ...[
                  Text('Syllabus', style: Theme.of(context).textTheme.headlineSmall),
                  const SizedBox(height: 16),
                  ...state.syllabus.map((topic) => SyllabusTopicWidget(topic: topic)).toList(),
                  const SizedBox(height: 32),
                ],
                if (state.generalMaterials.isNotEmpty) ...[
                  Text('General Study Materials', style: Theme.of(context).textTheme.headlineSmall),
                  const SizedBox(height: 16),
                  ...state.generalMaterials.map((group) => GeneralMaterialGroupWidget(group: group)).toList(),
                ],
              ],
            ),
          );
        },
      ),
    );
  }
}

class SyllabusTopicWidget extends ConsumerWidget {
  final SyllabusTopic topic;
  const SyllabusTopicWidget({super.key, required this.topic});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8.0),
      child: ExpansionTile(
        title: Text(topic.title, style: Theme.of(context).textTheme.titleMedium),
        subtitle: Text('Subject: ${topic.subjectName}'),
        children: [
          if (topic.description != null && topic.description!.isNotEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
              child: Text(topic.description!),
            ),
          if (topic.materials.isNotEmpty)
            ...topic.materials.map((material) => StudyMaterialTile(material: material)).toList(),
          if (topic.children.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(left: 16.0),
              child: Column(
                children: topic.children.map((child) => SyllabusTopicWidget(topic: child)).toList(),
              ),
            ),
        ],
      ),
    );
  }
}

class GeneralMaterialGroupWidget extends StatelessWidget {
  final GeneralMaterialGroup group; // <<< Corrected type reference
  const GeneralMaterialGroupWidget({super.key, required this.group});

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8.0),
      child: ExpansionTile(
        title: Text('Subject: ${group.subjectName}', style: Theme.of(context).textTheme.titleMedium),
        children: group.materials.map((material) => StudyMaterialTile(material: material)).toList(),
      ),
    );
  }
}

class StudyMaterialTile extends ConsumerWidget {
  final StudyMaterial material;
  const StudyMaterialTile({super.key, required this.material});

  IconData _getMaterialIcon(String type) {
    switch (type) {
      case 'file': return Icons.file_present;
      case 'link': return Icons.link;
      case 'text': return Icons.description;
      default: return Icons.help_outline;
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ListTile(
      leading: Icon(_getMaterialIcon(material.type)),
      title: Text(material.title),
      subtitle: Text('Added: ${material.createdAt.toLocal().toString().substring(0, 10)}'),
      trailing: material.type != 'text' ? const Icon(Icons.open_in_new) : null,
      onTap: () {
        if (material.type != 'text') {
          ref.read(studyCenterControllerProvider.notifier).openMaterial(material.content, material.type);
        } else {
          showDialog(
            context: context,
            builder: (BuildContext context) {
              return AlertDialog(
                title: Text(material.title),
                content: SingleChildScrollView(child: Text(material.content)),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('Close'),
                  ),
                ],
              );
            },
          );
        }
      },
    );
  }
}