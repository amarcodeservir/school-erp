import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:school_erp_parent_app/features/dashboard/presentation/dashboard_controller.dart';
import 'package:school_erp_parent_app/shared/presentation/pdf_viewer_screen.dart';
import 'package:school_erp_parent_app/shared/widgets/main_scaffold.dart';
import 'package:school_erp_parent_app/shared/widgets/app_skeletons.dart';
import '../data/fee_repository.dart';
import '../data/models/payment_history_item.dart';
import 'payment_history_controller.dart';

class PaymentHistoryScreen extends ConsumerStatefulWidget {
  const PaymentHistoryScreen({super.key});

  @override
  ConsumerState<PaymentHistoryScreen> createState() => _PaymentHistoryScreenState();
}

class _PaymentHistoryScreenState extends ConsumerState<PaymentHistoryScreen> {
  String _searchQuery = '';
  bool _isAscending = false;

  @override
  Widget build(BuildContext context) {
    final historyState = ref.watch(paymentHistoryControllerProvider);
    final currencySymbol = ref.watch(dashboardControllerProvider).value?.dashboardData?['currency_symbol'] ?? '₹';

    return MainScaffold(
      title: 'Payment History',
      body: RefreshIndicator(
        onRefresh: () => ref.refresh(paymentHistoryControllerProvider.future),
        child: historyState.when(
          loading: () => const AppListSkeleton(),
          error: (err, stack) => Center(child: Text('Error: $err')),
          data: (history) {
            if (history.isEmpty) {
              return const Center(child: Text('No transactions found.'));
            }

            var filteredHistory = _searchQuery.isEmpty
                ? List.of(history)
                : history.where((item) {
                    final query = _searchQuery.toLowerCase();
                    return item.feeGroup.toLowerCase().contains(query) ||
                           item.receiptNo.toLowerCase().contains(query);
                  }).toList();

            filteredHistory.sort((a, b) {
              if (_isAscending) {
                return a.date.compareTo(b.date);
              } else {
                return b.date.compareTo(a.date);
              }
            });

            return Column(
              children: [
                // Search & Filter Bar
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                  child: Row(
                    children: [
                      Expanded(
                        child: TextField(
                          onChanged: (value) => setState(() => _searchQuery = value),
                          decoration: InputDecoration(
                            hintText: 'Search receipts...',
                            prefixIcon: const Icon(Icons.search, color: Colors.grey, size: 20),
                            suffixIcon: _searchQuery.isNotEmpty
                                ? IconButton(
                                    icon: const Icon(Icons.clear, size: 18),
                                    onPressed: () {
                                      setState(() => _searchQuery = '');
                                      FocusScope.of(context).unfocus();
                                    },
                                  )
                                : null,
                            filled: true,
                            fillColor: Colors.white,
                            contentPadding: const EdgeInsets.symmetric(vertical: 0, horizontal: 16),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(8),
                              borderSide: BorderSide(color: Colors.grey.shade300),
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(8),
                              borderSide: BorderSide(color: Colors.grey.shade300),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(8),
                              borderSide: BorderSide(color: Theme.of(context).primaryColor, width: 1.5),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: Colors.grey.shade300),
                        ),
                        child: IconButton(
                          icon: Icon(
                            _isAscending ? Icons.arrow_upward_rounded : Icons.arrow_downward_rounded,
                            color: Theme.of(context).primaryColor,
                            size: 22,
                          ),
                          tooltip: _isAscending ? 'Oldest First' : 'Newest First',
                          onPressed: () {
                            setState(() {
                              _isAscending = !_isAscending;
                            });
                          },
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: filteredHistory.isEmpty
                      ? const Center(child: Text('No matching transactions found.'))
                      : ListView.builder(
                          padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                          itemCount: filteredHistory.length,
                          itemBuilder: (context, index) {
                            final item = filteredHistory[index];
                            return PaymentHistoryCard(item: item, currencySymbol: currencySymbol);
                          },
                        ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class PaymentHistoryCard extends ConsumerWidget {
  final PaymentHistoryItem item;
  final String currencySymbol;

  const PaymentHistoryCard({super.key, required this.item, required this.currencySymbol});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final textTheme = Theme.of(context).textTheme;
    final statusLower = item.status.toLowerCase();
    final Color statusBg;
    final Color statusFg;
    if (statusLower == 'successful') {
      statusBg = Colors.green.shade100;
      statusFg = Colors.green.shade800;
    } else if (statusLower == 'verification pending') {
      statusBg = Colors.orange.shade100;
      statusFg = Colors.orange.shade800;
    } else {
      statusBg = Colors.red.shade100;
      statusFg = Colors.red.shade800;
    }

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(item.receiptNo, style: textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.bold)),
                ),
                Text(DateFormat('d MMM, yyyy').format(item.date), style: textTheme.bodySmall),
              ],
            ),
            const Divider(height: 24),
            Text(item.feeGroup, style: textTheme.titleMedium),
            const SizedBox(height: 16),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  flex: 3,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Amount Paid', style: textTheme.bodySmall),
                      Text('$currencySymbol${item.amount.toStringAsFixed(2)}', style: textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
                    ],
                  ),
                ),
                Expanded(
                  flex: 4,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Payment Mode', style: textTheme.bodySmall),
                      Text(
                        item.mode,
                        style: textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Chip(
                  label: Text(item.status, style: TextStyle(color: statusFg, fontSize: 12, fontWeight: FontWeight.w600)),
                  backgroundColor: statusBg,
                  side: BorderSide.none,
                  materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
              ],
            ),
            // Download Receipt Button — only for offline payments with a FeeDeposit record
            if (item.hasReceipt) ...[
              const Divider(height: 24),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: () => _openReceiptPdf(context, ref),
                  icon: const Icon(Icons.picture_as_pdf_rounded, size: 18),
                  label: const Text('View Receipt'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Theme.of(context).primaryColor,
                    side: BorderSide(color: Theme.of(context).primaryColor.withValues(alpha: 0.5)),
                    padding: const EdgeInsets.symmetric(vertical: 10),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  void _openReceiptPdf(BuildContext context, WidgetRef ref) {
    final studentId = ref.read(dashboardControllerProvider).value?.selectedChild?['id'];
    if (studentId == null) return;

    final repository = FeeRepository();

    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => PdfViewerScreen(
          title: 'Fee Receipt',
          fileName: 'Fee_Receipt_${item.receiptNo}.pdf',
          loader: () => repository.downloadReceiptPdf(
            studentId: studentId as int,
            feeDepositId: item.feeDepositId!,
          ),
        ),
      ),
    );
  }
}