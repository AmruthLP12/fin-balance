import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/formatting/currency_formatter.dart';
import '../../core/formatting/date_formatter.dart';
import '../../core/providers/database_provider.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_typography.dart';
import '../../core/widgets/entry_ledger.dart';
import '../../core/widgets/fin_card.dart';
import '../../database/app_database.dart';
import '../../database/precision/financial_precision.dart';
import 'nps_form.dart';
import 'nps_providers.dart';

/// An NPS account: invested vs value, the current split, and every
/// contribution (added by hand each time, split by the percentages).
class NpsDetailsScreen extends ConsumerWidget {
  final int itemId;
  const NpsDetailsScreen({super.key, required this.itemId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final item = ref.watch(financialItemByIdProvider(itemId)).value;
    if (item == null) {
      return Scaffold(appBar: AppBar(), body: const SizedBox.shrink());
    }
    final names = {
      for (final s
          in ref.watch(npsSchemesProvider).value ?? const <NpsScheme>[])
        s.code: s
    };
    final split = (ref.watch(npsAllocationProvider(itemId)).value ??
            const <NpsAllocation>[])
        .toList();
    final lots = ref.watch(npsLotsProvider(itemId)).value ?? const <NpsLot>[];
    final txns = (ref
                .watch(transactionsByItemProvider(
                    (profileId: item.profileId, itemId: item.id)))
                .value ??
            const <Transaction>[])
        .where((t) => t.transactionType == 'investment_purchase');
    final gain = item.currentValuationPaise - item.initialValuePaise;
    final asOf = names.values
        .map((s) => s.navDate)
        .whereType<DateTime>()
        .fold<DateTime?>(null, (a, b) => a == null || b.isAfter(a) ? b : a);

    return Scaffold(
      appBar: AppBar(
        title: Text(item.name),
        actions: [
          IconButton(
            tooltip: 'Refresh NAV',
            icon: const Icon(Icons.refresh_rounded),
            onPressed: () => _refresh(context, ref),
          ),
          PopupMenuButton<String>(
            onSelected: (v) => v == 'split'
                ? NpsFormScreen.show(context, item: item)
                : _delete(context, ref, item),
            itemBuilder: (_) => const [
              PopupMenuItem(value: 'split', child: Text('Change split')),
              PopupMenuItem(value: 'delete', child: Text('Delete account')),
            ],
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.md),
        children: [
          FinCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Current value', style: AppTypography.labelSmall),
                const SizedBox(height: 4),
                Text(CurrencyFormatter.formatPaise(item.currentValuationPaise),
                    style: AppTypography.headlineMedium.copyWith(
                        color: AppColors.asset, fontWeight: FontWeight.bold)),
                const SizedBox(height: AppSpacing.sm),
                _row('Invested',
                    CurrencyFormatter.formatPaise(item.initialValuePaise)),
                _row('Gain / loss', CurrencyFormatter.formatPaise(gain)),
                if (asOf != null)
                  _row('NAV as of', DateFormatter.formatDate(asOf)),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Row(children: [
            const Expanded(
                child: Text('Split for new contributions',
                    style: AppTypography.titleMedium)),
            TextButton(
                onPressed: () => NpsFormScreen.show(context, item: item),
                child: const Text('Change')),
          ]),
          for (final a in split)
            _row(names[a.schemeCode]?.name ?? a.schemeCode, '${a.percent}%'),
          const SizedBox(height: AppSpacing.md),
          FilledButton.icon(
            icon: const Icon(Icons.add_rounded),
            label: const Text('Add contribution'),
            onPressed: split.isEmpty
                ? null
                : () => showDialog<void>(
                    context: context,
                    builder: (_) => _ContributionDialog(itemId: itemId, split: {
                          for (final a in split) a.schemeCode: a.percent
                        }, names: {
                          for (final e in names.entries) e.key: e.value.name
                        })),
          ),
          const SizedBox(height: AppSpacing.md),
          EntryLedger(
            investedLabel: 'Contributed',
            entries: [
              for (final t in txns)
                LedgerEntry(
                  date: t.transactionDate,
                  interest: false,
                  title: 'Contribution',
                  amountPaise: t.amountPaise,
                  note: [
                    for (final l in lots.where((l) => l.transactionId == t.id))
                      '${names[l.schemeCode]?.name ?? l.schemeCode}: '
                          '${CurrencyFormatter.formatPaise(l.amountPaise)} @ '
                          '${(l.navMicro / 1e6).toStringAsFixed(4)}'
                  ].join('\n'),
                  menu: IconButton(
                    tooltip: 'Delete',
                    icon: const Icon(Icons.delete_outline_rounded, size: 20),
                    onPressed: () => _deleteContribution(context, ref, t.id),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _row(String k, String v) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 2),
        child: Row(children: [
          Expanded(child: Text(k, style: AppTypography.bodySmall)),
          Text(v, style: AppTypography.bodySmall),
        ]),
      );

  Future<void> _refresh(BuildContext context, WidgetRef ref) async {
    final m = ScaffoldMessenger.of(context);
    try {
      await ref.read(npsServiceProvider).refreshNavs();
      m.showSnackBar(const SnackBar(content: Text('NAVs updated.')));
    } catch (_) {
      m.showSnackBar(
          const SnackBar(content: Text('Could not reach the NAV service.')));
    }
  }

  Future<void> _deleteContribution(
      BuildContext context, WidgetRef ref, int txnId) async {
    final ok = await _confirm(context, 'Delete this contribution?');
    if (ok) {
      await ref.read(npsServiceProvider).deleteContribution(itemId, txnId);
    }
  }

  Future<void> _delete(
      BuildContext context, WidgetRef ref, FinancialItem item) async {
    final nav = Navigator.of(context);
    if (!await _confirm(
        context, 'Delete ${item.name} and all its contributions?')) {
      return;
    }
    await ref
        .read(databaseProvider)
        .financialItemsDao
        .deleteHoldingCascade(item.id);
    nav.pop();
  }
}

Future<bool> _confirm(BuildContext context, String text) async =>
    await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        content: Text(text),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(c, false),
              child: const Text('Cancel')),
          TextButton(
              onPressed: () => Navigator.pop(c, true),
              child: const Text('Delete')),
        ],
      ),
    ) ??
    false;

/// Amount, date, and the NAV for each scheme on that date. NAVs are fetched
/// for the date and can be typed in if the service is unreachable.
class _ContributionDialog extends ConsumerStatefulWidget {
  final int itemId;
  final Map<String, int> split;
  final Map<String, String> names;
  const _ContributionDialog(
      {required this.itemId, required this.split, required this.names});

  @override
  ConsumerState<_ContributionDialog> createState() => _ContributionState();
}

class _ContributionState extends ConsumerState<_ContributionDialog> {
  final _amount = TextEditingController();
  late final _navs = {
    for (final c in widget.split.keys) c: TextEditingController()
  };
  DateTime _date = DateTime.now();
  bool _loading = false, _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadNavs();
  }

  @override
  void dispose() {
    _amount.dispose();
    for (final c in _navs.values) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _loadNavs() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    final client = ref.read(npsServiceProvider).client;
    var failed = false;
    await Future.wait([
      for (final e in _navs.entries)
        () async {
          e.value.clear();
          try {
            final n = await client.navOn(e.key, _date);
            if (n != null) e.value.text = (n / 1e6).toStringAsFixed(4);
          } catch (_) {
            failed = true;
          }
        }()
    ]);
    if (!mounted) return;
    setState(() {
      _loading = false;
      if (failed) {
        _error = 'Could not fetch NAVs. Check the internet, or type them in.';
      }
    });
  }

  Future<void> _pickDate() async {
    final d = await showDatePicker(
        context: context,
        initialDate: _date,
        firstDate: DateTime(2009),
        lastDate: DateTime.now());
    if (d != null) {
      _date = d;
      await _loadNavs();
    }
  }

  Future<void> _save() async {
    final amount = FinancialPrecision.rupeesToPaise(
        double.tryParse(_amount.text.trim()) ?? 0);
    final navs = <String, int>{};
    for (final e in _navs.entries) {
      final v = double.tryParse(e.value.text.trim());
      if (v == null || v <= 0) {
        setState(() => _error = 'Enter the NAV for every scheme.');
        return;
      }
      navs[e.key] = (v * 1e6).round();
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await ref.read(npsServiceProvider).addContribution(
          itemId: widget.itemId,
          amountPaise: amount,
          date: DateTime(_date.year, _date.month, _date.day),
          navs: navs);
      if (mounted) Navigator.pop(context);
    } catch (e) {
      setState(() {
        _saving = false;
        _error = '$e'.replaceFirst('Invalid argument(s): ', '');
      });
    }
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        title: const Text('Add contribution'),
        content: SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            TextField(
              controller: _amount,
              autofocus: true,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'[0-9.]'))
              ],
              decoration: const InputDecoration(
                  labelText: 'Amount (₹)', prefixText: '₹ '),
            ),
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(DateFormatter.formatDate(_date)),
              trailing: const Icon(Icons.calendar_today_rounded, size: 18),
              onTap: _pickDate,
            ),
            if (_loading) const LinearProgressIndicator(),
            for (final e in _navs.entries)
              Padding(
                padding: const EdgeInsets.only(top: AppSpacing.md),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(widget.names[e.key] ?? e.key,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.bodySmall),
                    TextField(
                      controller: e.value,
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      decoration: InputDecoration(
                          labelText: 'NAV (${widget.split[e.key]}%)'),
                    ),
                  ],
                ),
              ),
            if (_error != null)
              Padding(
                padding: const EdgeInsets.only(top: AppSpacing.sm),
                child: Text(_error!,
                    style: const TextStyle(color: AppColors.liability)),
              ),
          ]),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel')),
          FilledButton(
              onPressed: _saving ? null : _save,
              child: Text(_saving ? 'Saving…' : 'Save')),
        ],
      );
}
