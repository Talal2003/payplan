import 'package:flutter_test/flutter_test.dart';
import 'package:payplan/utils/currency_formatter.dart';
import 'package:payplan/utils/date_helpers.dart';
import 'package:payplan/models/payment_frequency.dart';

void main() {
  test('currency formatter shows dollar amounts', () {
    expect(CurrencyFormatter.format(1000), r'$1,000.00');
    expect(CurrencyFormatter.format(200), r'$200.00');
  });

  test('monthly first due date lands on selected day', () {
    final dueDate = DateTimeHelpers.calculateFirstDueDate(
      startDate: DateTime(2026, 1, 15),
      frequency: const PaymentFrequency(
        type: PaymentFrequencyType.monthly,
        dayOfMonth: 1,
      ),
    );

    expect(dueDate, DateTime(2026, 2, 1));
  });

  test('next due date advances monthly schedule', () {
    final nextDue = DateTimeHelpers.calculateNextDueDate(
      currentDueDate: DateTime(2026, 2, 1),
      frequency: const PaymentFrequency(
        type: PaymentFrequencyType.monthly,
        dayOfMonth: 1,
      ),
    );

    expect(nextDue, DateTime(2026, 3, 1));
  });
}
