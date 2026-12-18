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
  MoneyBackUnit unit = MoneyBackUnit.years;
  DateTime? first;

  void setUnit(MoneyBackUnit u) {
    unit = u;
    notifyListeners();
  }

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
    if (validTill == null) {
      return 'Set the valid-until date: money back ends on it';
    }
    if (validTill.isBefore(first!)) {
      return 'The valid-until date is before the first refund';
    }
    return null;
  }

  MoneyBackPlan plan(DateTime validTill) => MoneyBackPlan(
        amountPaise:
            FinancialPrecision.rupeesToPaise(double.parse(amount.text.trim())),
        first: DateTime(first!.year, first!.month, first!.day),
        every: int.parse(every.text.trim()),
        unit: unit,
        until: validTill,
      );

  @override
  void dispose() {
    amount.dispose();
    every.dispose();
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
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(
                validTill == null
                    ? 'Refunds end on the valid-until date.'
                    : 'Refunds end on ${DateFormatter.formatDate(validTill!)} (the valid-until date).',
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
                Navigator.pop(c, draft.plan(validTill!));
              },
              child: const Text('Save'),
            ),
          ],
        ),
      );
    },
  );
}
