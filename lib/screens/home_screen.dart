import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/payment_plan.dart';
import '../providers/payment_plan_provider.dart';
import '../theme/app_theme.dart';
import '../utils/plan_dialogs.dart';
import '../widgets/plan_card.dart';
import '../widgets/summary_header.dart';
import 'add_plan_screen.dart';
import 'plan_detail_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  void _openDetail(BuildContext context, PaymentPlan plan) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => PlanDetailScreen(planId: plan.id),
      ),
    );
  }

  void _openEdit(BuildContext context, PaymentPlan plan) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => AddPlanScreen(planId: plan.id),
      ),
    );
  }

  Future<void> _deletePlan(BuildContext context, PaymentPlan plan) async {
    await confirmDeletePlan(context, plan);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('PayPlan'),
        actions: [
          IconButton(
            tooltip: 'Refresh',
            onPressed: () =>
                context.read<PaymentPlanProvider>().loadPlans(),
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () async {
          await Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => const AddPlanScreen()),
          );
        },
        icon: const Icon(Icons.add),
        label: const Text('Add'),
      ),
      body: Consumer<PaymentPlanProvider>(
        builder: (context, provider, _) {
          if (provider.isLoading) {
            return const Center(child: CircularProgressIndicator());
          }

          final activePlans = provider.activePlans;
          final completedPlans = provider.completedPlans;
          final totalOwed = activePlans.fold<double>(
            0,
            (sum, plan) => sum + plan.remainingAmount,
          );
          final dueSoonCount = activePlans
                  .where((plan) => plan.daysUntilDue <= 3 && !plan.isOverdue)
                  .length +
              activePlans.where((plan) => plan.isOverdue).length;

          if (provider.plans.isEmpty) {
            return _EmptyState(
              onAdd: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const AddPlanScreen()),
              ),
            );
          }

          return ListView(
            padding: const EdgeInsets.only(bottom: 88),
            children: [
              SummaryHeader(
                totalOwed: totalOwed,
                activeCount: activePlans.length,
                dueSoonCount: dueSoonCount,
              ),
              if (activePlans.isNotEmpty) ...[
                _SectionTitle(title: 'Active (${activePlans.length})'),
                ...activePlans.map(
                  (plan) => _PlanListTile(
                    plan: plan,
                    onTap: () => _openDetail(context, plan),
                    onEdit: () => _openEdit(context, plan),
                    onDelete: () => _deletePlan(context, plan),
                  ),
                ),
              ],
              if (completedPlans.isNotEmpty) ...[
                _SectionTitle(title: 'Completed (${completedPlans.length})'),
                ...completedPlans.map(
                  (plan) => _PlanListTile(
                    plan: plan,
                    onTap: () => _openDetail(context, plan),
                    onEdit: () => _openEdit(context, plan),
                    onDelete: () => _deletePlan(context, plan),
                  ),
                ),
              ],
            ],
          );
        },
      ),
    );
  }
}

class _PlanListTile extends StatelessWidget {
  const _PlanListTile({
    required this.plan,
    required this.onTap,
    required this.onEdit,
    required this.onDelete,
  });

  final PaymentPlan plan;
  final VoidCallback onTap;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Dismissible(
        key: ValueKey(plan.id),
        direction: DismissDirection.endToStart,
        background: Container(
          alignment: Alignment.centerRight,
          padding: const EdgeInsets.only(right: 20),
          margin: const EdgeInsets.only(bottom: 12),
          decoration: BoxDecoration(
            color: AppTheme.danger,
            borderRadius: BorderRadius.circular(16),
          ),
          child: const Icon(Icons.delete_outline, color: Colors.white),
        ),
        confirmDismiss: (_) async {
          return confirmDeletePlan(context, plan);
        },
        child: PlanCard(
          plan: plan,
          onTap: onTap,
          onEdit: onEdit,
          onDelete: onDelete,
        ),
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      child: Text(
        title,
        style: Theme.of(context).textTheme.titleSmall?.copyWith(
              color: Colors.grey.shade700,
              fontWeight: FontWeight.w600,
            ),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({required this.onAdd});

  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.account_balance_wallet_outlined,
              size: 72,
              color: Colors.grey.shade400,
            ),
            const SizedBox(height: 16),
            Text(
              'No payment plans yet',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 8),
            Text(
              'Track who you owe, how much to pay, and when it\'s due.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.grey.shade600),
            ),
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed: onAdd,
              icon: const Icon(Icons.add),
              label: const Text('Add your first plan'),
            ),
          ],
        ),
      ),
    );
  }
}
