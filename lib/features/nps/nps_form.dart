import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/formatting/date_formatter.dart';
import '../../core/providers/database_provider.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_typography.dart';
import '../../data/nps/nps_service.dart';
import '../../database/app_database.dart';
import 'nps_providers.dart';

/// Creates an NPS account, or (with [item]) changes the split used for FUTURE
/// contributions. Old contributions keep the split they were made with.
class NpsFormScreen extends ConsumerStatefulWidget {
  final FinancialItem? item;
  const NpsFormScreen({super.key, this.item});

  static Future<void> show(BuildContext context, {FinancialItem? item}) =>
      Navigator.of(context).push(MaterialPageRoute<void>(
          fullscreenDialog: true, builder: (_) => NpsFormScreen(item: item)));

  @override
  ConsumerState<NpsFormScreen> createState() => _NpsFormScreenState();
}

class _NpsFormScreenState extends ConsumerState<NpsFormScreen> {
  late final _name = TextEditingController(text: widget.item?.name ?? '');
  final _amount = TextEditingController();
  bool _monthly = false;
  DateTime _start = DateTime.now();
  int _posted = 0; // months already added; the start date is then fixed
  final _percents = <String, TextEditingController>{};
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final item = widget.item;
    if (item != null) {
      ref.read(npsServiceProvider).allocation(item.id).then((a) {
        if (!mounted) return;
        setState(() {
          for (final e in a.entries) {
            _percents[e.key] =
                TextEditingController(text: percentLabel(e.value));
          }
        });
      });
    }
    if (item != null) {
      ref.read(npsServiceProvider).monthly(item.id).then((m) {
        if (!mounted || m == null) return;
        setState(() {
          _monthly = true;
          _amount.text = (m.amountPaise / 100)
              .toString()
              .replaceFirst(RegExp(r'\.0$'), '');
          _start = m.start;
          _posted = m.posted;
        });
      });
    }
    // Make sure the scheme list is available for the picker.
    ref.read(npsServiceProvider).refreshNavs().catchError((_) {});
  }

  @override
  void dispose() {
    _name.dispose();
    _amount.dispose();
    for (final c in _percents.values) {
      c.dispose();
    }
    super.dispose();
  }

  /// Percent typed (decimals allowed) in hundredths.
  int _pct(TextEditingController c) =>
      ((double.tryParse(c.text.trim()) ?? 0) * 100).round();
  int get _total => _percents.values.fold(0, (a, c) => a + _pct(c));

  Future<void> _pick() async {
    final chosen = await showModalBottomSheet<NpsScheme>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => _Picker(taken: _percents.keys.toSet()),
    );
    if (chosen != null) {
      setState(() => _percents[chosen.code] = TextEditingController(text: ''));
    }
  }

  Future<void> _save() async {
    final map = {
      for (final e in _percents.entries) e.key: _pct(e.value),
    }..removeWhere((_, v) => v == 0);
    if (_name.text.trim().isEmpty) {
      setState(() => _error = 'Enter a name.');
      return;
    }
    final rupees = double.tryParse(_amount.text.trim()) ?? 0;
    if (_monthly && rupees <= 0) {
      setState(() => _error = 'Enter the monthly amount.');
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final svc = ref.read(npsServiceProvider);
      final item = widget.item;
      int id;
      if (item == null) {
        id = await svc.createAccount(
            profileId: ref.read(activeProfileIdProvider),
            name: _name.text.trim(),
            percents: map);
      } else {
        id = item.id;
        if (_name.text.trim() != item.name) {
          await svc.renameAccount(id, _name.text);
        }
        await svc.saveAllocation(id, map);
      }
      if (_monthly) {
        await svc.setMonthly(id,
            amountPaise: (rupees * 100).round(), start: _start);
        // Fills in the months that are already due; the list updates itself.
        unawaited(svc.postDueMonthly().catchError((_) => 0));
      } else {
        await svc.clearMonthly(id);
      }
      if (mounted) Navigator.of(context).pop();
    } catch (e) {
      if (mounted) {
        setState(() {
          _saving = false;
          _error = '$e'.replaceFirst('Invalid argument(s): ', '');
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final names = {
      for (final s
          in ref.watch(npsSchemesProvider).value ?? const <NpsScheme>[])
        s.code: s.name
    };
    final ok = _total == fullPercent;
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
            icon: const Icon(Icons.close_rounded),
            onPressed: () => Navigator.of(context).pop()),
        title: Text(widget.item == null ? 'Add NPS / APY' : 'Edit NPS / APY'),
      ),
      body: ListView(
        padding: AppSpacing.scrollPadding(context),
        children: [
          TextField(
            controller: _name,
            decoration: const InputDecoration(
              labelText: 'Account name',
              hintText: 'NPS Tier I   or   APY',
              helperText: 'For Atal Pension Yojana (APY) use the name APY',
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          if (widget.item != null)
            const Padding(
              padding: EdgeInsets.only(bottom: AppSpacing.sm),
              child: Text(
                  'A new split applies to contributions you add from now on. '
                  'Past contributions keep the split they were made with.',
                  style: AppTypography.bodySmall),
            ),
          Row(children: [
            const Expanded(
                child: Text('Schemes and split',
                    style: AppTypography.titleMedium)),
            Text('Total ${percentLabel(_total)}%',
                style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: ok ? AppColors.asset : AppColors.liability)),
          ]),
          for (final e in _percents.entries)
            Padding(
              padding: const EdgeInsets.only(top: AppSpacing.sm),
              child: Row(children: [
                Expanded(
                    child: Text(names[e.key] ?? e.key,
                        maxLines: 2, overflow: TextOverflow.ellipsis)),
                const SizedBox(width: AppSpacing.sm),
                SizedBox(
                  width: 84,
                  child: TextField(
                    controller: e.value,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    inputFormatters: [
                      FilteringTextInputFormatter.allow(
                          RegExp(r'^\d{0,3}(\.\d{0,2})?$'))
                    ],
                    decoration: const InputDecoration(suffixText: '%'),
                    onChanged: (_) => setState(() {}),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close_rounded),
                  onPressed: () =>
                      setState(() => _percents.remove(e.key)?.dispose()),
                ),
              ]),
            ),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              icon: const Icon(Icons.add_rounded),
              label: const Text('Add scheme'),
              onPressed: _pick,
            ),
          ),
          const Divider(height: AppSpacing.lg),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Add the same amount every month'),
            subtitle: const Text(
                'For APY or a fixed monthly NPS deduction. It is added '
                'automatically on the same day each month, split as above, '
                "using that day's NAV. Past months are filled in. Needs "
                'internet; it tries again when offline.',
                style: AppTypography.bodySmall),
            value: _monthly,
            onChanged: (v) => setState(() => _monthly = v),
          ),
          if (_monthly) ...[
            TextField(
              controller: _amount,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              inputFormatters: [
                FilteringTextInputFormatter.allow(
                    RegExp(r'^\d{0,9}(\.\d{0,2})?$'))
              ],
              decoration: const InputDecoration(
                  labelText: 'Amount each month', prefixText: '₹ '),
            ),
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('First date'),
              subtitle: Text(_posted > 0
                  ? '${DateFormatter.formatDate(_start)} (already started, cannot change)'
                  : DateFormatter.formatDate(_start)),
              trailing: const Icon(Icons.calendar_today_rounded),
              onTap: _posted > 0
                  ? null
                  : () async {
                      final d = await showDatePicker(
                          context: context,
                          initialDate: _start,
                          firstDate: DateTime(2009),
                          lastDate:
                              DateTime.now().add(const Duration(days: 365)));
                      if (d != null) setState(() => _start = d);
                    },
            ),
          ],
          if (_error != null)
            Text(_error!, style: const TextStyle(color: AppColors.liability)),
          const SizedBox(height: AppSpacing.md),
          FilledButton(
            onPressed: _saving || !ok ? null : _save,
            child: Text(_saving ? 'Saving…' : 'Save'),
          ),
        ],
      ),
    );
  }
}

class _Picker extends ConsumerStatefulWidget {
  final Set<String> taken;
  const _Picker({required this.taken});

  @override
  ConsumerState<_Picker> createState() => _PickerState();
}

class _PickerState extends ConsumerState<_Picker> {
  String _q = '';
  bool _loading = false;
  String? _failed;

  @override
  void initState() {
    super.initState();
    if (ref.read(npsSchemesProvider).value?.isNotEmpty != true) _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _failed = null;
    });
    try {
      await ref.read(npsServiceProvider).refreshNavs();
    } catch (_) {
      _failed = 'Could not load schemes. Check the internet and try again.';
    }
    if (mounted) setState(() => _loading = false);
  }

  @override
  Widget build(BuildContext context) {
    final q = _q.toLowerCase();
    final list = (ref.watch(npsSchemesProvider).value ?? const <NpsScheme>[])
        .where((s) => !widget.taken.contains(s.code))
        .where((s) => s.name.toLowerCase().contains(q))
        .toList();
    final mq = MediaQuery.of(context);
    // Stay below the status bar and above the keyboard.
    final height =
        (mq.size.height - mq.viewInsets.bottom - mq.padding.top - 24) * 0.85;
    return Padding(
      padding: EdgeInsets.only(bottom: mq.viewInsets.bottom),
      child: SizedBox(
        height: height,
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Column(children: [
            TextField(
              autofocus: true,
              decoration: const InputDecoration(
                  prefixIcon: Icon(Icons.search_rounded),
                  hintText: 'Search scheme or fund manager'),
              onChanged: (v) => setState(() => _q = v),
            ),
            if (_loading) const LinearProgressIndicator(),
            Expanded(
              child: list.isEmpty
                  ? Center(
                      child: _failed != null
                          ? Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(_failed!, textAlign: TextAlign.center),
                                TextButton(
                                    onPressed: _load,
                                    child: const Text('Try again')),
                              ],
                            )
                          : Text(_loading ? 'Loading schemes…' : 'No match.'))
                  : ListView.builder(
                      itemCount: list.length,
                      itemBuilder: (_, i) => ListTile(
                        title: Text(list[i].name),
                        onTap: () => Navigator.pop(context, list[i]),
                      ),
                    ),
            ),
          ]),
        ),
      ),
    );
  }
}
