import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/payment_plan.dart';
import '../providers/payment_plan_provider.dart';
import '../theme/app_theme.dart';
import '../utils/currency_formatter.dart';
import '../utils/date_helpers.dart';
import '../utils/plan_dialogs.dart';
import 'add_plan_screen.dart';

class PlanDetailScreen extends StatelessWidget {
  const PlanDetailScreen({super.key, required this.planId});

  final String planId;

  Future<void> _confirmDelete(BuildContext context, PaymentPlan plan) async {
    final deleted = await confirmDeletePlan(context, plan);
    if (deleted && context.mounted) Navigator.pop(context);
  }

  Future<void> _openEdit(BuildContext context) async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => AddPlanScreen(planId: planId),
      ),
    );
  }

  Future<void> _markPaid(BuildContext context, PaymentPlan plan) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Mark as paid?'),
        content: Text(
          'Record a payment of ${CurrencyFormatter.format(plan.nextPaymentAmount)} to ${plan.personName}?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Confirm'),
          ),
        ],
      ),
    );

    if (confirmed == true && context.mounted) {
      await context.read<PaymentPlanProvider>().markPaymentPaid(plan.id);

      if (context.mounted) {
        final updated =
            context.read<PaymentPlanProvider>().getPlanById(plan.id);
        if (updated != null && updated.isFullyPaid) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'All paid! You no longer owe ${plan.personName}.',
              ),
              backgroundColor: AppTheme.accent,
            ),
          );
        } else if (updated != null) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'Payment recorded. ${CurrencyFormatter.format(updated.remainingAmount)} remaining.',
              ),
            ),
          );
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<PaymentPlanProvider>(
      builder: (context, provider, _) {
        final plan = provider.getPlanById(planId);
        if (plan == null) {
          return Scaffold(
            appBar: AppBar(title: const Text('Plan')),
            body: const Center(child: Text('Plan not found')),
          );
        }

        return Scaffold(
          appBar: AppBar(
            title: Text(plan.personName),
            actions: [
              IconButton(
                tooltip: 'Edit',
                onPressed: () => _openEdit(context),
                icon: const Icon(Icons.edit_outlined),
              ),
              IconButton(
                tooltip: 'Delete',
                onPressed: () => _confirmDelete(context, plan),
                icon: const Icon(Icons.delete_outline),
              ),
            ],
          ),
          body: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              _BalanceCard(plan: plan),
              const SizedBox(height: 16),
              _InfoCard(plan: plan),
              const SizedBox(height: 16),
              OutlinedButton.icon(
                onPressed: () => _openEdit(context),
                icon: const Icon(Icons.edit_outlined),
                label: const Text('Edit plan'),
              ),
              if (!plan.isFullyPaid) ...[
                const SizedBox(height: 24),
                FilledButton.icon(
                  onPressed: () => _markPaid(context, plan),
                  icon: const Icon(Icons.check_circle_outline),
                  label: Text(
                    'Mark ${CurrencyFormatter.format(plan.nextPaymentAmount)} as paid',
                  ),
                ),
              ],
              if (plan.payments.isNotEmpty) ...[
                const SizedBox(height: 24),
                Text(
                  'Payment history',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                ),
                const SizedBox(height: 8),
                ...plan.payments.reversed.map(
                  (payment) => Card(
                    child: ListTile(
                      leading: CircleAvatar(
                        backgroundColor:
                            AppTheme.accent.withValues(alpha: 0.15),
                        child: const Icon(Icons.check, color: AppTheme.accent),
                      ),
                      title: Text(CurrencyFormatter.format(payment.amount)),
                      subtitle: Text(
                        DateTimeHelpers.formatDate(payment.paidAt),
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}

class _BalanceCard extends StatelessWidget {
  const _BalanceCard({required this.plan});

  final PaymentPlan plan;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: plan.isFullyPaid
              ? [AppTheme.accent, AppTheme.primaryLight]
              : [AppTheme.primary, AppTheme.primaryLight],
        ),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            plan.isFullyPaid ? 'Fully paid' : 'Remaining balance',
            style: TextStyle(color: Colors.white.withValues(alpha: 0.85)),
          ),
          const SizedBox(height: 4),
          Text(
            CurrencyFormatter.format(plan.remainingAmount),
            style: const TextStyle(
              color: Colors.white,
              fontSize: 36,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 16),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: plan.progress.clamp(0, 1),
              minHeight: 10,
              backgroundColor: Colors.white.withValues(alpha: 0.25),
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            '${plan.completedInstallments} of ${plan.totalInstallments} payments made',
            style: TextStyle(color: Colors.white.withValues(alpha: 0.9)),
          ),
        ],
      ),
    );
  }
}

class _InfoCard extends StatelessWidget {
  const _InfoCard({required this.plan});

  final PaymentPlan plan;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            _InfoRow(
              label: 'Total owed',
              value: CurrencyFormatter.format(plan.totalAmount),
            ),
            _InfoRow(
              label: 'Installment',
              value: CurrencyFormatter.format(plan.installmentAmount),
            ),
            _InfoRow(label: 'Frequency', value: plan.frequency.label),
            if (!plan.isFullyPaid)
              _InfoRow(
                label: 'Next due date',
                value: DateTimeHelpers.formatDate(plan.nextDueDate),
                valueColor: plan.isOverdue ? AppTheme.danger : null,
              ),
            if (!plan.isFullyPaid)
              _InfoRow(
                label: 'Status',
                value: DateTimeHelpers.dueDescription(plan.nextDueDate),
                valueColor: plan.isOverdue ? AppTheme.danger : AppTheme.warning,
              ),
            if (plan.note != null)
              _InfoRow(label: 'Note', value: plan.note!),
          ],
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({
    required this.label,
    required this.value,
    this.valueColor,
  });

  final String label;
  final String value;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 2,
            child: Text(
              label,
              style: TextStyle(color: Colors.grey.shade600),
            ),
          ),
          Expanded(
            flex: 3,
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: TextStyle(
                fontWeight: FontWeight.w600,
                color: valueColor,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
