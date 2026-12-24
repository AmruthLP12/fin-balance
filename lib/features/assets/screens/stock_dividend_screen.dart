import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/formatting/currency_formatter.dart';
import '../../../core/formatting/date_formatter.dart';
import '../../../core/providers/database_provider.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../database/app_database.dart';

/// Record a cash dividend received on a stock or ETF, or edit one.
class StockDividendScreen extends ConsumerStatefulWidget {
  const StockDividendScreen({super.key, required this.holding, this.edit});
  final FinancialItem holding;
  final Transaction? edit;

  @override
  ConsumerState<StockDividendScreen> createState() =>
      _StockDividendScreenState();
}

class _StockDividendScreenState extends ConsumerState<StockDividendScreen> {
  final _formKey = GlobalKey<FormState>();
  DateTime _date = DateTime.now();
  final _perShare = TextEditingController();
  final _amount = TextEditingController();
  final _tax = TextEditingController(text: '0');
  final _notes = TextEditingController();
  bool _amountEdited = false;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final t = widget.edit;
    if (t != null) {
      _date = t.transactionDate;
      _amount.text = (t.amountPaise / 100).toStringAsFixed(2);
      _tax.text = (t.chargesPaise / 100).toStringAsFixed(2);
      if ((t.unitPriceMicroPaise ?? 0) > 0) {
        _perShare.text = (t.unitPriceMicroPaise! / 1000000).toStringAsFixed(2);
      }
      _notes.text = t.notes ?? '';
      _amountEdited = true;
    }
  }

  @override
  void dispose() {
    _perShare.dispose();
    _amount.dispose();
    _tax.dispose();
    _notes.dispose();
    super.dispose();
  }

  /// Shares held on the chosen date, from the buys and sells up to it.
  int get _sharesOnDate {
    final txs = ref
            .read(transactionsByItemProvider((
              profileId: widget.holding.profileId,
              itemId: widget.holding.id
            )))
            .value ??
        const <Transaction>[];
    final end = DateTime(_date.year, _date.month, _date.day + 1);
    var micro = 0;
    for (final t in txs) {
      if (!t.transactionDate.isBefore(end)) continue;
      if (t.transactionType == 'investment_purchase') {
        micro += t.unitsMicroUnits ?? 0;
      } else if (t.transactionType == 'redemption') {
        micro -= t.unitsMicroUnits ?? 0;
      }
    }
    return micro ~/ 1000000;
  }

  void _fromPerShare() {
    if (_amountEdited) return;
    final p = double.tryParse(_perShare.text.trim());
    setState(() =>
        _amount.text = p == null ? '' : (p * _sharesOnDate).toStringAsFixed(2));
  }

  Future<void> _pickDate() async {
    final d = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(1995),
      lastDate: DateTime.now(),
    );
    if (d == null) return;
    setState(() => _date = d);
    _fromPerShare();
  }

  int _paise(TextEditingController c) =>
      ((double.tryParse(c.text.trim()) ?? 0) * 100).round();

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final amount = _paise(_amount);
    final tax = _paise(_tax);
    final perShare = double.tryParse(_perShare.text.trim());
    final perShareMicro =
        perShare == null ? null : (perShare * 1000000).round();
    final notes = _notes.text.trim().isEmpty ? null : _notes.text.trim();
    setState(() => _saving = true);
    try {
      final dao = ref.read(transactionsDaoProvider);
      final shares = _sharesOnDate;
      if (widget.edit != null) {
        await dao.updateInvestmentTransaction(
          transactionId: widget.edit!.id,
          date: _date,
          amountPaise: amount,
          unitsMicroUnits: shares * 1000000,
          unitPriceMicroPaise: perShareMicro,
          notes: notes,
          chargesPaise: tax,
        );
      } else {
        final categoryId = await ref
            .read(databaseProvider)
            .categoriesDao
            .categoryIdForSubType('stock');
        await dao.recordInvestmentTransaction(
          profileId: widget.holding.profileId,
          financialItemId: widget.holding.id,
          categoryId: categoryId,
          transactionType: 'dividend_payout',
          transactionDate: _date,
          amountPaise: amount,
          chargesPaise: tax,
          unitsMicroUnits: shares * 1000000,
          unitPriceMicroPaise: perShareMicro,
          notes: notes,
        );
      }
      if (mounted) Navigator.of(context).pop(true);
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
    final editing = widget.edit != null;
    final shares = _sharesOnDate;
    final net = _paise(_amount) - _paise(_tax);
    return Scaffold(
      appBar: AppBar(title: Text(editing ? 'Edit dividend' : 'Add dividend')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: AppSpacing.screenPadding,
          children: [
            Text(widget.holding.name,
                style: Theme.of(context).textTheme.titleMedium),
            Text(widget.holding.externalCode ?? '',
                style: Theme.of(context).textTheme.bodySmall),
            const SizedBox(height: AppSpacing.md),
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Date received'),
              subtitle: Text(DateFormatter.formatDate(_date)),
              trailing: const Icon(Icons.calendar_today_rounded),
              onTap: _pickDate,
            ),
            TextFormField(
              controller: _perShare,
              decoration: InputDecoration(
                labelText: 'Dividend per share (₹, optional)',
                helperText:
                    'You held $shares share${shares == 1 ? '' : 's'} on this date',
              ),
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              onChanged: (_) => _fromPerShare(),
            ),
            const SizedBox(height: AppSpacing.sm),
            TextFormField(
              controller: _amount,
              decoration: const InputDecoration(
                  labelText: 'Amount received (₹)',
                  helperText: 'Total dividend before any tax deducted'),
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              onChanged: (_) => setState(() => _amountEdited = true),
              validator: (v) {
                final a = double.tryParse((v ?? '').trim());
                return a == null || a <= 0 ? 'Enter the amount' : null;
              },
            ),
            const SizedBox(height: AppSpacing.sm),
            TextFormField(
              controller: _tax,
              decoration: const InputDecoration(
                  labelText: 'Tax deducted / charges (₹)',
                  helperText: 'TDS or other deductions'),
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              onChanged: (_) => setState(() {}),
              validator: (v) {
                final t = double.tryParse(
                        (v ?? '').trim().isEmpty ? '0' : v!.trim()) ??
                    -1;
                return t < 0 || t * 100 > _paise(_amount)
                    ? 'Cannot be more than the amount'
                    : null;
              },
            ),
            const SizedBox(height: AppSpacing.sm),
            TextFormField(
              controller: _notes,
              decoration: const InputDecoration(labelText: 'Notes (optional)'),
            ),
            const SizedBox(height: AppSpacing.md),
            Text(
                'You receive: ${CurrencyFormatter.formatPaise(net < 0 ? 0 : net)}',
                style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: AppSpacing.md),
            FilledButton(
              onPressed: _saving ? null : _save,
              child: Text(editing ? 'Save' : 'Add dividend'),
            ),
          ],
        ),
      ),
    );
  }
}
