import 'package:drift/drift.dart' as drift;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/formatting/date_formatter.dart';
import '../../core/providers/database_provider.dart';
import '../../core/theme/app_spacing.dart';
import '../../data/assets/recurring_deposit_service.dart';
import '../../data/assets/savings_plan.dart';
import 'money_back_fields.dart';
import '../../database/app_database.dart';
import '../../database/precision/financial_precision.dart';

/// Add or edit an insurance policy: company, policy number, premium, how
/// often, the first premium date (any date: earlier premiums up to today are
/// added automatically) and the date the policy is valid until.
/// Later changes to the premium plan are made on the policy page.
class InsuranceFormScreen extends ConsumerStatefulWidget {
  final FinancialItem? item;
  const InsuranceFormScreen({super.key, this.item});

  static Future<void> show(BuildContext context, {FinancialItem? item}) =>
      Navigator.of(context).push(MaterialPageRoute<void>(
          fullscreenDialog: true,
          builder: (_) => InsuranceFormScreen(item: item)));

  @override
  ConsumerState<InsuranceFormScreen> createState() =>
      _InsuranceFormScreenState();
}

class _InsuranceFormScreenState extends ConsumerState<InsuranceFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _company = TextEditingController();
  final _policyNo = TextEditingController();
  final _premium = TextEditingController();
  final _notes = TextEditingController();
  String _frequency = 'yearly';
  bool _moneyBack = false;
  bool _term = false;
  final _mb = MoneyBackDraft();
  DateTime _first = DateTime.now();
  DateTime? _validTill;
  bool _saving = false;

  bool get _editing => widget.item != null;

  @override
  void initState() {
    super.initState();
    final item = widget.item;
    if (item == null) return;
    _company.text = item.name;
    _policyNo.text = item.externalCode ?? '';
    _notes.text = item.notes ?? '';
    _first = item.startDate ?? DateTime.now();
    _validTill = item.maturityDate;
  }

  @override
  void dispose() {
    for (final c in [_company, _policyNo, _premium, _notes]) {
      c.dispose();
    }
    _mb.dispose();
    super.dispose();
  }

  Future<DateTime?> _pick(DateTime initial, {DateTime? first}) =>
      showDatePicker(
          context: context,
          initialDate:
              initial.isBefore(first ?? DateTime(1990)) ? first! : initial,
          firstDate: first ?? DateTime(1990),
          lastDate: DateTime(2100));

  /// Why the dates don't work, or null when they do.
  String? _dateError() {
    final first = DateTime(_first.year, _first.month, _first.day);
    final till = _validTill;
    if (till != null && till.isBefore(first)) {
      return 'The valid-until date is before the first premium';
    }
    return null;
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final dateError = _dateError();
    if (dateError != null) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(dateError)));
      return;
    }
    if (_moneyBack && !_editing) {
      final e = _mb.error(_validTill);
      if (e != null) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e)));
        return;
      }
    }
    setState(() => _saving = true);
    try {
      final dao = ref.read(transactionsDaoProvider);
      final first = DateTime(_first.year, _first.month, _first.day);
      final policy = _policyNo.text.trim();
      final item = widget.item;
      if (item == null) {
        final premium = double.parse(_premium.text.trim());
        await dao.openSavingsAccount(
          profileId: ref.read(activeProfileIdProvider),
          subType: 'insurance',
          name: _company.text.trim(),
          openedOn: first,
          maturityDate: _validTill,
          notes: _notes.text,
          policyNo: policy,
          plan: SavingsPlan(
            amountPaise: FinancialPrecision.rupeesToPaise(premium),
            first: first,
            until: _validTill,
            frequency: _frequency,
          ),
          moneyBack: _moneyBack ? _mb.plan(_validTill) : null,
          term: _term,
        );
        // Premiums dated up to today are added now.
        await applyDueDepositTransactions(ref.read(databaseProvider));
      } else {
        await ref.read(financialItemsDaoProvider).updateItem(item.copyWith(
              name: _company.text.trim(),
              externalCode: drift.Value(policy.isEmpty ? null : policy),
              startDate: drift.Value(first),
              maturityDate: drift.Value(_validTill),
              notes: drift.Value(
                  _notes.text.trim().isEmpty ? null : _notes.text.trim()),
              updatedAt: DateTime.now().toUtc(),
            ));
        // A new valid-until date also ends the premium plans still running.
        final db = ref.read(databaseProvider);
        await (db.update(db.recurringTransactions)
              ..where((t) =>
                  t.financialItemId.equals(item.id) &
                  t.recurringType.isIn([savingsDepositType, moneyBackType]) &
                  t.status.equals('active')))
            .write(RecurringTransactionsCompanion(
                endDate: drift.Value(_validTill)));
        await applyDueDepositTransactions(db);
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
            icon: const Icon(Icons.close_rounded),
            onPressed: _saving ? null : () => Navigator.of(context).pop()),
        title: Text(_editing ? 'Edit insurance' : 'Add insurance'),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: AppSpacing.scrollPadding(context),
          children: [
            TextFormField(
              controller: _company,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(
                  labelText: 'Name of the company',
                  border: OutlineInputBorder()),
              validator: (v) =>
                  (v ?? '').trim().isEmpty ? 'Enter the company name' : null,
            ),
            const SizedBox(height: AppSpacing.md),
            TextFormField(
              controller: _policyNo,
              decoration: const InputDecoration(
                  labelText: 'Policy number', border: OutlineInputBorder()),
              validator: (v) =>
                  (v ?? '').trim().isEmpty ? 'Enter the policy number' : null,
            ),
            const SizedBox(height: AppSpacing.md),
            if (!_editing) ...[
              TextFormField(
                controller: _premium,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(
                    labelText: 'Premium amount',
                    prefixText: '₹ ',
                    border: OutlineInputBorder()),
                validator: (v) {
                  final n = double.tryParse((v ?? '').trim());
                  return n == null || n <= 0
                      ? 'Enter the premium amount'
                      : null;
                },
              ),
              const SizedBox(height: AppSpacing.md),
              DropdownButtonFormField<String>(
                initialValue: _frequency,
                decoration: const InputDecoration(
                    labelText: 'How often', border: OutlineInputBorder()),
                items: [
                  for (final f in planFrequencies.keys)
                    DropdownMenuItem(value: f, child: Text(frequencyLabel(f))),
                ],
                onChanged: (v) => _frequency = v ?? _frequency,
              ),
              const SizedBox(height: AppSpacing.md),
            ],
            OutlinedButton.icon(
              icon: const Icon(Icons.event_repeat_rounded, size: 16),
              label: Text(
                  '${_editing ? 'Started' : 'First premium'} on ${DateFormatter.formatDate(_first)}'),
              onPressed: () async {
                final d = await _pick(_first);
                if (d != null) setState(() => _first = d);
              },
            ),
            if (!_editing)
              const Padding(
                padding: EdgeInsets.only(top: 4),
                child: Text(
                    'Any date works. Premiums from this date up to today are added automatically, then one each period on the same day.',
                    style: TextStyle(fontSize: 12)),
              ),
            const SizedBox(height: AppSpacing.md),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    icon: const Icon(Icons.event_available_rounded, size: 16),
                    label: Text(_validTill == null
                        ? 'Valid until (optional)'
                        : 'Valid until ${DateFormatter.formatDate(_validTill!)}'),
                    onPressed: () async {
                      final d =
                          await _pick(_validTill ?? _first, first: _first);
                      if (d != null) setState(() => _validTill = d);
                    },
                  ),
                ),
                if (_validTill != null)
                  IconButton(
                    tooltip: 'Clear the date',
                    icon: const Icon(Icons.close_rounded),
                    onPressed: () => setState(() => _validTill = null),
                  ),
              ],
            ),
            if (!_editing) ...[
              const SizedBox(height: AppSpacing.md),
              DropdownButtonFormField<String>(
                initialValue: _term
                    ? 'term'
                    : _moneyBack
                        ? 'money'
                        : 'normal',
                decoration: const InputDecoration(
                    labelText: 'Policy type', border: OutlineInputBorder()),
                items: const [
                  DropdownMenuItem(value: 'normal', child: Text('Normal')),
                  DropdownMenuItem(value: 'money', child: Text('Money back')),
                  DropdownMenuItem(
                      value: 'term', child: Text('Term insurance')),
                ],
                onChanged: (v) => setState(() {
                  _moneyBack = v == 'money';
                  _term = v == 'term';
                }),
              ),
              if (_term)
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(
                      'Cover only: premiums are recorded and shown on the Assets tab, but the policy is not counted in net worth or the Overview totals and charts.',
                      style: Theme.of(context).textTheme.bodySmall),
                ),
              if (_moneyBack) ...[
                const SizedBox(height: AppSpacing.md),
                MoneyBackFields(draft: _mb, validTill: _validTill),
              ],
            ],
            const SizedBox(height: AppSpacing.md),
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
