import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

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
  late final _name =
      TextEditingController(text: widget.item?.name ?? 'NPS Tier I');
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
    // Make sure the scheme list is available for the picker.
    ref.read(npsServiceProvider).refreshNavs().catchError((_) {});
  }

  @override
  void dispose() {
    _name.dispose();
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
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final svc = ref.read(npsServiceProvider);
      final item = widget.item;
      if (item == null) {
        await svc.createAccount(
            profileId: ref.read(activeProfileIdProvider),
            name: _name.text.trim(),
            percents: map);
      } else {
        await svc.saveAllocation(item.id, map);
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
        title: Text(widget.item == null ? 'Add NPS' : 'Change split'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.md),
        children: [
          if (widget.item == null) ...[
            TextField(
              controller: _name,
              decoration: const InputDecoration(labelText: 'Account name'),
            ),
            const SizedBox(height: AppSpacing.md),
          ] else
            const Padding(
              padding: EdgeInsets.only(bottom: AppSpacing.sm),
              child: Text(
                  'Applies to contributions you add from now on. Past '
                  'contributions keep the split they were made with.',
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
