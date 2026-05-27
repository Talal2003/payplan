import '../models/payment_frequency.dart';

class DateTimeHelpers {
  static DateTime get today {
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day);
  }

  static DateTime dateOnly(DateTime date) =>
      DateTime(date.year, date.month, date.day);

  static DateTime calculateFirstDueDate({
    required DateTime startDate,
    required PaymentFrequency frequency,
  }) {
    final start = dateOnly(startDate);

    switch (frequency.type) {
      case PaymentFrequencyType.weekly:
        var candidate = start;
        while (candidate.weekday != frequency.dayOfWeek) {
          candidate = candidate.add(const Duration(days: 1));
        }
        if (candidate.isBefore(start)) {
          candidate = candidate.add(const Duration(days: 7));
        }
        return candidate;

      case PaymentFrequencyType.monthly:
        final day = frequency.dayOfMonth.clamp(1, 28);
        var candidate = DateTime(start.year, start.month, day);
        if (candidate.isBefore(start)) {
          candidate = DateTime(start.year, start.month + 1, day);
        }
        return candidate;

      case PaymentFrequencyType.customDays:
        return start;
    }
  }

  static DateTime calculateNextDueDate({
    required DateTime currentDueDate,
    required PaymentFrequency frequency,
  }) {
    switch (frequency.type) {
      case PaymentFrequencyType.weekly:
        return currentDueDate.add(const Duration(days: 7));

      case PaymentFrequencyType.monthly:
        final day = frequency.dayOfMonth.clamp(1, 28);
        final nextMonth = DateTime(
          currentDueDate.year,
          currentDueDate.month + 1,
          day,
        );
        return nextMonth;

      case PaymentFrequencyType.customDays:
        return currentDueDate.add(Duration(days: frequency.intervalDays));
    }
  }

  static String formatDate(DateTime date) {
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    return '${months[date.month - 1]} ${date.day}, ${date.year}';
  }

  static String dueDescription(DateTime dueDate) {
    final diff = dueDate.difference(today).inDays;
    if (diff == 0) return 'Due today';
    if (diff == 1) return 'Due tomorrow';
    if (diff == -1) return 'Overdue by 1 day';
    if (diff < 0) return 'Overdue by ${diff.abs()} days';
    return 'Due in $diff days';
  }
}
