import 'package:drift/drift.dart' as drift;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/formatting/date_formatter.dart';
import '../../core/providers/database_provider.dart';
import '../../core/theme/app_spacing.dart';
import '../../data/assets/deposit_calculator.dart' show addMonthsClamped;
import '../../data/assets/recurring_deposit_service.dart';
import '../../data/assets/savings_plan.dart';
import 'savings_plan_dialog.dart';
import '../../database/app_database.dart';
import '../../database/precision/financial_precision.dart';

/// Add or edit a PPF / SSS account. Deposits, voluntary deposits and interest
/// are entered afterwards on the account's details screen.
class SavingsFormScreen extends ConsumerStatefulWidget {
  final String subType; // 'ppf', 'sss' or 'bond'
  final FinancialItem? item;
  const SavingsFormScreen({super.key, required this.subType, this.item});

  static Future<void> show(BuildContext context,
          {required String subType, FinancialItem? item}) =>
      Navigator.of(context).push(MaterialPageRoute<void>(
          fullscreenDialog: true,
          builder: (_) => SavingsFormScreen(subType: subType, item: item)));

  @override
  ConsumerState<SavingsFormScreen> createState() => _SavingsFormScreenState();
}

class _SavingsFormScreenState extends ConsumerState<SavingsFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _bank = TextEditingController();
  final _opening = TextEditingController();
  final _notes = TextEditingController();
  DateTime _openedOn = DateTime.now();
  DateTime? _maturity;
  bool _maturityTouched = false;
  SavingsPlan? _plan; // optional monthly deduction (new accounts)
  bool _saving = false;

  bool get _editing => widget.item != null;

  /// RBI Floating Rate Savings Bond 2020: always 7 years, minimum ₹1,000, no
  /// upper limit. Interest is entered by hand as it is paid, like SSS.
  bool get _bond => widget.subType == 'bond';
  String get _label => _bond
      ? 'RBI Floating Rate Savings Bond 2020'
      : widget.subType.toUpperCase();
  // PPF runs 15 years, Sukanya Samriddhi 21, the bond 7 from opening.
  int get _years => _bond ? 7 : (widget.subType == 'ppf' ? 15 : 21);

  @override
  void initState() {
    super.initState();
    final item = widget.item;
    if (item == null) {
      _name.text = _label;
      _maturity = addMonthsClamped(_openedOn, _years * 12);
      return;
    }
    _name.text = item.name;
    _bank.text = item.bankName ?? '';
    _notes.text = item.notes ?? '';
    _openedOn = item.startDate ?? DateTime.now();
    _maturity = item.maturityDate;
    _maturityTouched = true;
  }

  @override
  void dispose() {
    for (final c in [_name, _bank, _opening, _notes]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<DateTime?> _pick(DateTime initial, {DateTime? first}) =>
      showDatePicker(
          context: context,
          initialDate: initial,
          firstDate: first ?? DateTime(1990),
          lastDate: DateTime(2100));

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    if (_bond) _maturity = addMonthsClamped(_openedOn, _years * 12);
    setState(() => _saving = true);
    try {
      final dao = ref.read(transactionsDaoProvider);
      final bank = _bank.text.trim();
      final opening = double.tryParse(_opening.text.trim()) ?? 0;
      final opened = DateTime(_openedOn.year, _openedOn.month, _openedOn.day);
      final item = widget.item;
      if (item == null) {
        await dao.openSavingsAccount(
          profileId: ref.read(activeProfileIdProvider),
          subType: widget.subType,
          name: _name.text.trim(),
          openedOn: opened,
          openingPaise: FinancialPrecision.rupeesToPaise(opening),
          bank: bank,
          maturityDate: _maturity,
          notes: _notes.text,
          plan: _plan,
        );
        // A first deduction in the past is posted for every month up to today.
        await applyDueDepositTransactions(ref.read(databaseProvider));
      } else {
        await ref.read(financialItemsDaoProvider).updateItem(item.copyWith(
              name: _name.text.trim(),
              bankName: drift.Value(bank.isEmpty ? null : bank),
              startDate: drift.Value(_openedOn),
              maturityDate: drift.Value(_maturity),
              notes: drift.Value(
                  _notes.text.trim().isEmpty ? null : _notes.text.trim()),
              updatedAt: DateTime.now().toUtc(),
            ));
      }
      if (mounted) Navigator.of(context).pop();
    } catch (e) {
      if (mounted) {
        setState(() => _saving = false);
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Could not save: $e')));
      }
    }
  }

  Future<void> _editPlan() async {
    final opening = double.tryParse(_opening.text.trim()) ?? 0;
    final plan = await showSavingsPlanDialog(
      context,
      initial: _plan,
      openingPaise: FinancialPrecision.rupeesToPaise(opening),
      openedOn: _openedOn,
    );
    if (plan != null) setState(() => _plan = plan);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
            icon: const Icon(Icons.close_rounded),
            onPressed: _saving ? null : () => Navigator.of(context).pop()),
        title: Text(
            '${_editing ? 'Edit' : 'Add'} ${_bond ? 'Bond' : '$_label account'}'),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(AppSpacing.md),
          children: [
            TextFormField(
              controller: _name,
              decoration: InputDecoration(
                  labelText: _bond ? 'Bond name' : 'Account name',
                  border: const OutlineInputBorder()),
              validator: (v) =>
                  (v ?? '').trim().isEmpty ? 'Enter a name' : null,
            ),
            const SizedBox(height: AppSpacing.sm),
            if (!_bond)
              TextFormField(
                controller: _bank,
                decoration: const InputDecoration(
                    labelText: 'Bank / post office (optional)',
                    border: OutlineInputBorder()),
              ),
            const SizedBox(height: AppSpacing.sm),
            OutlinedButton.icon(
              icon: const Icon(Icons.calendar_today_rounded, size: 16),
              label: Text(
                  '${_bond ? 'Bought' : 'Opened'} on ${DateFormatter.formatDate(_openedOn)}'),
              onPressed: () async {
                final d = await _pick(_openedOn);
                if (d == null) return;
                setState(() {
                  _openedOn = d;
                  if (!_maturityTouched) {
                    _maturity = addMonthsClamped(d, _years * 12);
                  }
                });
              },
            ),
            const SizedBox(height: AppSpacing.sm),
            if (!_editing) ...[
              TextFormField(
                controller: _opening,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                decoration: InputDecoration(
                    labelText: _bond
                        ? 'Amount invested (min ₹1,000)'
                        : 'Amount deposited on that date (optional)',
                    prefixText: '₹ ',
                    border: const OutlineInputBorder()),
                validator: (v) {
                  final n = double.tryParse((v ?? '').trim());
                  if (_bond) {
                    return n == null || n < 1000
                        ? 'Minimum investment is ₹1,000'
                        : null;
                  }
                  return (v ?? '').trim().isEmpty || (n ?? -1) >= 0
                      ? null
                      : 'Enter a valid amount';
                },
              ),
              const SizedBox(height: AppSpacing.sm),
            ],
            if (_bond)
              Text(
                  'Matures ${DateFormatter.formatDate(addMonthsClamped(_openedOn, 84))} (7 years). Enter interest from the bond page as it is paid.',
                  style: const TextStyle(fontSize: 12))
            else
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      icon: const Icon(Icons.event_rounded, size: 16),
                      label: Text(_maturity == null
                          ? 'Matures on (optional)'
                          : 'Matures ${DateFormatter.formatDate(_maturity!)}'),
                      onPressed: () async {
                        final d = await _pick(_maturity ?? _openedOn);
                        if (d != null) {
                          setState(() {
                            _maturity = d;
                            _maturityTouched = true;
                          });
                        }
                      },
                    ),
                  ),
                  if (_maturity != null)
                    IconButton(
                      tooltip: 'Clear maturity date',
                      icon: const Icon(Icons.close_rounded),
                      onPressed: () => setState(() {
                        _maturity = null;
                        _maturityTouched = true;
                      }),
                    ),
                ],
              ),
            if (_bond)
              ...[]
            else if (!_editing) ...[
              const SizedBox(height: AppSpacing.sm),
              if (_plan == null)
                OutlinedButton.icon(
                  icon: const Icon(Icons.event_repeat_rounded, size: 16),
                  label: const Text('Set up monthly deduction (optional)'),
                  onPressed: _editPlan,
                )
              else
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.event_repeat_rounded),
                  title: const Text('Monthly deduction'),
                  subtitle: Text(planSummary(
                      _plan!.amountPaise, _plan!.first, _plan!.end,
                      installments: _plan!.installments)),
                  trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                    IconButton(
                        tooltip: 'Change',
                        icon: const Icon(Icons.edit_outlined),
                        onPressed: _editPlan),
                    IconButton(
                        tooltip: 'Remove',
                        icon: const Icon(Icons.close_rounded),
                        onPressed: () => setState(() => _plan = null)),
                  ]),
                ),
            ] else
              const Padding(
                padding: EdgeInsets.only(top: AppSpacing.sm),
                child: Text(
                    'Monthly deductions are managed on the account page.',
                    style: TextStyle(fontSize: 12)),
              ),
            const SizedBox(height: AppSpacing.sm),
            TextFormField(
              controller: _notes,
              decoration: const InputDecoration(
                  labelText: 'Note (optional)', border: OutlineInputBorder()),
            ),
            const SizedBox(height: AppSpacing.lg),
            FilledButton(
              onPressed: _saving ? null : _save,
              child: Text(_saving ? 'Saving…' : 'Save'),
            ),
          ],
        ),
      ),
    );
  }
}
