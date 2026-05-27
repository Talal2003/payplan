import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

import '../models/payment_plan.dart';
import '../utils/currency_formatter.dart';
import '../utils/date_helpers.dart';

class NotificationService {
  NotificationService._();

  static final NotificationService instance = NotificationService._();

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  bool _initialized = false;

  static const _reminderOffsets = [7, 3, 1, 0];

  Future<void> init() async {
    if (_initialized) return;

    tz.initializeTimeZones();
    tz.setLocalLocation(tz.local);

    const androidSettings =
        AndroidInitializationSettings('@mipmap/ic_launcher');
    const iosSettings = DarwinInitializationSettings(
      requestAlertPermission: false,
      requestBadgePermission: false,
      requestSoundPermission: false,
    );

    await _plugin.initialize(
      const InitializationSettings(
        android: androidSettings,
        iOS: iosSettings,
      ),
    );

    _initialized = true;
  }

  Future<bool> requestPermissions() async {
    final androidPlugin = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    if (androidPlugin != null) {
      await androidPlugin.requestNotificationsPermission();
      await androidPlugin.requestExactAlarmsPermission();
    }

    final iosPlugin = _plugin.resolvePlatformSpecificImplementation<
        IOSFlutterLocalNotificationsPlugin>();
    if (iosPlugin != null) {
      final granted = await iosPlugin.requestPermissions(
        alert: true,
        badge: true,
        sound: true,
      );
      return granted ?? false;
    }

    return true;
  }

  int _notificationId(String planId, int daysBefore) {
    return planId.hashCode ^ daysBefore.hashCode;
  }

  Future<void> schedulePlanReminders(PaymentPlan plan) async {
    if (plan.isFullyPaid) {
      await cancelPlanReminders(plan.id);
      return;
    }

    await cancelPlanReminders(plan.id);

    for (final daysBefore in _reminderOffsets) {
      final scheduledDate = DateTimeHelpers.dateOnly(plan.nextDueDate)
          .subtract(Duration(days: daysBefore))
          .add(const Duration(hours: 9));

      if (scheduledDate.isBefore(DateTime.now())) continue;

      final title = daysBefore == 0
          ? 'Payment due today'
          : 'Payment reminder — $daysBefore day${daysBefore == 1 ? '' : 's'} left';

      final body = daysBefore == 0
          ? 'Pay ${CurrencyFormatter.format(plan.nextPaymentAmount)} to ${plan.personName} today.'
          : '${CurrencyFormatter.format(plan.nextPaymentAmount)} to ${plan.personName} is due on ${DateTimeHelpers.formatDate(plan.nextDueDate)}.';

      await _plugin.zonedSchedule(
        _notificationId(plan.id, daysBefore),
        title,
        body,
        tz.TZDateTime.from(scheduledDate, tz.local),
        const NotificationDetails(
          android: AndroidNotificationDetails(
            'payplan_reminders',
            'Payment Reminders',
            channelDescription:
                'Reminders for upcoming debt payments as due dates approach.',
            importance: Importance.high,
            priority: Priority.high,
          ),
          iOS: DarwinNotificationDetails(),
        ),
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      );
    }
  }

  Future<void> cancelPlanReminders(String planId) async {
    for (final daysBefore in _reminderOffsets) {
      await _plugin.cancel(_notificationId(planId, daysBefore));
    }
  }

  Future<void> rescheduleAll(List<PaymentPlan> plans) async {
    for (final plan in plans) {
      await schedulePlanReminders(plan);
    }
  }
}
