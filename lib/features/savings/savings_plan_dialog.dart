import 'package:flutter/material.dart';
import '../../core/formatting/currency_formatter.dart';
import '../../core/formatting/date_formatter.dart';
import '../../core/theme/app_spacing.dart';
import '../../data/assets/deposit_calculator.dart' show addMonthsClamped;
import '../../data/assets/savings_plan.dart';
import '../../database/precision/financial_precision.dart';

/// One line describing a plan, e.g. "₹5,000 on day 15 · 15 Jan 2024 to 15 Dec 2026".
String planSummary(int amountPaise, DateTime first, DateTime? end,
        {int? installments, String frequency = 'monthly'}) =>
    '${CurrencyFormatter.formatPaise(amountPaise)}'
    '${frequency == 'monthly' ? '' : ' ${frequencyLabel(frequency).toLowerCase()}'}'
    ' on day ${first.day} · '
    '${DateFormatter.formatDate(first)}'
    '${end == null ? ' onwards' : ' to ${DateFormatter.formatDate(end)}'}'
    '${installments == null ? '' : ' ($installments installments)'}';

/// Asks for a monthly deduction plan. The first date can be any date: past
/// deductions are posted up to today. [openingPaise] / [openedOn] enable the
/// "same as opening deposit" shortcut.
Future<SavingsPlan?> showSavingsPlanDialog(
  BuildContext context, {
  int? openingPaise,
  DateTime? openedOn,
  SavingsPlan? initial,
  bool insurance = false,
}) =>
    showDialog<SavingsPlan>(
      context: context,
      builder: (_) => _PlanDialog(
          openingPaise: openingPaise,
          openedOn: openedOn,
          initial: initial,
          insurance: insurance),
    );

enum _End { none, until, count }

class _PlanDialog extends StatefulWidget {
  final int? openingPaise;
  final DateTime? openedOn;
  final SavingsPlan? initial;

  /// An insurance premium: asks how often it is paid, and words things as premiums.
  final bool insurance;
  const _PlanDialog(
      {this.openingPaise, this.openedOn, this.initial, this.insurance = false});

  @override
  State<_PlanDialog> createState() => _PlanDialogState();
}

class _PlanDialogState extends State<_PlanDialog> {
  final _amount = TextEditingController();
  final _count = TextEditingController(text: '12');
  DateTime _first = addMonthsClamped(DateTime.now(), 1);
  DateTime? _until;
  _End _end = _End.none;
  String _frequency = 'monthly';
  String? _error;

  bool get _canCopyOpening =>
      (widget.openingPaise ?? 0) > 0 && widget.openedOn != null;

  @override
  void initState() {
    super.initState();
    final p = widget.initial;
    if (p == null) return;
    _amount.text =
        (p.amountPaise / 100).toStringAsFixed(p.amountPaise % 100 == 0 ? 0 : 2);
    _first = p.first;
    _frequency = p.frequency;
    if (p.installments != null) {
      _end = _End.count;
      _count.text = '${p.installments}';
    } else if (p.until != null) {
      _end = _End.until;
      _until = p.until;
    }
  }

  @override
  void dispose() {
    _amount.dispose();
    _count.dispose();
    super.dispose();
  }

  Future<DateTime?> _pick(DateTime initial) => showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(1990),
      lastDate: DateTime(2100));

  void _save() {
    final amount = double.tryParse(_amount.text.trim());
    final count = int.tryParse(_count.text.trim());
    final first = DateTime(_first.year, _first.month, _first.day);
    String? error;
    if (amount == null || amount <= 0) {
      error = widget.insurance
          ? 'Enter the premium amount'
          : 'Enter the monthly amount';
    } else if (_end == _End.count &&
        (count == null || count < 1 || count > 600)) {
      error = 'Installments: 1 to 600';
    } else if (_end == _End.until &&
        (_until == null || _until!.isBefore(first))) {
      error = 'Pick an end date on or after the first deduction';
    }
    if (error != null) return setState(() => _error = error);
    Navigator.pop(
        context,
        SavingsPlan(
          amountPaise: FinancialPrecision.rupeesToPaise(amount!),
          first: first,
          installments: _end == _End.count ? count : null,
          until: _end == _End.until ? _until : null,
          frequency: _frequency,
        ));
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.insurance ? 'Premium plan' : 'Monthly deduction'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (_canCopyOpening)
              TextButton.icon(
                icon: const Icon(Icons.copy_rounded, size: 16),
                label: const Text('Same as the opening deposit'),
                onPressed: () => setState(() {
                  final c = widget.openingPaise!;
                  _amount.text =
                      (c / 100).toStringAsFixed(c % 100 == 0 ? 0 : 2);
                  _first = addMonthsClamped(widget.openedOn!, 1);
                }),
              ),
            TextField(
              controller: _amount,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              decoration: InputDecoration(
                  labelText:
                      widget.insurance ? 'Premium amount' : 'Amount each month',
                  prefixText: '₹ '),
            ),
            const SizedBox(height: AppSpacing.sm),
            if (widget.insurance) ...[
              DropdownButtonFormField<String>(
                initialValue: _frequency,
                decoration: const InputDecoration(labelText: 'How often'),
                items: [
                  for (final f in planFrequencies.keys)
                    DropdownMenuItem(value: f, child: Text(frequencyLabel(f))),
                ],
                onChanged: (v) => setState(() => _frequency = v ?? _frequency),
              ),
              const SizedBox(height: AppSpacing.sm),
            ],
            OutlinedButton.icon(
              icon: const Icon(Icons.event_repeat_rounded, size: 16),
              label: Text(
                  '${widget.insurance ? 'First premium' : 'First deduction'} ${DateFormatter.formatDate(_first)}'),
              onPressed: () async {
                final d = await _pick(_first);
                if (d != null) setState(() => _first = d);
              },
            ),
            const SizedBox(height: 4),
            Text(
                widget.insurance
                    ? 'Any date works. Premiums from then up to today are added automatically, then one each ${frequencyLabel(_frequency).toLowerCase().replaceAll('ly', '')} on the same day.'
                    : 'Any date works. Deductions from then up to today are added automatically, then one each month on the same day.',
                style: const TextStyle(fontSize: 12)),
            const SizedBox(height: AppSpacing.sm),
            SegmentedButton<_End>(
              showSelectedIcon: false,
              segments: const [
                ButtonSegment(value: _End.none, label: Text('No end')),
                ButtonSegment(value: _End.until, label: Text('To a date')),
                ButtonSegment(value: _End.count, label: Text('Installments')),
              ],
              selected: {_end},
              onSelectionChanged: (s) => setState(() => _end = s.first),
            ),
            if (_end == _End.until)
              TextButton.icon(
                icon: const Icon(Icons.event_rounded, size: 16),
                label: Text(_until == null
                    ? 'Pick the last date'
                    : 'Until ${DateFormatter.formatDate(_until!)}'),
                onPressed: () async {
                  final d = await _pick(_until ?? _first);
                  if (d != null) setState(() => _until = d);
                },
              ),
            if (_end == _End.count)
              TextField(
                controller: _count,
                keyboardType: TextInputType.number,
                decoration:
                    const InputDecoration(labelText: 'Number of installments'),
              ),
            if (_error != null)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(_error!,
                    style:
                        TextStyle(color: Theme.of(context).colorScheme.error)),
              ),
          ],
        ),
      ),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel')),
        FilledButton(onPressed: _save, child: const Text('Save')),
      ],
    );
  }
}
