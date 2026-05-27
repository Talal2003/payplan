import 'payment_frequency.dart';
import 'payment_record.dart';
import '../utils/date_helpers.dart';

class PaymentPlan {
  PaymentPlan({
    required this.id,
    required this.personName,
    required this.totalAmount,
    required this.installmentAmount,
    required this.frequency,
    required this.startDate,
    required this.nextDueDate,
    required this.payments,
    this.note,
    this.createdAt,
  });

  final String id;
  final String personName;
  final double totalAmount;
  final double installmentAmount;
  final PaymentFrequency frequency;
  final DateTime startDate;
  final DateTime nextDueDate;
  final List<PaymentRecord> payments;
  final String? note;
  final DateTime? createdAt;

  double get paidAmount =>
      payments.fold(0, (sum, payment) => sum + payment.amount);

  double get remainingAmount =>
      (totalAmount - paidAmount).clamp(0, totalAmount);

  bool get isFullyPaid => remainingAmount <= 0.001;

  int get totalInstallments =>
      (totalAmount / installmentAmount).ceil();

  int get completedInstallments => payments.length;

  double get progress => totalAmount == 0 ? 1 : paidAmount / totalAmount;

  double get nextPaymentAmount =>
      isFullyPaid ? 0 : installmentAmount.clamp(0, remainingAmount);

  bool get isOverdue =>
      !isFullyPaid && nextDueDate.isBefore(DateTimeHelpers.today);

  int get daysUntilDue =>
      nextDueDate.difference(DateTimeHelpers.today).inDays;

  PaymentPlan copyWith({
    String? id,
    String? personName,
    double? totalAmount,
    double? installmentAmount,
    PaymentFrequency? frequency,
    DateTime? startDate,
    DateTime? nextDueDate,
    List<PaymentRecord>? payments,
    String? note,
    DateTime? createdAt,
  }) {
    return PaymentPlan(
      id: id ?? this.id,
      personName: personName ?? this.personName,
      totalAmount: totalAmount ?? this.totalAmount,
      installmentAmount: installmentAmount ?? this.installmentAmount,
      frequency: frequency ?? this.frequency,
      startDate: startDate ?? this.startDate,
      nextDueDate: nextDueDate ?? this.nextDueDate,
      payments: payments ?? this.payments,
      note: note ?? this.note,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'personName': personName,
        'totalAmount': totalAmount,
        'installmentAmount': installmentAmount,
        'frequency': frequency.toJson(),
        'startDate': startDate.toIso8601String(),
        'nextDueDate': nextDueDate.toIso8601String(),
        'payments': payments.map((payment) => payment.toJson()).toList(),
        'note': note,
        'createdAt': (createdAt ?? DateTime.now()).toIso8601String(),
      };

  factory PaymentPlan.fromJson(Map<String, dynamic> json) {
    return PaymentPlan(
      id: json['id'] as String,
      personName: json['personName'] as String,
      totalAmount: (json['totalAmount'] as num).toDouble(),
      installmentAmount: (json['installmentAmount'] as num).toDouble(),
      frequency: PaymentFrequency.fromJson(
        Map<String, dynamic>.from(json['frequency'] as Map),
      ),
      startDate: DateTime.parse(json['startDate'] as String),
      nextDueDate: DateTime.parse(json['nextDueDate'] as String),
      payments: (json['payments'] as List<dynamic>? ?? [])
          .map(
            (item) => PaymentRecord.fromJson(
              Map<String, dynamic>.from(item as Map),
            ),
          )
          .toList(),
      note: json['note'] as String?,
      createdAt: json['createdAt'] != null
          ? DateTime.parse(json['createdAt'] as String)
          : null,
    );
  }
}
