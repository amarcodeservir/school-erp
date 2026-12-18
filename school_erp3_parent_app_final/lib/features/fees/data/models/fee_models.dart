// lib/features/fees/data/models/fee_models.dart

// Represents the summary data
class FeeSummary {
  final double totalFee;
  final double totalPaid;
  final double totalDue;

  FeeSummary({
    required this.totalFee,
    required this.totalPaid,
    required this.totalDue,
  });

  factory FeeSummary.fromJson(Map<String, dynamic> json) {
    return FeeSummary(
      totalFee: (json['total_fee'] as num?)?.toDouble() ?? 0.0,
      totalPaid: (json['total_paid'] as num?)?.toDouble() ?? 0.0,
      totalDue: (json['total_due'] as num?)?.toDouble() ?? 0.0,
    );
  }
}

class FeeItem {
  final int id;
  final String name;
  final String dueDate;
  final double amount;
  final double discountAmount;
  final double fineAmount;
  final double paidAmount;
  final double dueAmount;
  final String status;

  FeeItem({
    required this.id,
    required this.name,
    required this.dueDate,
    required this.amount,
    required this.discountAmount,
    required this.fineAmount,
    required this.paidAmount,
    required this.dueAmount,
    required this.status,
  });

  factory FeeItem.fromJson(Map<String, dynamic> json) {
    return FeeItem(
      id: (json['id'] as num?)?.toInt() ?? 0,
      name: json['name'] as String? ?? 'N/A',
      dueDate: json['due_date'] as String? ?? 'N/A',
      amount: (json['amount'] as num?)?.toDouble() ?? 0.0,
      discountAmount: (json['discount_amount'] as num?)?.toDouble() ?? 0.0,
      fineAmount: (json['fine_amount'] as num?)?.toDouble() ?? 0.0,
      paidAmount: (json['paid_amount'] as num?)?.toDouble() ?? 0.0,
      dueAmount: (json['due_amount'] as num?)?.toDouble() ?? 0.0,
      status: json['status'] as String? ?? 'unknown',
    );
  }
}

// Represents a full fee invoice
class FeeInvoice {
  final int id;
  final String invoiceTitle;
  final double totalAmount;
  final double discountAmount;
  final double fineAmount;
  final double paidAmount;
  final double dueAmount;
  final String status;
  final List<FeeItem> items;

  FeeInvoice({
    required this.id,
    required this.invoiceTitle,
    required this.totalAmount,
    required this.discountAmount,
    required this.fineAmount,
    required this.paidAmount,
    required this.dueAmount,
    required this.status,
    required this.items,
  });

  factory FeeInvoice.fromJson(Map<String, dynamic> json) {
    return FeeInvoice(
      id: (json['id'] as num?)?.toInt() ?? 0,
      invoiceTitle: json['invoice_title'] as String? ?? 'Invoice',
      totalAmount: (json['total_amount'] as num?)?.toDouble() ?? 0.0,
      discountAmount: (json['discount_amount'] as num?)?.toDouble() ?? 0.0,
      fineAmount: (json['fine_amount'] as num?)?.toDouble() ?? 0.0,
      paidAmount: (json['paid_amount'] as num?)?.toDouble() ?? 0.0,
      dueAmount: (json['due_amount'] as num?)?.toDouble() ?? 0.0,
      status: json['status'] as String? ?? 'unknown',
      items: (json['items'] as List<dynamic>?)
          ?.map((itemJson) => FeeItem.fromJson(itemJson))
          .toList() ?? [],
    );
  }
}

// Represents the entire API response
class FeeData {
  final FeeSummary summary;
  final List<FeeInvoice> invoices;

  FeeData({required this.summary, required this.invoices});

  factory FeeData.fromJson(Map<String, dynamic> json) {
    return FeeData(
      summary: FeeSummary.fromJson(json['summary']),
      invoices: (json['invoices'] as List<dynamic>)
          .map((invoiceJson) => FeeInvoice.fromJson(invoiceJson))
          .toList(),
    );
  }
}