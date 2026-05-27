import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';

import '../models/payment_frequency.dart';
import '../models/payment_plan.dart';
import '../models/payment_record.dart';
import '../services/notification_service.dart';
import '../services/storage_service.dart';
import '../utils/date_helpers.dart';

class PaymentPlanProvider extends ChangeNotifier {
  PaymentPlanProvider({
    required this._storageService,
    required this._notificationService,
  });

  final StorageService _storageService;
  final NotificationService _notificationService;
  final _uuid = const Uuid();

  List<PaymentPlan> _plans = [];
  bool _isLoading = true;

  List<PaymentPlan> get plans => List.unmodifiable(_plans);
  bool get isLoading => _isLoading;

  List<PaymentPlan> get activePlans =>
      _plans.where((plan) => !plan.isFullyPaid).toList();

  List<PaymentPlan> get completedPlans =>
      _plans.where((plan) => plan.isFullyPaid).toList();

  Future<void> loadPlans() async {
    _isLoading = true;
    notifyListeners();

    _plans = _storageService.loadPlans();
    await _notificationService.rescheduleAll(_plans);

    _isLoading = false;
    notifyListeners();
  }

  Future<void> addPlan({
    required String personName,
    required double totalAmount,
    required double installmentAmount,
    required PaymentFrequency frequency,
    required DateTime startDate,
    String? note,
  }) async {
    final firstDueDate = DateTimeHelpers.calculateFirstDueDate(
      startDate: startDate,
      frequency: frequency,
    );

    final plan = PaymentPlan(
      id: _uuid.v4(),
      personName: personName.trim(),
      totalAmount: totalAmount,
      installmentAmount: installmentAmount,
      frequency: frequency,
      startDate: DateTimeHelpers.dateOnly(startDate),
      nextDueDate: firstDueDate,
      payments: const [],
      note: note?.trim().isEmpty == true ? null : note?.trim(),
      createdAt: DateTime.now(),
    );

    await _storageService.savePlan(plan);
    await _notificationService.schedulePlanReminders(plan);
    _plans = _storageService.loadPlans();
    notifyListeners();
  }

  Future<void> updatePlan(PaymentPlan updatedPlan) async {
    await _storageService.savePlan(updatedPlan);
    await _notificationService.schedulePlanReminders(updatedPlan);
    _plans = _storageService.loadPlans();
    notifyListeners();
  }

  /// Returns an error message if validation fails, otherwise null on success.
  Future<String?> editPlan({
    required String planId,
    required String personName,
    required double totalAmount,
    required double installmentAmount,
    required PaymentFrequency frequency,
    required DateTime startDate,
    required DateTime nextDueDate,
    String? note,
  }) async {
    final plan = getPlanById(planId);
    if (plan == null) return 'Plan not found';

    if (totalAmount < plan.paidAmount - 0.001) {
      return 'Total cannot be less than ${plan.paidAmount.toStringAsFixed(2)} already paid';
    }

    final updatedPlan = plan.copyWith(
      personName: personName.trim(),
      totalAmount: totalAmount,
      installmentAmount: installmentAmount,
      frequency: frequency,
      startDate: DateTimeHelpers.dateOnly(startDate),
      nextDueDate: plan.isFullyPaid
          ? plan.nextDueDate
          : DateTimeHelpers.dateOnly(nextDueDate),
      note: note?.trim().isEmpty == true ? null : note?.trim(),
    );

    await updatePlan(updatedPlan);
    return null;
  }

  Future<void> markPaymentPaid(String planId) async {
    final index = _plans.indexWhere((plan) => plan.id == planId);
    if (index == -1) return;

    final plan = _plans[index];
    if (plan.isFullyPaid) return;

    final paymentAmount = plan.nextPaymentAmount;
    final payment = PaymentRecord(
      id: _uuid.v4(),
      amount: paymentAmount,
      paidAt: DateTime.now(),
    );

    final updatedPayments = [...plan.payments, payment];
    final remaining = plan.totalAmount -
        updatedPayments.fold<double>(0, (sum, item) => sum + item.amount);

    final nextDueDate = remaining <= 0.001
        ? plan.nextDueDate
        : DateTimeHelpers.calculateNextDueDate(
            currentDueDate: plan.nextDueDate,
            frequency: plan.frequency,
          );

    final updatedPlan = plan.copyWith(
      payments: updatedPayments,
      nextDueDate: nextDueDate,
    );

    await _storageService.savePlan(updatedPlan);
    await _notificationService.schedulePlanReminders(updatedPlan);
    _plans = _storageService.loadPlans();
    notifyListeners();
  }

  Future<void> deletePlan(String planId) async {
    await _notificationService.cancelPlanReminders(planId);
    await _storageService.deletePlan(planId);
    _plans = _storageService.loadPlans();
    notifyListeners();
  }

  PaymentPlan? getPlanById(String id) {
    try {
      return _plans.firstWhere((plan) => plan.id == id);
    } catch (_) {
      return null;
    }
  }
}
