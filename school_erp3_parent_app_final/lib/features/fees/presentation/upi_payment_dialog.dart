import 'dart:io';
import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:school_erp_parent_app/features/fees/presentation/fee_controller.dart';

class UpiPaymentDialog extends ConsumerStatefulWidget {
  final String orderId;
  final double amount;
  final String qrUrl;
  final String upiId;

  const UpiPaymentDialog({
    super.key,
    required this.orderId,
    required this.amount,
    required this.qrUrl,
    required this.upiId,
  });

  @override
  ConsumerState<UpiPaymentDialog> createState() => _UpiPaymentDialogState();
}

class _UpiPaymentDialogState extends ConsumerState<UpiPaymentDialog> {
  PlatformFile? _selectedFile;
  final _utrController = TextEditingController();
  bool _isUploading = false;

  Future<void> _pickFile() async {
    final result = await FilePicker.platform.pickFiles(type: FileType.image);
    if (result != null) {
      setState(() => _selectedFile = result.files.first);
    }
  }

  Future<void> _submitProof() async {
    if (_selectedFile == null || _utrController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Please select file and enter UTR')));
      return;
    }

    setState(() => _isUploading = true);

    try {
      // Call the NEW uploadProof method in FeeController
      await ref.read(feeControllerProvider.notifier).uploadProof(
        orderId: widget.orderId,
        utr: _utrController.text,
        filePath: _selectedFile!.path!,
      );
      
      Navigator.pop(context); // Close Dialog
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Payment submitted for verification!')));
      ref.refresh(feeControllerProvider); // Refresh list
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Upload failed: $e')));
    } finally {
      setState(() => _isUploading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Scan & Pay'),
      content: SingleChildScrollView(
        child: Column(
          children: [
            Image.network(widget.qrUrl, height: 200, width: 200),
            const SizedBox(height: 10),
            Text('Pay: ₹${widget.amount} to ${widget.upiId}'),
            const Divider(),
            TextField(
              controller: _utrController,
              decoration: const InputDecoration(labelText: 'Enter UTR / Ref No'),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                ElevatedButton(
                  onPressed: _pickFile,
                  child: const Text('Upload Screenshot'),
                ),
                const SizedBox(width: 10),
                if (_selectedFile != null)
                  Expanded(child: Text(_selectedFile!.name, overflow: TextOverflow.ellipsis)),
              ],
            ),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
        ElevatedButton(
          onPressed: _isUploading ? null : _submitProof,
          child: _isUploading ? const CircularProgressIndicator() : const Text('Submit'),
        ),
      ],
    );
  }
}