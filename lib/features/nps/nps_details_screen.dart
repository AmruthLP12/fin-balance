import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/formatting/currency_formatter.dart';
import '../../core/formatting/date_formatter.dart';
import '../../core/providers/database_provider.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_typography.dart';
import '../../core/widgets/entry_ledger.dart'
    show financialYearLabel, financialYearOf;
import '../../core/widgets/fin_card.dart';
import '../../data/nps/nps_service.dart';
import '../../database/app_database.dart';
import '../../database/precision/financial_precision.dart';
import 'nps_form.dart';
import 'nps_import_screen.dart';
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
    final nameMap = {for (final e in names.entries) e.key: e.value.name};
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
            onSelected: (v) => switch (v) {
              'split' => NpsFormScreen.show(context, item: item),
              'import' => Navigator.push(
                  context,
                  MaterialPageRoute<void>(
                      builder: (_) => NpsImportScreen(itemId: item.id))),
              _ => _delete(context, ref, item),
            },
            itemBuilder: (_) => const [
              PopupMenuItem(value: 'split', child: Text('Edit name / split')),
              PopupMenuItem(
                  value: 'import', child: Text('Import statement (PDF)')),
              PopupMenuItem(value: 'delete', child: Text('Delete account')),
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
                const Text('Current value', style: AppTypography.labelSmall),
                const SizedBox(height: 4),
                Text(CurrencyFormatter.formatPaise(item.currentValuationPaise),
                    style: AppTypography.headlineMedium.copyWith(
                        color: AppColors.asset, fontWeight: FontWeight.bold)),
                const SizedBox(height: AppSpacing.sm),
                _row('Invested',
                    CurrencyFormatter.formatPaise(item.initialValuePaise)),
                _row('Gain / loss', CurrencyFormatter.formatPaise(gain)),
                // APY is a fixed pension, not NAV-based: no daily move for it.
                if (!RegExp(r'\bapy\b', caseSensitive: false)
                    .hasMatch(item.name))
                  _dailyRow(ref.watch(npsDailyChangeProvider(item.id)).value),
                if (asOf != null)
                  _row('NAV as of', DateFormatter.formatDate(asOf)),
                if (ref.watch(npsNavSourceProvider).value case final src?
                    when src.isNotEmpty)
                  _row(
                      'NAV source',
                      switch (src) {
                        'service' => 'FinBalance price service',
                        'npsnav-newer' =>
                          'npsnav.in (newer than the price service)',
                        'npsnav-unset' =>
                          'npsnav.in (price service not set up in this build)',
                        _ => 'npsnav.in (price service unavailable)',
                      }),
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
            _row(names[a.schemeCode]?.name ?? a.schemeCode,
                '${percentLabel(a.percent)}%'),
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
          _NpsLedger(
            itemId: itemId,
            txns: txns.toList(),
            lots: lots,
            names: nameMap,
            navs: {for (final e in names.entries) e.key: e.value.navMicro},
            onEdit: (t) => showDialog<void>(
                context: context,
                builder: (_) => _ContributionDialog(
                    itemId: itemId,
                    names: nameMap,
                    editing: t,
                    editLots:
                        lots.where((l) => l.transactionId == t.id).toList())),
            onDelete: (t) => _deleteContribution(context, ref, t.id),
          ),
        ],
      ),
    );
  }

  Widget _dailyRow(({int changePaise, int basePaise, DateTime date})? d) {
    if (d == null) return const SizedBox.shrink();
    final up = d.changePaise >= 0;
    final pct = d.basePaise <= 0 ? 0.0 : d.changePaise * 100 / d.basePaise;
    final color = up ? AppColors.asset : AppColors.liability;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(children: [
        Expanded(
            child: Text(
                'Daily gain / loss (${DateFormatter.formatDate(d.date)})',
                style: AppTypography.bodySmall)),
        Text(
            '${up ? '+' : ''}${CurrencyFormatter.formatPaise(d.changePaise)} '
            '(${up ? '+' : ''}${pct.toStringAsFixed(2)}%)',
            style: AppTypography.bodySmall
                .copyWith(color: color, fontWeight: FontWeight.w600)),
      ]),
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

  /// Set when editing: the contribution and its per-scheme lots.
  final Transaction? editing;
  final List<NpsLot> editLots;
  const _ContributionDialog({
    required this.itemId,
    required this.names,
    this.split = const {},
    this.editing,
    this.editLots = const [],
  });

  @override
  ConsumerState<_ContributionDialog> createState() => _ContributionState();
}

class _ContributionState extends ConsumerState<_ContributionDialog> {
  bool get _edit => widget.editing != null;
  late final Map<String, int> _split = _edit
      ? {
          for (final l in widget.editLots)
            l.schemeCode: l.amountPaise *
                fullPercent ~/
                widget.editLots.fold<int>(0, (a, x) => a + x.amountPaise)
        }
      : widget.split;
  late final _amount = TextEditingController(
      text: _edit ? (widget.editing!.amountPaise / 100).toString() : '');
  late final _navs = {
    for (final c in _split.keys)
      c: TextEditingController(
          text: _edit
              ? (widget.editLots.firstWhere((l) => l.schemeCode == c).navMicro /
                      1e6)
                  .toStringAsFixed(4)
              : '')
  };
  late DateTime _date = widget.editing?.transactionDate ?? DateTime.now();
  bool _loading = false, _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    if (!_edit) _loadNavs();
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
    var missing = 0;
    await Future.wait([
      for (final e in _navs.entries)
        () async {
          e.value.clear();
          try {
            final n = await client.navOn(e.key, _date);
            if (n == null) {
              missing++;
            } else {
              e.value.text = (n / 1e6).toStringAsFixed(4);
            }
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
      } else if (missing > 0) {
        _error = 'No NAV exists on or before this date for '
            '${missing == 1 ? 'a scheme' : '$missing schemes'}: the scheme may '
            'not have started yet. Pick a later date, or type the NAV.';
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
      final day = DateTime(_date.year, _date.month, _date.day);
      final svc = ref.read(npsServiceProvider);
      if (_edit) {
        await svc.updateContribution(
            itemId: widget.itemId,
            transactionId: widget.editing!.id,
            amountPaise: amount,
            date: day,
            navs: navs);
      } else {
        await svc.addContribution(
            itemId: widget.itemId, amountPaise: amount, date: day, navs: navs);
      }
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
        title: Text(_edit ? 'Edit contribution' : 'Add contribution'),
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
                          labelText: 'NAV (${percentLabel(_split[e.key]!)}%)'),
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

enum _Tab { contributions, units, totals }

/// Contributions by financial year (edit / delete each), or the units each
/// scheme holds after every contribution.
class _NpsLedger extends StatefulWidget {
  final int itemId;
  final List<Transaction> txns;
  final List<NpsLot> lots;
  final Map<String, String> names;
  final Map<String, int?> navs; // latest NAV per scheme (x 1,000,000)
  final void Function(Transaction) onEdit;
  final void Function(Transaction) onDelete;
  const _NpsLedger({
    required this.itemId,
    required this.txns,
    required this.lots,
    required this.names,
    required this.navs,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  State<_NpsLedger> createState() => _NpsLedgerState();
}

class _NpsLedgerState extends State<_NpsLedger> {
  _Tab _tab = _Tab.contributions;

  String _units(int micro) => (micro / 1e4).toStringAsFixed(4);

  @override
  Widget build(BuildContext context) {
    final muted = Theme.of(context).brightness == Brightness.dark
        ? AppColors.darkTextMuted
        : AppColors.lightTextMuted;
    final txns = widget.txns.toList()
      ..sort((a, b) {
        final d = b.transactionDate.compareTo(a.transactionDate);
        return d != 0 ? d : b.id.compareTo(a.id);
      });
    final lotsOf = <int, List<NpsLot>>{};
    for (final l in widget.lots) {
      lotsOf.putIfAbsent(l.transactionId, () => []).add(l);
    }
    String name(String code) => widget.names[code] ?? code;

    Widget body;
    if (txns.isEmpty) {
      body = const Text('Nothing recorded yet.');
    } else if (_tab == _Tab.totals) {
      // One card per scheme: money in, units held, and what they are worth now.
      final codes = {for (final l in widget.lots) l.schemeCode}.toList()
        ..sort((a, b) => name(a).compareTo(name(b)));
      Widget line(String k, String v, {Color? color}) => Padding(
            padding: const EdgeInsets.symmetric(vertical: 2),
            child: Row(children: [
              Expanded(child: Text(k, style: AppTypography.bodySmall)),
              Text(v,
                  style: AppTypography.bodySmall
                      .copyWith(color: color, fontWeight: FontWeight.w600)),
            ]),
          );
      body = Column(children: [
        for (final c in codes)
          Builder(builder: (_) {
            final mine = widget.lots.where((l) => l.schemeCode == c);
            final invested = mine.fold<int>(0, (a, l) => a + l.amountPaise);
            final units = mine.fold<int>(0, (a, l) => a + l.unitsMicro);
            final nav = widget.navs[c] ?? mine.last.navMicro;
            final value = valuePaiseFor(units, nav);
            final gain = value - invested;
            return Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.sm),
              child: FinCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(name(c), style: AppTypography.titleMedium),
                    const SizedBox(height: 4),
                    line('Invested', CurrencyFormatter.formatPaise(invested)),
                    line('Units', _units(units)),
                    line('Latest NAV', (nav / 1e6).toStringAsFixed(4)),
                    line('Current value', CurrencyFormatter.formatPaise(value)),
                    line('Gain / loss', CurrencyFormatter.formatPaise(gain),
                        color:
                            gain >= 0 ? AppColors.asset : AppColors.liability),
                  ],
                ),
              ),
            );
          }),
      ]);
    } else if (_tab == _Tab.contributions) {
      final years = <int, List<Transaction>>{};
      for (final t in txns) {
        years.putIfAbsent(financialYearOf(t.transactionDate), () => []).add(t);
      }
      body = Column(children: [
        for (final y in years.keys) ...[
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 8),
            color: muted.withValues(alpha: 0.12),
            child: Row(children: [
              Expanded(
                  child: Text('${financialYearLabel(y)} (${years[y]!.length})',
                      style: AppTypography.labelMedium
                          .copyWith(fontWeight: FontWeight.bold))),
              Text(
                  CurrencyFormatter.formatPaise(
                      years[y]!.fold<int>(0, (a, t) => a + t.amountPaise)),
                  style: AppTypography.labelSmall),
            ]),
          ),
          for (final t in years[y]!)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Row(children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(DateFormatter.formatDate(t.transactionDate),
                          style: AppTypography.bodyMedium),
                      for (final l in lotsOf[t.id] ?? const <NpsLot>[])
                        Text(
                            '${name(l.schemeCode)}: '
                            '${CurrencyFormatter.formatPaise(l.amountPaise)} @ '
                            '${(l.navMicro / 1e6).toStringAsFixed(4)}',
                            style:
                                AppTypography.labelSmall.copyWith(color: muted),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis),
                    ],
                  ),
                ),
                Text(CurrencyFormatter.formatPaise(t.amountPaise),
                    style: AppTypography.titleMedium
                        .copyWith(fontWeight: FontWeight.w600)),
                PopupMenuButton<String>(
                  onSelected: (v) =>
                      v == 'edit' ? widget.onEdit(t) : widget.onDelete(t),
                  itemBuilder: (_) => const [
                    PopupMenuItem(value: 'edit', child: Text('Edit')),
                    PopupMenuItem(value: 'delete', child: Text('Delete')),
                  ],
                ),
              ]),
            ),
        ],
      ]);
    } else {
      // Units after each contribution, per scheme, oldest first for the running total.
      final codes = {for (final l in widget.lots) l.schemeCode}.toList()
        ..sort((a, b) => name(a).compareTo(name(b)));
      final order = txns.reversed.toList();
      body = Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final c in codes) ...[
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 8),
              color: muted.withValues(alpha: 0.12),
              child: Text(name(c),
                  style: AppTypography.labelMedium
                      .copyWith(fontWeight: FontWeight.bold)),
            ),
            Builder(builder: (_) {
              var run = 0;
              final rows = <Widget>[];
              for (final t in order) {
                for (final l in lotsOf[t.id] ?? const <NpsLot>[]) {
                  if (l.schemeCode != c) continue;
                  run += l.unitsMicro;
                  rows.add(Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Row(children: [
                      Expanded(
                          child: Text(
                              DateFormatter.formatDate(t.transactionDate),
                              style: AppTypography.bodySmall)),
                      SizedBox(
                          width: 96,
                          child: Text('+${_units(l.unitsMicro)}',
                              textAlign: TextAlign.end,
                              style: AppTypography.bodySmall)),
                      SizedBox(
                          width: 104,
                          child: Text(_units(run),
                              textAlign: TextAlign.end,
                              style: AppTypography.bodySmall
                                  .copyWith(fontWeight: FontWeight.w600))),
                    ]),
                  ));
                }
              }
              return Column(children: [
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Row(children: [
                    const Spacer(),
                    SizedBox(
                        width: 96,
                        child: Text('Units added',
                            textAlign: TextAlign.end,
                            style: AppTypography.labelSmall
                                .copyWith(color: muted))),
                    SizedBox(
                        width: 104,
                        child: Text('Cumulative',
                            textAlign: TextAlign.end,
                            style: AppTypography.labelSmall
                                .copyWith(color: muted))),
                  ]),
                ),
                ...rows.reversed,
              ]);
            }),
          ],
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SegmentedButton<_Tab>(
          showSelectedIcon: false,
          style: const ButtonStyle(visualDensity: VisualDensity.compact),
          segments: const [
            ButtonSegment(
                value: _Tab.contributions, label: Text('Contributions')),
            ButtonSegment(value: _Tab.units, label: Text('Cumulative')),
            ButtonSegment(value: _Tab.totals, label: Text('Totals')),
          ],
          selected: {_tab},
          onSelectionChanged: (v) => setState(() => _tab = v.first),
        ),
        const SizedBox(height: AppSpacing.sm),
        body,
      ],
    );
  }
}
