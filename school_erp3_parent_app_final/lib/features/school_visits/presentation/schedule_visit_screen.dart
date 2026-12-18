import 'package:flutter/material.dart';
import 'package:school_erp_parent_app/core/error/app_exception.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:school_erp_parent_app/features/dashboard/presentation/dashboard_controller.dart';
import 'package:school_erp_parent_app/shared/widgets/main_scaffold.dart';
import 'package:school_erp_parent_app/core/config/app_config.dart';
import 'school_visit_controller.dart';

class ScheduleVisitScreen extends ConsumerStatefulWidget {
  const ScheduleVisitScreen({super.key});

  @override
  ConsumerState<ScheduleVisitScreen> createState() => _ScheduleVisitScreenState();
}

class _ScheduleVisitScreenState extends ConsumerState<ScheduleVisitScreen> {
  final _formKey = GlobalKey<FormState>();
  final _personToMeetController = TextEditingController();
  final _purposeController = TextEditingController();
  
  // Custom visitor fields for when the API returns no visitors
  final _customNameController = TextEditingController();
  final _customRelationController = TextEditingController();
  final _customPhoneController = TextEditingController();

  int? _selectedVisitorIndex;
  DateTime? _selectedDateTime;
  bool _isSubmitting = false;

  @override
  void dispose() {
    _personToMeetController.dispose();
    _purposeController.dispose();
    _customNameController.dispose();
    _customRelationController.dispose();
    _customPhoneController.dispose();
    super.dispose();
  }

  Future<void> _selectDateTime() async {
    final DateTime now = DateTime.now();
    final DateTime? pickedDate = await showDatePicker(
      context: context,
      initialDate: now.add(const Duration(minutes: 10)),
      firstDate: now,
      lastDate: now.add(const Duration(days: 90)),
    );

    if (pickedDate != null) {
      if (!mounted) return;
      final TimeOfDay? pickedTime = await showTimePicker(
        context: context,
        initialTime: const TimeOfDay(hour: 9, minute: 0),
      );

      if (pickedTime != null) {
        setState(() {
          _selectedDateTime = DateTime(
            pickedDate.year,
            pickedDate.month,
            pickedDate.day,
            pickedTime.hour,
            pickedTime.minute,
          );
        });
      }
    }
  }

  Future<void> _submitForm(List visitorsList) async {
    if (!_formKey.currentState!.validate()) return;

    if (visitorsList.isNotEmpty && _selectedVisitorIndex == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select a visitor.')),
      );
      return;
    }

    if (_selectedDateTime == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please pick an appointment date and time.')),
      );
      return;
    }

    setState(() {
      _isSubmitting = true;
    });

    try {
      final selectedChild = ref.read(dashboardControllerProvider).value?.selectedChild;
      if (selectedChild == null) throw 'No student selected.';

      final repository = ref.read(schoolVisitsRepositoryProvider);
      
      String vName = '';
      String vRelation = '';
      String vPhone = '';

      if (visitorsList.isNotEmpty) {
        final selectedVisitor = Map<String, dynamic>.from(visitorsList[_selectedVisitorIndex!]);
        vName = selectedVisitor['name'] ?? '';
        vRelation = selectedVisitor['relation'] ?? '';
        vPhone = selectedVisitor['phone'] ?? '';
      } else {
        vName = _customNameController.text.trim();
        vRelation = _customRelationController.text.trim();
        vPhone = _customPhoneController.text.trim();
      }

      await repository.scheduleVisit(
        studentId: selectedChild['id'],
        visitorName: vName,
        relation: vRelation,
        phone: vPhone,
        purpose: _purposeController.text.trim(),
        appointmentDatetime: DateFormat('yyyy-MM-dd HH:mm:ss').format(_selectedDateTime!),
        personToMeet: _personToMeetController.text.trim().isNotEmpty 
            ? _personToMeetController.text.trim()
            : null,
      );

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('School visit scheduled successfully!'),
          backgroundColor: Colors.green,
        ),
      );

      Navigator.of(context).pop(true);
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(AppException.from(e).message),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isSubmitting = false;
        });
      }
    }
  }

  Widget _buildTextField(String label, TextEditingController controller, String hint, {bool isRequired = false}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: Color(0xFF1E3A8A)),
        ),
        const SizedBox(height: 8),
        TextFormField(
          controller: controller,
          validator: isRequired ? (val) => val == null || val.trim().isEmpty ? 'Required field' : null : null,
          decoration: InputDecoration(
            hintText: hint,
            fillColor: Colors.white,
            filled: true,
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: Colors.grey.shade300, width: 1.5),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: Colors.grey.shade300, width: 1.5),
            ),
          ),
        ),
        const SizedBox(height: 16),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final visitsState = ref.watch(schoolVisitsProvider);

    return MainScaffold(
      title: 'Schedule Visit',
      body: visitsState.when(
        loading: () => Center(child: CircularProgressIndicator(color: Theme.of(context).primaryColor)),
        error: (err, stack) => Center(child: Text(AppException.from(err).message)),
        data: (data) {
          final List visitorsList = data['visitors'] ?? [];

          // Auto-select first visitor if none is selected yet
          if (_selectedVisitorIndex == null && visitorsList.isNotEmpty) {
            _selectedVisitorIndex = 0;
          }

          return SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (visitorsList.isNotEmpty) ...[
                    const Text(
                      'Select visitor',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF1E3A8A), // Clean deep blue label
                      ),
                    ),
                    const SizedBox(height: 8),
                    ...visitorsList.asMap().entries.map((entry) {
                      final int idx = entry.key;
                      final visitor = Map<String, dynamic>.from(entry.value);
                      final String name = visitor['name'] ?? '';
                      final String relation = visitor['relation'] ?? '';
                      final bool isSelected = _selectedVisitorIndex == idx;

                      return Card(
                        elevation: 0,
                        margin: const EdgeInsets.only(bottom: 10),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                          side: BorderSide(
                            color: isSelected ? const Color(0xFF3B82F6) : Colors.grey.shade200,
                            width: 1.5,
                          ),
                        ),
                        color: isSelected ? const Color(0xFFEFF6FF) : Colors.white,
                        child: RadioListTile<int>(
                          value: idx,
                          groupValue: _selectedVisitorIndex,
                          onChanged: (val) {
                            setState(() {
                              _selectedVisitorIndex = val;
                            });
                          },
                          title: Text(
                            name,
                            style: const TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF1E293B)),
                          ),
                          subtitle: Text(
                            relation,
                            style: const TextStyle(color: Color(0xFF64748B), fontSize: 12),
                          ),
                          secondary: CircleAvatar(
                            backgroundColor: const Color(0xFF3B82F6),
                            radius: 16,
                            backgroundImage: visitor['photo'] != null && visitor['photo'].toString().isNotEmpty
                                ? NetworkImage(AppConfig.getImageUrl(visitor['photo'].toString()))
                                : null,
                            child: visitor['photo'] != null && visitor['photo'].toString().isNotEmpty
                                ? null
                                : Text(
                                    name.isNotEmpty ? name[0] : 'V',
                                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                                  ),
                          ),
                          activeColor: const Color(0xFF3B82F6),
                          controlAffinity: ListTileControlAffinity.leading,
                        ),
                      );
                    }),
                    const SizedBox(height: 16),
                  ] else ...[
                    Container(
                      padding: const EdgeInsets.all(16),
                      margin: const EdgeInsets.only(bottom: 16),
                      decoration: BoxDecoration(
                        color: Colors.blue.shade50,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.blue.shade200),
                      ),
                      child: const Row(
                        children: [
                          Icon(Icons.info_outline, color: Colors.blue),
                          SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              'No registered visitors found. Please enter visitor details manually below.',
                              style: TextStyle(color: Colors.blue, fontSize: 13),
                            ),
                          ),
                        ],
                      ),
                    ),
                    _buildTextField('Visitor Name', _customNameController, 'Enter your full name', isRequired: true),
                    _buildTextField('Relation to Student', _customRelationController, 'e.g. Father, Mother', isRequired: true),
                    _buildTextField('Phone Number', _customPhoneController, 'Enter phone number', isRequired: true),
                  ],
                  const Text(
                    'Appointment Date & Time',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF1E3A8A),
                    ),
                  ),
                  const SizedBox(height: 8),
                  InkWell(
                    onTap: _selectDateTime,
                    borderRadius: BorderRadius.circular(12),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.grey.shade300, width: 1.5),
                      ),
                      child: Row(
                        children: [
                          Icon(Icons.calendar_month, color: Colors.grey.shade600),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              _selectedDateTime == null
                                  ? 'Select date and time'
                                  : DateFormat('dd/MM/yyyy, hh:mm a').format(_selectedDateTime!),
                              style: TextStyle(
                                fontSize: 14,
                                color: _selectedDateTime == null ? Colors.grey.shade500 : const Color(0xFF1E293B),
                                fontWeight: _selectedDateTime == null ? FontWeight.normal : FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Person to Meet (Optional)',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF1E3A8A),
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextFormField(
                    controller: _personToMeetController,
                    decoration: InputDecoration(
                      hintText: 'e.g. Class Teacher, Principal',
                      fillColor: Colors.white,
                      filled: true,
                      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(color: Colors.grey.shade300, width: 1.5),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(color: Colors.grey.shade300, width: 1.5),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Purpose of Visit',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF1E3A8A),
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextFormField(
                    controller: _purposeController,
                    maxLines: 4,
                    validator: (val) {
                      if (val == null || val.trim().isEmpty) {
                        return 'Please explain the purpose of your visit';
                      }
                      return null;
                    },
                    decoration: InputDecoration(
                      hintText: 'Describe the reason for your visit...',
                      fillColor: Colors.white,
                      filled: true,
                      contentPadding: const EdgeInsets.all(16),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(color: Colors.grey.shade300, width: 1.5),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(color: Colors.grey.shade300, width: 1.5),
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: ElevatedButton(
                      onPressed: _isSubmitting ? null : () => _submitForm(visitorsList),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Theme.of(context).primaryColor,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: _isSubmitting
                          ? const CircularProgressIndicator(color: Colors.white)
                          : const Text(
                              'Confirm Appointment',
                              style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                                fontSize: 16,
                              ),
                            ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
