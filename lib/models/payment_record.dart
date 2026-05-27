class PaymentRecord {
  PaymentRecord({
    required this.id,
    required this.amount,
    required this.paidAt,
    this.note,
  });

  final String id;
  final double amount;
  final DateTime paidAt;
  final String? note;

  Map<String, dynamic> toJson() => {
        'id': id,
        'amount': amount,
        'paidAt': paidAt.toIso8601String(),
        'note': note,
      };

  factory PaymentRecord.fromJson(Map<String, dynamic> json) {
    return PaymentRecord(
      id: json['id'] as String,
      amount: (json['amount'] as num).toDouble(),
      paidAt: DateTime.parse(json['paidAt'] as String),
      note: json['note'] as String?,
    );
  }
}
