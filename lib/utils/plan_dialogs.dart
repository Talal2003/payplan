import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/payment_plan.dart';
import '../providers/payment_plan_provider.dart';
import '../theme/app_theme.dart';

Future<bool> confirmDeletePlan(BuildContext context, PaymentPlan plan) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('Delete plan?'),
      content: Text(
        'Remove the payment plan for ${plan.personName}? This cannot be undone.',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: const Text('Cancel'),
        ),
        FilledButton(
          style: FilledButton.styleFrom(backgroundColor: AppTheme.danger),
          onPressed: () => Navigator.pop(context, true),
          child: const Text('Delete'),
        ),
      ],
    ),
  );

  if (confirmed == true && context.mounted) {
    await context.read<PaymentPlanProvider>().deletePlan(plan.id);
    return true;
  }
  return false;
}
