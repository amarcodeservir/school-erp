class PaymentHistoryItem {
  final String receiptNo;
  final DateTime date;
  final String feeGroup;
  final String mode;
  final double amount;
  final String status;
  final int? feeDepositId;
  final String source;

  PaymentHistoryItem({
    required this.receiptNo,
    required this.date,
    required this.feeGroup,
    required this.mode,
    required this.amount,
    required this.status,
    this.feeDepositId,
    required this.source,
  });

  /// Whether this payment has a downloadable PDF receipt.
  /// Only offline payments (FeeDeposit records) have server-rendered receipts.
  bool get hasReceipt => feeDepositId != null && source == 'offline';

  factory PaymentHistoryItem.fromJson(Map<String, dynamic> json) {
    return PaymentHistoryItem(
      receiptNo: json['receipt_no'] as String? ?? 'N/A',
      date: DateTime.parse(json['date'] as String),
      feeGroup: json['fee_group'] as String? ?? 'N/A',
      mode: json['mode'] as String? ?? 'N/A',
      amount: double.tryParse(json['amount'].toString()) ?? 0.0,
      status: json['status'] as String? ?? 'Unknown',
      feeDepositId: (json['fee_deposit_id'] as num?)?.toInt(),
      source: json['source'] as String? ?? 'unknown',
    );
  }
}