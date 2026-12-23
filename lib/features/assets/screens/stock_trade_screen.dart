import 'package:drift/drift.dart' as drift;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/formatting/currency_formatter.dart';
import '../../../core/formatting/date_formatter.dart';
import '../../../core/providers/database_provider.dart';
import '../../../core/providers/stock_providers.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../data/stocks/stock_service.dart';
import '../../../database/app_database.dart';

/// Buy or sell shares of one stock or ETF. Opened from the search (a new
/// holding is created on the first buy), from the holding's page (buy more,
/// sell), or with [edit] to change an existing trade.
class StockTradeScreen extends ConsumerStatefulWidget {
  const StockTradeScreen({
    super.key,
    required this.symbol,
    required this.name,
    this.holding,
    this.sell = false,
    this.edit,
  });

  final String symbol;
  final String name;
  final FinancialItem? holding;
  final bool sell;
  final Transaction? edit;

  @override
  ConsumerState<StockTradeScreen> createState() => _StockTradeScreenState();
}

class _StockTradeScreenState extends ConsumerState<StockTradeScreen> {
  final _formKey = GlobalKey<FormState>();
  late bool _sell = widget.sell;
  DateTime _date = DateTime.now();
  final _qty = TextEditingController();
  final _price = TextEditingController();
  final _charges = TextEditingController(text: '0');
  final _notes = TextEditingController();
  bool _priceEdited = false;
  bool _saving = false;
  String? _priceNote;

  @override
  void initState() {
    super.initState();
    final tx = widget.edit;
    if (tx != null) {
      _sell = tx.transactionType == 'redemption';
      _date = tx.transactionDate;
      _qty.text = ((tx.unitsMicroUnits ?? 0) / 1000000).round().toString();
      _price.text =
          ((tx.unitPriceMicroPaise ?? 0) / 1000000).toStringAsFixed(2);
      _notes.text = tx.notes ?? '';
      _priceEdited = true;
    } else {
      _loadPrice();
    }
  }

  @override
  void dispose() {
    _qty.dispose();
    _price.dispose();
    _charges.dispose();
    _notes.dispose();
    super.dispose();
  }

  /// Fills the price with the close on the chosen date (or the day before, on
  /// a holiday). Never overwrites a price the user typed.
  Future<void> _loadPrice() async {
    final client = ref.read(stockPriceClientProvider);
    if (_priceEdited || !client.configured) return;
    try {
      final c = await client.closeOnOrBefore(widget.symbol, _date);
      if (!mounted || _priceEdited) return;
      setState(() {
        if (c == null) {
          _priceNote = 'No close on record for this date. Enter the price.';
        } else {
          _price.text = (c.closePaise / 100).toStringAsFixed(2);
          _priceNote = 'Close on ${DateFormatter.formatDate(c.date)}';
        }
      });
    } catch (_) {
      if (mounted) setState(() => _priceNote = 'Could not load the price.');
    }
  }

  int get _heldShares => (widget.holding?.unitCountMicroUnits ?? 0) ~/ 1000000;

  int? get _qtyValue => int.tryParse(_qty.text.trim());
  double? get _priceValue => double.tryParse(_price.text.trim());

  int get _totalPaise {
    final q = _qtyValue, p = _priceValue;
    return q == null || p == null ? 0 : q * (p * 100).round();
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
    await _loadPrice();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final qty = _qtyValue!;
    final pricePaise = (_priceValue! * 100).round();
    final amount = qty * pricePaise;
    final charges =
        ((double.tryParse(_charges.text.trim()) ?? 0) * 100).round();
    final notes = _notes.text.trim().isEmpty ? null : _notes.text.trim();
    setState(() => _saving = true);
    try {
      final db = ref.read(databaseProvider);
      final dao = ref.read(transactionsDaoProvider);
      if (widget.edit != null) {
        await dao.updateInvestmentTransaction(
          transactionId: widget.edit!.id,
          date: _date,
          amountPaise: amount,
          unitsMicroUnits: qty * 1000000,
          unitPriceMicroPaise: priceMicroFromPaise(pricePaise),
          notes: notes,
        );
      } else {
        final profileId = ref.read(activeProfileIdProvider);
        final categoryId = await db.categoriesDao.categoryIdForSubType('stock');
        var holding = widget.holding ??
            await (db.select(db.financialItems)
                  ..where((t) =>
                      t.profileId.equals(profileId) &
                      t.subType.equals('stock') &
                      t.externalCode.equals(widget.symbol)))
                .getSingleOrNull();
        final holdingId = holding?.id ??
            await db.into(db.financialItems).insert(FinancialItemsCompanion(
                  profileId: drift.Value(profileId),
                  name: drift.Value(
                      widget.name.isEmpty ? widget.symbol : widget.name),
                  itemType: const drift.Value('asset'),
                  subType: const drift.Value('stock'),
                  categoryId: drift.Value(categoryId),
                  externalCode: drift.Value(widget.symbol),
                  startDate: drift.Value(_date),
                  status: const drift.Value('active'),
                ));
        await dao.recordInvestmentTransaction(
          profileId: profileId,
          financialItemId: holdingId,
          categoryId: categoryId,
          transactionType: _sell ? 'redemption' : 'investment_purchase',
          transactionDate: _date,
          amountPaise: amount,
          chargesPaise: charges,
          unitsMicroUnits: qty * 1000000,
          unitPriceMicroPaise: priceMicroFromPaise(pricePaise),
          notes: notes,
        );
      }
      // Value the holding at the latest close right away (best effort).
      try {
        await ref.read(stockSyncServiceProvider).refresh(force: true);
      } catch (_) {}
      if (mounted) Navigator.of(context).pop(true);
    } on ArgumentError catch (e) {
      if (mounted) {
        setState(() => _saving = false);
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('${e.message}')));
      }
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
    final canSell = widget.holding != null && _heldShares > 0;
    return Scaffold(
      appBar: AppBar(
        title: Text(editing
            ? 'Edit ${_sell ? 'sale' : 'purchase'}'
            : (_sell ? 'Sell ${widget.symbol}' : 'Buy ${widget.symbol}')),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: AppSpacing.screenPadding,
          children: [
            Text(widget.name.isEmpty ? widget.symbol : widget.name,
                style: Theme.of(context).textTheme.titleMedium),
            Text(widget.symbol, style: Theme.of(context).textTheme.bodySmall),
            const SizedBox(height: AppSpacing.md),
            if (!editing && canSell)
              SegmentedButton<bool>(
                segments: const [
                  ButtonSegment(value: false, label: Text('Buy')),
                  ButtonSegment(value: true, label: Text('Sell')),
                ],
                selected: {_sell},
                onSelectionChanged: (v) => setState(() => _sell = v.first),
              ),
            if (!editing && canSell) const SizedBox(height: AppSpacing.md),
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Date'),
              subtitle: Text(DateFormatter.formatDate(_date)),
              trailing: const Icon(Icons.calendar_today_rounded),
              onTap: _pickDate,
            ),
            TextFormField(
              controller: _qty,
              decoration: InputDecoration(
                labelText: 'Quantity (shares)',
                helperText: _sell ? 'You hold $_heldShares' : null,
              ),
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              onChanged: (_) => setState(() {}),
              validator: (v) {
                final q = int.tryParse((v ?? '').trim());
                if (q == null || q <= 0) return 'Enter the number of shares';
                if (_sell && !editing && q > _heldShares) {
                  return 'You hold only $_heldShares';
                }
                return null;
              },
            ),
            const SizedBox(height: AppSpacing.sm),
            TextFormField(
              controller: _price,
              decoration: InputDecoration(
                labelText: 'Price per share (₹)',
                helperText: _priceNote,
              ),
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              onChanged: (_) => setState(() => _priceEdited = true),
              validator: (v) {
                final p = double.tryParse((v ?? '').trim());
                return p == null || p <= 0 ? 'Enter the price' : null;
              },
            ),
            if (!editing) ...[
              const SizedBox(height: AppSpacing.sm),
              TextFormField(
                controller: _charges,
                decoration: const InputDecoration(
                    labelText: 'Charges (₹)',
                    helperText: 'Brokerage, STT and other fees'),
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
              ),
            ],
            const SizedBox(height: AppSpacing.sm),
            TextFormField(
              controller: _notes,
              decoration: const InputDecoration(labelText: 'Notes (optional)'),
            ),
            const SizedBox(height: AppSpacing.md),
            Text('Total: ${CurrencyFormatter.formatPaise(_totalPaise)}',
                style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: AppSpacing.md),
            FilledButton(
              onPressed: _saving ? null : _save,
              child: Text(editing ? 'Save' : (_sell ? 'Sell' : 'Buy')),
            ),
          ],
        ),
      ),
    );
  }
}
