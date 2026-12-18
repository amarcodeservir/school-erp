import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:school_erp_parent_app/core/config/app_config.dart';
import 'package:school_erp_parent_app/core/storage/secure_storage_service.dart';
import 'package:school_erp_parent_app/shared/widgets/main_scaffold.dart';
import 'package:school_erp_parent_app/features/dashboard/presentation/dashboard_controller.dart';
import 'package:file_picker/file_picker.dart'; 

import '../data/models/fee_models.dart';
import 'fee_controller.dart';
import 'payment_webview_screen.dart';

class FeeScreen extends ConsumerWidget {
  const FeeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final feeState = ref.watch(feeControllerProvider);
    final currencySymbol = ref.watch(dashboardControllerProvider)
            .value
            ?.dashboardData?['currency_symbol'] ??
        '₹';

    return MainScaffold(
      title: 'Fees',
      actions: [
        TextButton.icon(
          onPressed: () => context.go('/dashboard/fees/history'),
          icon: const Icon(Icons.history, color: Colors.white),
          label: const Text('History', style: TextStyle(color: Colors.white)),
        ),
      ],
      body: feeState.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, stack) => Center(child: Text('Error: $err')),
        data: (feeData) {
          if (feeData.invoices.isEmpty) {
            return const Center(child: Text('No fee invoices found.'));
          }
          return RefreshIndicator(
            onRefresh: () => ref.refresh(feeControllerProvider.future),
            child: Column(
              children: [
                _FeeSummarySection(
                    summary: feeData.summary, currencySymbol: currencySymbol),
                const Divider(height: 1),
                Expanded(
                  child: ListView.builder(
                    padding: const EdgeInsets.all(16.0),
                    itemCount: feeData.invoices.length,
                    itemBuilder: (context, index) {
                      final invoice = feeData.invoices[index];
                      return FeeInvoiceCardNew(
                          invoice: invoice, currencySymbol: currencySymbol);
                    },
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _FeeSummarySection extends StatelessWidget {
  final FeeSummary summary;
  final String currencySymbol;
  const _FeeSummarySection(
      {required this.summary, required this.currencySymbol});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _SummaryCard(
              title: 'Total Fee',
              amount: summary.totalFee,
              currencySymbol: currencySymbol,
              color: Theme.of(context).colorScheme.primary),
          _SummaryCard(
              title: 'Paid',
              amount: summary.totalPaid,
              currencySymbol: currencySymbol,
              color: Colors.green.shade600),
          _SummaryCard(
              title: 'Due',
              amount: summary.totalDue,
              currencySymbol: currencySymbol,
              color: Colors.red.shade600),
        ],
      ),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  final String title;
  final double amount;
  final String currencySymbol;
  final Color color;
  const _SummaryCard({
    required this.title,
    required this.amount,
    required this.currencySymbol,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(title, style: Theme.of(context).textTheme.bodyMedium),
        const SizedBox(height: 4),
        Text('$currencySymbol${amount.toStringAsFixed(2)}',
            style: Theme.of(context)
                .textTheme
                .titleLarge
                ?.copyWith(color: color, fontWeight: FontWeight.bold)),
      ],
    );
  }
}

// =========================================================================
// FEE INVOICE CARD NEW (UPDATED LOGIC)
// =========================================================================
class FeeInvoiceCardNew extends ConsumerWidget {
  final FeeInvoice invoice;
  final String currencySymbol;

  const FeeInvoiceCardNew({
    super.key,
    required this.invoice,
    required this.currencySymbol,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final textTheme = Theme.of(context).textTheme;

    return Card(
      clipBehavior: Clip.antiAlias,
      margin: const EdgeInsets.only(bottom: 16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                    child: Text(invoice.invoiceTitle,
                        style: textTheme.titleMedium
                            ?.copyWith(fontWeight: FontWeight.bold))),
                Chip(
                  label: Text(invoice.status.toUpperCase(),
                      style: const TextStyle(
                          fontSize: 10, fontWeight: FontWeight.bold)),
                  backgroundColor:
                      _getStatusColor(invoice.status).withOpacity(0.2),
                  side: BorderSide.none,
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                ),
              ],
            ),
          ),
          // Table Header
          Container(
            color: Colors.grey.shade200,
            padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
            child: _FeeItemRow(
              feeType: 'Fee Type',
              amount: 'Amount',
              paid: 'Paid',
              due: 'Due',
              style: textTheme.bodySmall
                  ?.copyWith(fontWeight: FontWeight.bold, color: Colors.black54),
            ),
          ),
          // Items
          ...invoice.items.map((item) => Padding(
                padding: const EdgeInsets.symmetric(
                    horizontal: 16.0, vertical: 12.0),
                child: _FeeItemRow(
                  feeType: item.name,
                  amount: '$currencySymbol${item.amount.toStringAsFixed(2)}',
                  paid: '$currencySymbol${item.paidAmount.toStringAsFixed(2)}',
                  due: '$currencySymbol${item.dueAmount.toStringAsFixed(2)}',
                  style: textTheme.bodyMedium,
                ),
              )),
          const Divider(height: 1),
          // Total
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: _FeeItemRow(
              feeType: 'Total',
              amount:
                  '$currencySymbol${invoice.totalAmount.toStringAsFixed(2)}',
              paid: '$currencySymbol${invoice.paidAmount.toStringAsFixed(2)}',
              due: '$currencySymbol${invoice.dueAmount.toStringAsFixed(2)}',
              style:
                  textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.bold),
            ),
          ),
          // Pay Button
          if (invoice.dueAmount > 0)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              child: SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () => _handlePayment(context, ref),
                  child: const Text('Pay Now'),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Future<void> _handlePayment(BuildContext context, WidgetRef ref) async {
    try {
      showDialog(
          context: context,
          builder: (context) => const Center(child: CircularProgressIndicator()),
          barrierDismissible: false);

      // ✅ FIX 422 ERROR: Use invoice.id (Parent ID) instead of items.first.id
      final response = await ref.read(feeControllerProvider.notifier).createOrder(
            studentFeeId: invoice.id, 
            amount: invoice.dueAmount,
          );

      Navigator.pop(context); // Hide loading

      final String gateway = response['gateway'] ?? 'unknown';

      if (gateway.toLowerCase() == 'upiqr') {
        // === NATIVE UPI MANUAL FLOW ===
        final String qrUrl = response['qr_url'] ?? '';
        final String orderId = response['order_id'];
        final String upiId = response['upi_id'] ?? 'School UPI';

        await showDialog(
          context: context,
          builder: (context) => _UpiPaymentDialog(
            orderId: orderId,
            amount: invoice.dueAmount,
            qrUrl: qrUrl,
            upiId: upiId,
            currencySymbol: currencySymbol,
          ),
        );
      } else {
        // === WEBVIEW FLOW ===
        await _launchWebViewPayment(context, ref);
      }
    } catch (e) {
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Payment Error: ${e.toString()}')));
    }
  }

  Future<void> _launchWebViewPayment(BuildContext context, WidgetRef ref) async {
    final token = await SecureStorageService().readToken();
    if (token == null) return;
    final encodedToken = base64Url.encode(utf8.encode(token));
    const String targetUrl = '/parent/fees';
    final uri = Uri.parse(AppConfig.baseUrl).replace(
      path: '/auth/login-from-app/$encodedToken',
      queryParameters: {'redirect_to': targetUrl},
    );

    final result = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
          builder: (context) => PaymentWebViewScreen(url: uri.toString())),
    );

    if (result == true) {
      ref.invalidate(feeControllerProvider);
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Payment successful! Updating...')));
    }
  }

  Color _getStatusColor(String status) {
    switch (status) {
      case 'paid': return Colors.green;
      case 'partial': return Colors.orange;
      default: return Colors.red;
    }
  }
}

class _FeeItemRow extends StatelessWidget {
  final String feeType;
  final String amount;
  final String paid;
  final String due;
  final TextStyle? style;

  const _FeeItemRow(
      {required this.feeType,
      required this.amount,
      required this.paid,
      required this.due,
      this.style});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(flex: 3, child: Text(feeType, style: style)),
        Expanded(
            flex: 2,
            child: Text(amount, style: style, textAlign: TextAlign.right)),
        Expanded(
            flex: 2,
            child: Text(paid, style: style, textAlign: TextAlign.right)),
        Expanded(
            flex: 2,
            child: Text(due, style: style, textAlign: TextAlign.right)),
      ],
    );
  }
}

// =========================================================================
// NATIVE UPI DIALOG WIDGET (FIXED BORDER STYLE)
// =========================================================================
class _UpiPaymentDialog extends ConsumerStatefulWidget {
  final String orderId;
  final double amount;
  final String qrUrl;
  final String upiId;
  final String currencySymbol;

  const _UpiPaymentDialog({
    required this.orderId,
    required this.amount,
    required this.qrUrl,
    required this.upiId,
    required this.currencySymbol,
  });

  @override
  ConsumerState<_UpiPaymentDialog> createState() => __UpiPaymentDialogState();
}

class __UpiPaymentDialogState extends ConsumerState<_UpiPaymentDialog> {
  PlatformFile? _selectedFile;
  final _utrController = TextEditingController();
  bool _isUploading = false;

  Future<void> _pickFile() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.image,
        allowMultiple: false,
      );
      if (result != null) {
        setState(() => _selectedFile = result.files.first);
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not access gallery.')));
    }
  }

  Future<void> _submitProof() async {
    if (_selectedFile == null) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Please attach payment screenshot.')));
      return;
    }
    if (_utrController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Please enter the UTR/Reference No.')));
      return;
    }

    setState(() => _isUploading = true);

    try {
      await ref.read(feeControllerProvider.notifier).uploadProof(
            orderId: widget.orderId,
            utr: _utrController.text.trim(),
            filePath: _selectedFile!.path!,
          );

      if (mounted) {
        Navigator.pop(context); // Close Dialog
        ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Proof submitted successfully!')));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Upload failed: $e')));
      }
    } finally {
      if (mounted) setState(() => _isUploading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Scan & Pay'),
      scrollable: true,
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
                border: Border.all(color: Colors.grey.shade300),
                borderRadius: BorderRadius.circular(8)),
            child: Image.network(
              widget.qrUrl,
              height: 200,
              width: 200,
              fit: BoxFit.contain,
              errorBuilder: (ctx, err, stack) => const SizedBox(
                  height: 200,
                  width: 200,
                  child: Center(child: Icon(Icons.broken_image, size: 50))),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'Pay ${widget.currencySymbol}${widget.amount.toStringAsFixed(2)}',
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
          ),
          Text(
            'UPI ID: ${widget.upiId}',
            style: const TextStyle(fontSize: 12, color: Colors.grey),
          ),
          const Divider(height: 30),
          const Align(
            alignment: Alignment.centerLeft,
            child: Text('Step 2: Upload Proof',
                style: TextStyle(fontWeight: FontWeight.bold)),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _utrController,
            decoration: const InputDecoration(
              labelText: 'UTR / Transaction Ref No',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 10),
          InkWell(
            onTap: _pickFile,
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
              decoration: BoxDecoration(
                color: Colors.grey.shade100,
                borderRadius: BorderRadius.circular(4),
                // ✅ FIXED: Removed style: BorderStyle.dashed
                border: Border.all(color: Colors.grey.shade400),
              ),
              child: Row(
                children: [
                  const Icon(Icons.attach_file, color: Colors.grey),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      _selectedFile != null
                          ? _selectedFile!.name
                          : 'Tap to attach screenshot...',
                      style: TextStyle(
                        color: _selectedFile != null ? Colors.black : Colors.grey,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: _isUploading ? null : _submitProof,
          child: _isUploading
              ? const SizedBox(
                  width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
              : const Text('Submit Proof'),
        ),
      ],
    );
  }
}