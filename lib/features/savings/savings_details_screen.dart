import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/formatting/currency_formatter.dart';
import '../../core/formatting/date_formatter.dart';
import '../../core/providers/database_provider.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_typography.dart';
import '../../data/assets/recurring_deposit_service.dart';
import '../../core/widgets/fin_card.dart';
import '../../database/app_database.dart';
import '../../database/precision/financial_precision.dart';
import '../../data/assets/money_back_plan.dart';
import '../insurance/insurance_form.dart';
import '../insurance/money_back_fields.dart';
import 'savings_form.dart';
import '../../core/widgets/entry_ledger.dart';
import 'savings_plan_dialog.dart';

const _depositType = 'investment_purchase';
const _interestType = 'interest_received';
const _bonusType = 'bonus_received';
const _moneyBackEntry = 'money_back_received';

String _entryLabel(String type, {bool insurance = false}) => switch (type) {
      _depositType => insurance ? 'Premium paid' : 'Deposit',
      _bonusType => 'Bonus received',
      _moneyBackEntry => 'Money back received',
      'voluntary_deposit' => 'Deposit', // older entries; one deposit type now
      _interestType => 'Interest credited',
      _ => type,
    };

/// A PPF / SSS account or an insurance policy: balance, every deposit (premium),
/// interest and bonus entry (all editable and deletable), and the recurring plan.
class SavingsDetailsScreen extends ConsumerWidget {
  final int itemId;
  const SavingsDetailsScreen({super.key, required this.itemId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final item = ref.watch(financialItemByIdProvider(itemId)).value;
    if (item == null) {
      return Scaffold(appBar: AppBar(), body: const SizedBox.shrink());
    }
    final entries = (ref
                .watch(transactionsByItemProvider(
                    (profileId: item.profileId, itemId: item.id)))
                .value ??
            const <Transaction>[])
        .toList()
      ..sort((a, b) {
        final d = b.transactionDate.compareTo(a.transactionDate);
        return d != 0 ? d : b.id.compareTo(a.id);
      });
    final plans = (ref
                .watch(schedulesByItemProvider(
                    (profileId: item.profileId, itemId: item.id)))
                .value ??
            const <RecurringTransaction>[])
        .where((s) => s.recurringType == savingsDepositType)
        .toList()
      ..sort((a, b) => b.startDate.compareTo(a.startDate));
    final insurance = item.subType == 'insurance';
    final term = insurance && item.interestRateType == 'term';
    final premiums = entries
        .where((t) => t.transactionType == _depositType)
        .fold<int>(0, (s, t) => s + t.amountPaise);
    final interest = entries
        .where((t) => t.transactionType == _interestType)
        .fold<int>(0, (s, t) => s + t.amountPaise);
    final bonus = entries
        .where((t) => t.transactionType == _bonusType)
        .fold<int>(0, (s, t) => s + t.amountPaise);
    final moneyBack = entries
        .where((t) => t.transactionType == _moneyBackEntry)
        .fold<int>(0, (s, t) => s + t.amountPaise);
    final moneyPlans = (ref
                .watch(schedulesByItemProvider(
                    (profileId: item.profileId, itemId: item.id)))
                .value ??
            const <RecurringTransaction>[])
        .where((s) => s.recurringType == moneyBackType)
        .toList()
      ..sort((a, b) => b.startDate.compareTo(a.startDate));

    return Scaffold(
      appBar: AppBar(
        title: Text(item.name),
        actions: [
          PopupMenuButton<String>(
            onSelected: (v) => v == 'edit'
                ? (insurance
                    ? InsuranceFormScreen.show(context, item: item)
                    : SavingsFormScreen.show(context,
                        subType: item.subType, item: item))
                : _deleteAccount(context, ref, item),
            itemBuilder: (_) => [
              PopupMenuItem(
                  value: 'edit',
                  child: Text(insurance ? 'Edit policy' : 'Edit account')),
              PopupMenuItem(
                  value: 'delete',
                  child: Text(insurance ? 'Delete policy' : 'Delete account')),
            ],
          ),
        ],
      ),
      body: ListView(
        padding: AppSpacing.scrollPadding(context),
        children: [
          FinCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (term)
                  const Padding(
                    padding: EdgeInsets.only(bottom: 6),
                    child: Chip(
                        label: Text('Term insurance'),
                        visualDensity: VisualDensity.compact),
                  ),
                Text(
                    term
                        ? 'Premiums paid'
                        : insurance
                            ? 'Premiums paid + bonus'
                            : 'Balance',
                    style: AppTypography.labelSmall),
                const SizedBox(height: 4),
                Text(
                    CurrencyFormatter.formatPaise(
                        term ? premiums : item.currentValuationPaise),
                    style: AppTypography.headlineMedium.copyWith(
                        color: AppColors.asset, fontWeight: FontWeight.bold)),
                const SizedBox(height: AppSpacing.sm),
                if (!term)
                  _row(insurance ? 'Premiums paid' : 'Deposited',
                      CurrencyFormatter.formatPaise(item.initialValuePaise)),
                if (term)
                  _row('Counted in net worth', 'No (cover only)')
                else if (insurance) ...[
                  _row('Bonus received so far',
                      CurrencyFormatter.formatPaise(bonus)),
                  _row('Money back received so far',
                      CurrencyFormatter.formatPaise(moneyBack)),
                ],
                if (insurance) ...[
                  if (item.externalCode != null)
                    _row('Policy number', item.externalCode!),
                ],
                if (!term)
                  _row('Interest credited so far',
                      CurrencyFormatter.formatPaise(interest)),
                if (item.bankName != null) _row('Bank', item.bankName!),
                if (item.startDate != null)
                  _row(insurance ? 'Started' : 'Opened',
                      DateFormatter.formatDate(item.startDate!)),
                if (item.maturityDate != null)
                  _row(insurance ? 'Valid until' : 'Matures',
                      DateFormatter.formatDate(item.maturityDate!)),
                if (item.notes != null && item.notes!.isNotEmpty)
                  _row('Notes', item.notes!),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              FilledButton.icon(
                icon: const Icon(Icons.add_rounded),
                label: Text(item.subType == 'bond'
                    ? 'Buy more'
                    : insurance
                        ? 'Premium'
                        : 'Deposit'),
                onPressed: () => _add(context, ref, item, _depositType),
              ),
              OutlinedButton.icon(
                icon: const Icon(Icons.add_rounded),
                label: const Text('Interest'),
                onPressed: () => _add(context, ref, item, _interestType),
              ),
              if (insurance)
                OutlinedButton.icon(
                  icon: const Icon(Icons.add_rounded),
                  label: const Text('Bonus'),
                  onPressed: () => _add(context, ref, item, _bonusType),
                ),
              if (insurance)
                OutlinedButton.icon(
                  icon: const Icon(Icons.add_rounded),
                  label: const Text('Money back'),
                  onPressed: () => _add(context, ref, item, _moneyBackEntry),
                ),
            ],
          ),
          if (item.subType != 'bond') ...[
            const SizedBox(height: AppSpacing.md),
            Row(
              children: [
                Expanded(
                    child: Text(
                        insurance ? 'Premium plans' : 'Monthly deductions',
                        style: AppTypography.titleMedium)),
                TextButton.icon(
                  icon: const Icon(Icons.add_rounded, size: 18),
                  label: const Text('Add plan'),
                  onPressed: () => _addPlan(context, ref, item),
                ),
              ],
            ),
            if (plans.isEmpty)
              Text(insurance
                  ? 'None. Add a plan to add premiums automatically.'
                  : 'None. Add a plan to deposit automatically every month.')
            else
              for (final p in plans)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(planSummary(p.amountPaise, p.startDate, p.endDate,
                      frequency: p.frequency,
                      installments: int.tryParse(
                          (p.notes ?? '').replaceAll(' installments', '')))),
                  subtitle: Text(switch (p.status) {
                    'active' => 'Running',
                    'completed' => 'Completed',
                    _ => 'Stopped',
                  }),
                  trailing: p.status == 'active'
                      ? TextButton(
                          onPressed: () => _stopPlan(context, ref, p),
                          child: const Text('Stop'))
                      : null,
                ),
          ],
          if (insurance) ...[
            const SizedBox(height: AppSpacing.md),
            Row(
              children: [
                const Expanded(
                    child: Text('Money back plans',
                        style: AppTypography.titleMedium)),
                TextButton.icon(
                  icon: const Icon(Icons.add_rounded, size: 18),
                  label: const Text('Add plan'),
                  onPressed: () => _addMoneyBackPlan(context, ref, item),
                ),
              ],
            ),
            if (moneyPlans.isEmpty)
              const Text(
                  'None. Add a plan if this policy pays money back, and it is added automatically.')
            else
              for (final p in moneyPlans)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text('${CurrencyFormatter.formatPaise(p.amountPaise)} '
                      '${moneyBackEvery(p.frequency)} '
                      'from ${DateFormatter.formatDate(p.startDate)}'
                      '${p.endDate == null ? '' : ' to ${DateFormatter.formatDate(p.endDate!)}'}'),
                  subtitle: Text(switch (p.status) {
                    'active' => 'Running',
                    'completed' => 'Completed',
                    _ => 'Stopped',
                  }),
                  trailing: p.status == 'active'
                      ? TextButton(
                          onPressed: () => _stopPlan(context, ref, p),
                          child: const Text('Stop'))
                      : null,
                ),
          ],
          const SizedBox(height: AppSpacing.md),
          EntryLedger(
            title: 'History',
            investedLabel: item.subType == 'bond'
                ? 'Invested'
                : insurance
                    ? 'Premiums'
                    : 'Deposits',
            entries: [
              for (final t in entries)
                LedgerEntry(
                  date: t.transactionDate,
                  interest: t.transactionType == _interestType ||
                      t.transactionType == _bonusType ||
                      t.transactionType == _moneyBackEntry,
                  title: _entryLabel(t.transactionType, insurance: insurance),
                  note: t.notes,
                  amountPaise: t.amountPaise,
                  menu: PopupMenuButton<String>(
                    icon: const Icon(Icons.more_vert_rounded, size: 18),
                    padding: EdgeInsets.zero,
                    onSelected: (a) => a == 'edit'
                        ? _edit(context, ref, t, insurance: insurance)
                        : _deleteEntry(context, ref, t),
                    itemBuilder: (_) => const [
                      PopupMenuItem(value: 'edit', child: Text('Edit entry')),
                      PopupMenuItem(
                          value: 'delete', child: Text('Delete entry')),
                    ],
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _row(String k, String v) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 3),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: Text(k, style: AppTypography.bodySmall)),
            const SizedBox(width: 8),
            Flexible(
                child: Text(v,
                    textAlign: TextAlign.end,
                    style: AppTypography.bodyMedium
                        .copyWith(fontWeight: FontWeight.w600))),
          ],
        ),
      );

  /// Amount, date and note dialog for adding or editing an entry.
  Future<({int paise, DateTime date, String note})?> _ask(
    BuildContext context, {
    required String title,
    int? paise,
    DateTime? date,
    String note = '',
  }) async {
    final amount = TextEditingController(
        text: paise == null
            ? ''
            : (paise / 100).toStringAsFixed(paise % 100 == 0 ? 0 : 2));
    final notes = TextEditingController(text: note);
    var picked = date ?? DateTime.now();
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => StatefulBuilder(
        builder: (c, setState) => AlertDialog(
          title: Text(title),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: amount,
                autofocus: true,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(
                    labelText: 'Amount', prefixText: '₹ '),
              ),
              const SizedBox(height: AppSpacing.sm),
              TextButton.icon(
                icon: const Icon(Icons.calendar_today_rounded, size: 16),
                label: Text(DateFormatter.formatDate(picked)),
                onPressed: () async {
                  final d = await showDatePicker(
                      context: c,
                      initialDate: picked,
                      firstDate: DateTime(1990),
                      lastDate: DateTime(2100));
                  if (d != null) setState(() => picked = d);
                },
              ),
              TextField(
                  controller: notes,
                  decoration:
                      const InputDecoration(labelText: 'Note (optional)')),
            ],
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(c, false),
                child: const Text('Cancel')),
            FilledButton(
                onPressed: () => Navigator.pop(c, true),
                child: const Text('Save')),
          ],
        ),
      ),
    );
    final value = double.tryParse(amount.text.trim());
    final text = notes.text;
    // Not disposed here: the dialog is still animating closed and would rebuild
    // its fields with a dead controller. They have no listeners, so GC frees them.
    if (ok != true || value == null || value <= 0) return null;
    return (
      paise: FinancialPrecision.rupeesToPaise(value),
      date: DateTime(picked.year, picked.month, picked.day),
      note: text,
    );
  }

  Future<void> _run(
      BuildContext context, Future<void> Function() action) async {
    try {
      await action();
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Could not save: $e')));
      }
    }
  }

  Future<void> _add(BuildContext context, WidgetRef ref, FinancialItem item,
      String type) async {
    final r = await _ask(context,
        title: _entryLabel(type, insurance: item.subType == 'insurance'));
    if (r == null || !context.mounted) return;
    await _run(
        context,
        () => ref.read(transactionsDaoProvider).recordSavingsEntry(
            itemId: item.id,
            type: type,
            amountPaise: r.paise,
            date: r.date,
            notes: r.note));
  }

  Future<void> _edit(BuildContext context, WidgetRef ref, Transaction entry,
      {bool insurance = false}) async {
    final r = await _ask(context,
        title:
            'Edit ${_entryLabel(entry.transactionType, insurance: insurance).toLowerCase()}',
        paise: entry.amountPaise,
        date: entry.transactionDate,
        note: entry.notes ?? '');
    if (r == null || !context.mounted) return;
    await _run(
        context,
        () => ref.read(transactionsDaoProvider).updateSavingsEntry(
            transactionId: entry.id,
            amountPaise: r.paise,
            date: r.date,
            notes: r.note));
  }

  Future<bool> _confirm(
          BuildContext context, String title, String body) async =>
      await showDialog<bool>(
        context: context,
        builder: (c) => AlertDialog(
          title: Text(title),
          content: Text(body),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(c, false),
                child: const Text('Cancel')),
            FilledButton(
                onPressed: () => Navigator.pop(c, true),
                child: const Text('Delete')),
          ],
        ),
      ) ??
      false;

  Future<void> _addPlan(
      BuildContext context, WidgetRef ref, FinancialItem item) async {
    final plan = await showSavingsPlanDialog(context,
        insurance: item.subType == 'insurance');
    if (plan == null || !context.mounted) return;
    await _run(context, () async {
      await ref.read(transactionsDaoProvider).addSavingsPlan(item.id, plan);
      // Deductions dated up to today are added to the account right away.
      final posted =
          await applyDueDepositTransactions(ref.read(databaseProvider));
      if (context.mounted && posted > 0) {
        ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Added $posted past deduction(s).')));
      }
    });
  }

  Future<void> _addMoneyBackPlan(
      BuildContext context, WidgetRef ref, FinancialItem item) async {
    final plan =
        await showMoneyBackDialog(context, validTill: item.maturityDate);
    if (plan == null || !context.mounted) return;
    await _run(context, () async {
      await ref.read(transactionsDaoProvider).addMoneyBackPlan(item.id, plan);
      // Refunds dated up to today are added to the policy right away.
      final posted =
          await applyDueDepositTransactions(ref.read(databaseProvider));
      if (context.mounted && posted > 0) {
        ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Added $posted past refund(s).')));
      }
    });
  }

  Future<void> _stopPlan(
      BuildContext context, WidgetRef ref, RecurringTransaction plan) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Stop this plan?'),
        content: const Text(
            'No more deductions are added. Entries already added stay. You can add a new plan with another amount or date.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(c, false),
              child: const Text('Cancel')),
          FilledButton(
              onPressed: () => Navigator.pop(c, true),
              child: const Text('Stop')),
        ],
      ),
    );
    if (ok != true) return;
    await ref.read(transactionsDaoProvider).stopSavingsPlan(plan.id);
  }

  Future<void> _deleteEntry(
      BuildContext context, WidgetRef ref, Transaction entry) async {
    if (!await _confirm(
        context, 'Delete entry?', 'The balance is recalculated without it.')) {
      return;
    }
    await ref.read(transactionsDaoProvider).deleteSavingsEntry(entry.id);
  }

  Future<void> _deleteAccount(
      BuildContext context, WidgetRef ref, FinancialItem item) async {
    if (!await _confirm(context, 'Delete account?',
        'This deletes "${item.name}" and all of its entries.')) {
      return;
    }
    await ref.read(financialItemsDaoProvider).deleteHoldingCascade(item.id);
    if (context.mounted) Navigator.of(context).pop();
  }
}
