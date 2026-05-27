enum PaymentFrequencyType {
  weekly,
  monthly,
  customDays,
}

class PaymentFrequency {
  const PaymentFrequency({
    required this.type,
    this.dayOfMonth = 1,
    this.dayOfWeek = DateTime.monday,
    this.intervalDays = 30,
  });

  final PaymentFrequencyType type;
  final int dayOfMonth;
  final int dayOfWeek;
  final int intervalDays;

  String get label {
    switch (type) {
      case PaymentFrequencyType.weekly:
        const days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
        return 'Weekly on ${days[dayOfWeek - 1]}';
      case PaymentFrequencyType.monthly:
        return 'Monthly on the ${_ordinal(dayOfMonth)}';
      case PaymentFrequencyType.customDays:
        return 'Every $intervalDays days';
    }
  }

  Map<String, dynamic> toJson() => {
        'type': type.name,
        'dayOfMonth': dayOfMonth,
        'dayOfWeek': dayOfWeek,
        'intervalDays': intervalDays,
      };

  factory PaymentFrequency.fromJson(Map<String, dynamic> json) {
    return PaymentFrequency(
      type: PaymentFrequencyType.values.firstWhere(
        (value) => value.name == json['type'],
        orElse: () => PaymentFrequencyType.monthly,
      ),
      dayOfMonth: json['dayOfMonth'] as int? ?? 1,
      dayOfWeek: json['dayOfWeek'] as int? ?? DateTime.monday,
      intervalDays: json['intervalDays'] as int? ?? 30,
    );
  }

  static String _ordinal(int day) {
    if (day >= 11 && day <= 13) return '${day}th';
    switch (day % 10) {
      case 1:
        return '${day}st';
      case 2:
        return '${day}nd';
      case 3:
        return '${day}rd';
      default:
        return '${day}th';
    }
  }
}
