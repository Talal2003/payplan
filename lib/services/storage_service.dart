import 'dart:convert';

import 'package:hive_flutter/hive_flutter.dart';

import '../models/payment_plan.dart';

class StorageService {
  static const _boxName = 'payment_plans';

  Future<void> init() async {
    await Hive.initFlutter();
    await Hive.openBox<String>(_boxName);
  }

  Box<String> get _box => Hive.box<String>(_boxName);

  List<PaymentPlan> loadPlans() {
    return _box.values
        .map((json) => PaymentPlan.fromJson(jsonDecode(json) as Map<String, dynamic>))
        .toList()
      ..sort((a, b) {
        if (a.isFullyPaid != b.isFullyPaid) {
          return a.isFullyPaid ? 1 : -1;
        }
        return a.nextDueDate.compareTo(b.nextDueDate);
      });
  }

  Future<void> savePlan(PaymentPlan plan) async {
    await _box.put(plan.id, jsonEncode(plan.toJson()));
  }

  Future<void> deletePlan(String id) async {
    await _box.delete(id);
  }

  Future<void> saveAllPlans(List<PaymentPlan> plans) async {
    await _box.clear();
    for (final plan in plans) {
      await savePlan(plan);
    }
  }
}
