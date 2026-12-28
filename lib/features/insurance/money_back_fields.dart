import 'package:flutter/material.dart';
import '../../core/formatting/date_formatter.dart';
import '../../core/theme/app_spacing.dart';
import '../../data/assets/money_back_plan.dart';
import '../../database/precision/financial_precision.dart';

/// What the user typed for a money-back plan. Shared by the policy form and the
/// "add money back" dialog on the policy page.
class MoneyBackDraft extends ChangeNotifier {
  final amount = TextEditingController();
  final every = TextEditingController(text: '1');
  final count = TextEditingController(); // number of refunds, optional
  MoneyBackUnit unit = MoneyBackUnit.years;
  DateTime? first;

  void setUnit(MoneyBackUnit u) {
    unit = u;
    notifyListeners();
  }

  void refresh() => notifyListeners();

  void setFirst(DateTime d) {
    first = d;
    notifyListeners();
  }

  /// Why the plan can't be saved, or null when it can. Money back ends on the
  /// policy's valid-until date, so that date must be set and not before [first].
  String? error(DateTime? validTill) {
    final a = double.tryParse(amount.text.trim());
    final n = int.tryParse(every.text.trim());
    if (first == null) return 'Pick the date of the first refund';
    if (n == null || n < 1) return 'Enter how often the money comes back';
    if (a == null || a <= 0) return 'Enter the money-back amount';
    final c = count.text.trim();
    if (c.isNotEmpty) {
      // a number of refunds replaces the valid-until date
      final k = int.tryParse(c);
      return k == null || k < 1 ? 'Number of refunds must be 1 or more' : null;
    }
    if (validTill == null) {
      return 'Set the valid-until date or the number of refunds';
    }
    if (validTill.isBefore(first!)) {
      return 'The valid-until date is before the first refund';
    }
    return null;
  }

  MoneyBackPlan plan(DateTime? validTill) => MoneyBackPlan(
        amountPaise:
            FinancialPrecision.rupeesToPaise(double.parse(amount.text.trim())),
        first: DateTime(first!.year, first!.month, first!.day),
        every: int.parse(every.text.trim()),
        unit: unit,
        until: validTill,
        installments: int.tryParse(count.text.trim()),
      );

  @override
  void dispose() {
    amount.dispose();
    every.dispose();
    count.dispose();
    super.dispose();
  }
}

/// Refund-from date, "every N days / months / years" and the amount.
class MoneyBackFields extends StatelessWidget {
  final MoneyBackDraft draft;
  final DateTime? validTill;
  const MoneyBackFields({super.key, required this.draft, this.validTill});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: draft,
      builder: (context, _) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          OutlinedButton.icon(
            icon: const Icon(Icons.event_rounded, size: 16),
            label: Text(draft.first == null
                ? 'Refund from (date)'
                : 'Refund from ${DateFormatter.formatDate(draft.first!)}'),
            onPressed: () async {
              final d = await showDatePicker(
                  context: context,
                  initialDate: draft.first ?? DateTime.now(),
                  firstDate: DateTime(1990),
                  lastDate: DateTime(2100));
              if (d != null) draft.setFirst(d);
            },
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: draft.every,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                      labelText: 'Every', border: OutlineInputBorder()),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                flex: 2,
                child: DropdownButtonFormField<MoneyBackUnit>(
                  initialValue: draft.unit,
                  decoration:
                      const InputDecoration(border: OutlineInputBorder()),
                  items: [
                    for (final u in MoneyBackUnit.values)
                      DropdownMenuItem(
                          value: u,
                          child: Text(
                              '${u.name[0].toUpperCase()}${u.name.substring(1)}')),
                  ],
                  onChanged: (u) => draft.setUnit(u ?? draft.unit),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          TextField(
            controller: draft.amount,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: const InputDecoration(
                labelText: 'Money back amount',
                prefixText: '₹ ',
                border: OutlineInputBorder()),
          ),
          const SizedBox(height: AppSpacing.md),
          TextField(
            controller: draft.count,
            onChanged: (_) => draft.refresh(),
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(
                labelText: 'Number of refunds (optional)',
                border: OutlineInputBorder()),
          ),
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(
                draft.count.text.trim().isNotEmpty
                    ? 'Refunds stop after ${draft.count.text.trim()}, whatever the valid-until date.'
                    : validTill == null
                        ? 'Leave empty to end on the valid-until date.'
                        : 'Leave empty to end on ${DateFormatter.formatDate(validTill!)} (the valid-until date).',
                style: const TextStyle(fontSize: 12)),
          ),
        ],
      ),
    );
  }
}

/// Dialog for adding a money-back plan to a policy that is already saved.
Future<MoneyBackPlan?> showMoneyBackDialog(BuildContext context,
    {required DateTime? validTill}) {
  final draft = MoneyBackDraft();
  return showDialog<MoneyBackPlan>(
    context: context,
    builder: (c) {
      String? error;
      return StatefulBuilder(
        builder: (c, setState) => AlertDialog(
          title: const Text('Money back plan'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const SizedBox(height: 4),
                MoneyBackFields(draft: draft, validTill: validTill),
                if (error != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(error!,
                        style: TextStyle(color: Theme.of(c).colorScheme.error)),
                  ),
              ],
            ),
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(c), child: const Text('Cancel')),
            FilledButton(
              onPressed: () {
                final e = draft.error(validTill);
                if (e != null) return setState(() => error = e);
                Navigator.pop(c, draft.plan(validTill));
              },
              child: const Text('Save'),
            ),
          ],
        ),
      );
    },
  );
}
