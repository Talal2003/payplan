import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../models/payment_frequency.dart';
import '../models/payment_plan.dart';
import '../providers/payment_plan_provider.dart';
import '../theme/app_theme.dart';
import '../utils/currency_formatter.dart';
import '../utils/date_helpers.dart';

class AddPlanScreen extends StatefulWidget {
  const AddPlanScreen({super.key, this.planId});

  /// When set, the form opens in edit mode for an existing plan.
  final String? planId;

  bool get isEditing => planId != null;

  @override
  State<AddPlanScreen> createState() => _AddPlanScreenState();
}

class _AddPlanScreenState extends State<AddPlanScreen> {
  final _formKey = GlobalKey<FormState>();
  final _personController = TextEditingController();
  final _totalController = TextEditingController();
  final _installmentController = TextEditingController();
  final _intervalController = TextEditingController(text: '30');
  final _noteController = TextEditingController();

  PaymentFrequencyType _frequencyType = PaymentFrequencyType.monthly;
  int _dayOfMonth = 1;
  int _dayOfWeek = DateTime.monday;
  DateTime _startDate = DateTimeHelpers.today;
  DateTime? _nextDueDate;
  bool _isSaving = false;
  bool _initialized = false;

  @override
  void initState() {
    super.initState();
    if (widget.isEditing) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _loadExistingPlan());
    } else {
      _initialized = true;
    }
  }

  void _loadExistingPlan() {
    final plan =
        context.read<PaymentPlanProvider>().getPlanById(widget.planId!);
    if (plan == null) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Plan not found')),
        );
        Navigator.of(context).pop();
      }
      return;
    }

    setState(() {
      _personController.text = plan.personName;
      _totalController.text = plan.totalAmount.toStringAsFixed(2);
      _installmentController.text = plan.installmentAmount.toStringAsFixed(2);
      _noteController.text = plan.note ?? '';
      _frequencyType = plan.frequency.type;
      _dayOfMonth = plan.frequency.dayOfMonth;
      _dayOfWeek = plan.frequency.dayOfWeek;
      _intervalController.text = plan.frequency.intervalDays.toString();
      _startDate = plan.startDate;
      _nextDueDate = plan.nextDueDate;
      _initialized = true;
    });
  }

  @override
  void dispose() {
    _personController.dispose();
    _totalController.dispose();
    _installmentController.dispose();
    _intervalController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  int? _estimatedPayments(double total, double installment) {
    if (total <= 0 || installment <= 0) return null;
    return (total / installment).ceil();
  }

  DateTime? _firstDuePreview(PaymentFrequency frequency) {
    return DateTimeHelpers.calculateFirstDueDate(
      startDate: _startDate,
      frequency: frequency,
    );
  }

  PaymentFrequency get _frequency => PaymentFrequency(
        type: _frequencyType,
        dayOfMonth: _dayOfMonth,
        dayOfWeek: _dayOfWeek,
        intervalDays: int.tryParse(_intervalController.text) ?? 30,
      );

  Future<void> _pickStartDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _startDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    if (picked != null) {
      setState(() => _startDate = DateTimeHelpers.dateOnly(picked));
    }
  }

  Future<void> _pickNextDueDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _nextDueDate ?? DateTimeHelpers.today,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    if (picked != null) {
      setState(() => _nextDueDate = DateTimeHelpers.dateOnly(picked));
    }
  }

  PaymentPlan? get _editingPlan {
    if (!widget.isEditing) return null;
    return context.read<PaymentPlanProvider>().getPlanById(widget.planId!);
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSaving = true);

    final provider = context.read<PaymentPlanProvider>();
    final total = double.parse(_totalController.text);
    final installment = double.parse(_installmentController.text);

    if (widget.isEditing) {
      final nextDue = _nextDueDate ??
          DateTimeHelpers.calculateFirstDueDate(
            startDate: _startDate,
            frequency: _frequency,
          );

      final error = await provider.editPlan(
        planId: widget.planId!,
        personName: _personController.text,
        totalAmount: total,
        installmentAmount: installment,
        frequency: _frequency,
        startDate: _startDate,
        nextDueDate: nextDue,
        note: _noteController.text,
      );

      if (!mounted) return;

      if (error != null) {
        setState(() => _isSaving = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(error)),
        );
        return;
      }
    } else {
      await provider.addPlan(
        personName: _personController.text,
        totalAmount: total,
        installmentAmount: installment,
        frequency: _frequency,
        startDate: _startDate,
        note: _noteController.text,
      );
    }

    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final total = double.tryParse(_totalController.text) ?? 0;
    final installment = double.tryParse(_installmentController.text) ?? 0;
    final payments = _estimatedPayments(total, installment);
    final firstDue = _firstDuePreview(_frequency);
    final editingPlan = _editingPlan;
    final showNextDue = widget.isEditing && editingPlan != null && !editingPlan.isFullyPaid;

    if (!_initialized) {
      return Scaffold(
        appBar: AppBar(
          title: Text(widget.isEditing ? 'Edit Payment Plan' : 'Add Payment Plan'),
        ),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.isEditing ? 'Edit Payment Plan' : 'Add Payment Plan'),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextFormField(
              controller: _personController,
              decoration: const InputDecoration(
                labelText: 'Person / Lender name',
                prefixIcon: Icon(Icons.person_outline),
              ),
              textCapitalization: TextCapitalization.words,
              validator: (value) =>
                  value == null || value.trim().isEmpty ? 'Required' : null,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _totalController,
              decoration: const InputDecoration(
                labelText: 'Total amount owed',
                prefixIcon: Icon(Icons.attach_money),
              ),
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d{0,2}')),
              ],
              validator: (value) {
                final amount = double.tryParse(value ?? '');
                if (amount == null || amount <= 0) {
                  return 'Enter a valid amount';
                }
                final paid = editingPlan?.paidAmount;
                if (paid != null && amount < paid - 0.001) {
                  return 'Cannot be less than ${CurrencyFormatter.format(paid)} already paid';
                }
                return null;
              },
              onChanged: (_) => setState(() {}),
            ),
            if (editingPlan != null && editingPlan.payments.isNotEmpty) ...[
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.blue.shade50,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  '${editingPlan.payments.length} payment(s) recorded — '
                  '${CurrencyFormatter.format(editingPlan.paidAmount)} paid so far.',
                  style: TextStyle(color: Colors.blue.shade900, fontSize: 13),
                ),
              ),
            ],
            const SizedBox(height: 16),
            TextFormField(
              controller: _installmentController,
              decoration: const InputDecoration(
                labelText: 'Payment amount per installment',
                prefixIcon: Icon(Icons.payments_outlined),
              ),
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d{0,2}')),
              ],
              validator: (value) {
                final amount = double.tryParse(value ?? '');
                if (amount == null || amount <= 0) {
                  return 'Enter a valid amount';
                }
                final totalAmount = double.tryParse(_totalController.text);
                if (totalAmount != null && amount > totalAmount) {
                  return 'Cannot exceed total owed';
                }
                return null;
              },
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: 20),
            Text(
              'Payment frequency',
              style: Theme.of(context).textTheme.titleSmall,
            ),
            const SizedBox(height: 8),
            SegmentedButton<PaymentFrequencyType>(
              segments: const [
                ButtonSegment(
                  value: PaymentFrequencyType.monthly,
                  label: Text('Monthly'),
                  icon: Icon(Icons.calendar_month),
                ),
                ButtonSegment(
                  value: PaymentFrequencyType.weekly,
                  label: Text('Weekly'),
                  icon: Icon(Icons.date_range),
                ),
                ButtonSegment(
                  value: PaymentFrequencyType.customDays,
                  label: Text('Custom'),
                  icon: Icon(Icons.timer_outlined),
                ),
              ],
              selected: {_frequencyType},
              onSelectionChanged: (selection) {
                setState(() => _frequencyType = selection.first);
              },
            ),
            const SizedBox(height: 16),
            if (_frequencyType == PaymentFrequencyType.monthly)
              DropdownButtonFormField<int>(
                initialValue: _dayOfMonth,
                decoration: const InputDecoration(
                  labelText: 'Day of month',
                  prefixIcon: Icon(Icons.event),
                ),
                items: List.generate(
                  28,
                  (index) => DropdownMenuItem(
                    value: index + 1,
                    child: Text('${index + 1}'),
                  ),
                ),
                onChanged: (value) {
                  if (value != null) setState(() => _dayOfMonth = value);
                },
              ),
            if (_frequencyType == PaymentFrequencyType.weekly)
              DropdownButtonFormField<int>(
                initialValue: _dayOfWeek,
                decoration: const InputDecoration(
                  labelText: 'Day of week',
                  prefixIcon: Icon(Icons.today),
                ),
                items: const [
                  DropdownMenuItem(value: DateTime.monday, child: Text('Monday')),
                  DropdownMenuItem(value: DateTime.tuesday, child: Text('Tuesday')),
                  DropdownMenuItem(
                    value: DateTime.wednesday,
                    child: Text('Wednesday'),
                  ),
                  DropdownMenuItem(
                    value: DateTime.thursday,
                    child: Text('Thursday'),
                  ),
                  DropdownMenuItem(value: DateTime.friday, child: Text('Friday')),
                  DropdownMenuItem(
                    value: DateTime.saturday,
                    child: Text('Saturday'),
                  ),
                  DropdownMenuItem(value: DateTime.sunday, child: Text('Sunday')),
                ],
                onChanged: (value) {
                  if (value != null) setState(() => _dayOfWeek = value);
                },
              ),
            if (_frequencyType == PaymentFrequencyType.customDays)
              TextFormField(
                controller: _intervalController,
                decoration: const InputDecoration(
                  labelText: 'Repeat every (days)',
                  prefixIcon: Icon(Icons.repeat),
                ),
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                validator: (value) {
                  final days = int.tryParse(value ?? '');
                  if (days == null || days < 1) {
                    return 'Enter at least 1 day';
                  }
                  return null;
                },
                onChanged: (_) => setState(() {}),
              ),
            const SizedBox(height: 16),
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Start date'),
              subtitle: Text(DateTimeHelpers.formatDate(_startDate)),
              trailing: const Icon(Icons.calendar_today),
              onTap: _pickStartDate,
            ),
            if (showNextDue) ...[
              const SizedBox(height: 8),
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Next due date'),
                subtitle: Text(
                  DateTimeHelpers.formatDate(
                    _nextDueDate ?? editingPlan.nextDueDate,
                  ),
                ),
                trailing: const Icon(Icons.event_available),
                onTap: _pickNextDueDate,
              ),
            ],
            const SizedBox(height: 8),
            TextFormField(
              controller: _noteController,
              decoration: const InputDecoration(
                labelText: 'Note (optional)',
                prefixIcon: Icon(Icons.notes),
              ),
              maxLines: 2,
            ),
            if (payments != null && firstDue != null) ...[
              const SizedBox(height: 20),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppTheme.accent.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Plan preview',
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '$payments payments of ${CurrencyFormatter.format(installment)}',
                    ),
                    Text(_frequency.label),
                    Text(
                      'First due: ${DateTimeHelpers.formatDate(firstDue)}',
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 24),
            FilledButton(
              onPressed: _isSaving ? null : _save,
              child: _isSaving
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Text(widget.isEditing ? 'Save Changes' : 'Save Plan'),
            ),
          ],
        ),
      ),
    );
  }
}
