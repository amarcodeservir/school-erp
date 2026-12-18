// lib/features/fees/presentation/fee_screen.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:school_erp_parent_app/features/dashboard/presentation/dashboard_controller.dart';
import 'package:school_erp_parent_app/shared/widgets/main_scaffold.dart';
import '../data/models/fee_models.dart'; // Import the new models
import 'fee_controller.dart';

class FeeScreen extends ConsumerWidget {
  const FeeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final feeState = ref.watch(feeControllerProvider);
    final currencySymbol = ref.watch(dashboardControllerProvider).value?.dashboardData?['currency_symbol'] ?? '\$';

    return MainScaffold(
      title: 'Fees',
      body: feeState.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, stack) => Center(child: Text('Error: $err')),
        data: (feeData) {
          if (feeData.invoices.isEmpty) {
            return const Center(child: Text('No fee invoices found.'));
          }
          return Column(
            children: [
              _FeeSummarySection(summary: feeData.summary, currencySymbol: currencySymbol),
              const Divider(height: 1),
              Expanded(
                child: ListView.builder(
                  padding: const EdgeInsets.all(16.0),
                  itemCount: feeData.invoices.length,
                  itemBuilder: (context, index) {
                    final invoice = feeData.invoices[index];
                    return FeeInvoiceCard(invoice: invoice, currencySymbol: currencySymbol);
                  },
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _FeeSummarySection extends StatelessWidget {
  final FeeSummary summary;
  final String currencySymbol;
  const _FeeSummarySection({required this.summary, required this.currencySymbol});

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
            color: Theme.of(context).colorScheme.primary,
          ),
          _SummaryCard(
            title: 'Paid',
            amount: summary.totalPaid,
            currencySymbol: currencySymbol,
            color: Colors.green.shade600,
          ),
          _SummaryCard(
            title: 'Due',
            amount: summary.totalDue,
            currencySymbol: currencySymbol,
            color: Colors.red.shade600,
          ),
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
        Text(
          '$currencySymbol${amount.toStringAsFixed(2)}',
          style: Theme.of(context).textTheme.titleLarge?.copyWith(
                color: color,
                fontWeight: FontWeight.bold,
              ),
        ),
      ],
    );
  }
}


class FeeInvoiceCard extends StatelessWidget {
  final FeeInvoice invoice;
  final String currencySymbol;

  const FeeInvoiceCard({
    super.key,
    required this.invoice,
    required this.currencySymbol,
  });

  @override
  Widget build(BuildContext context) {
    final color = invoice.status == 'paid' ? Colors.green : (invoice.status == 'partial' ? Colors.orange : Colors.red);

    return Card(
      clipBehavior: Clip.antiAlias,
      child: ExpansionTile(
        title: Text(
          invoice.invoiceTitle,
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        subtitle: Text('Due: $currencySymbol${invoice.dueAmount.toStringAsFixed(2)}'),
        trailing: Chip(
          label: Text(invoice.status.toUpperCase()),
          backgroundColor: color.withOpacity(0.2),
          side: BorderSide.none,
        ),
        children: [
          ..._buildInvoiceDetails(context, currencySymbol),
          if (invoice.dueAmount > 0)
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: ElevatedButton(
                onPressed: () {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Payment Gateway coming soon!')),
                  );
                },
                child: const Text('Pay Now'),
              ),
            ),
        ],
      ),
    );
  }

  List<Widget> _buildInvoiceDetails(BuildContext context, String currencySymbol) {
    return [
      const Divider(height: 1),
      for (final item in invoice.items)
        ListTile(
          title: Text(item.name),
          subtitle: Text('Due Date: ${item.dueDate}'), // <<< ADDED DUE DATE
          trailing: Text('$currencySymbol${item.amount.toStringAsFixed(2)}'),
          dense: true,
        ),
      const Divider(height: 1),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text('Total Amount', style: TextStyle(fontWeight: FontWeight.bold)),
            Text('$currencySymbol${invoice.totalAmount.toStringAsFixed(2)}', style: const TextStyle(fontWeight: FontWeight.bold)),
          ],
        ),
      ),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text('Amount Paid'),
            Text('$currencySymbol${invoice.paidAmount.toStringAsFixed(2)}'),
          ],
        ),
      ),
    ];
  }
}