import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/formatting/currency_formatter.dart';
import '../../core/formatting/date_formatter.dart';
import '../../core/providers/database_provider.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_typography.dart';
import '../../core/widgets/fin_card.dart';
import '../../data/cas/cas_pdf_text.dart';
import '../../data/nps/nps_statement.dart';
import '../../database/app_database.dart';
import 'nps_providers.dart';

/// Imports contributions from an NPS Transaction Statement PDF into an NPS
/// account the user already added. The PDF is read on this device only.
class NpsImportScreen extends ConsumerStatefulWidget {
  /// The account to import into; null lets the user choose.
  final int? itemId;
  const NpsImportScreen({super.key, this.itemId});

  @override
  ConsumerState<NpsImportScreen> createState() => _NpsImportScreenState();
}

class _NpsImportScreenState extends ConsumerState<NpsImportScreen> {
  List<FinancialItem> _accounts = [];
  int? _itemId;
  Map<String, String> _options = {}; // account scheme code -> name
  List<NpsStmtScheme>? _stmt;
  final _map = <String, String?>{}; // statement scheme name -> code (or skip)
  bool _busy = false;
  String? _error;
  String? _done;

  @override
  void initState() {
    super.initState();
    _itemId = widget.itemId;
    _load();
  }

  Future<void> _load() async {
    final db = ref.read(databaseProvider);
    final profile = ref.read(activeProfileIdProvider);
    final list = await db.financialItemsDao.getItemsBySubType(profile, 'nps');
    if (!mounted) return;
    _accounts = list;
    if (!list.any((a) => a.id == _itemId)) {
      _itemId = list.isEmpty ? null : list.first.id;
    }
    await _loadOptions();
  }

  Future<void> _loadOptions() async {
    final id = _itemId;
    if (id == null) return setState(() => _options = {});
    final codes = (await ref.read(npsServiceProvider).allocation(id)).keys;
    final names = {
      for (final s in await ref
          .read(databaseProvider)
          .select(ref.read(databaseProvider).npsSchemes)
          .get())
        s.code: s.name
    };
    if (!mounted) return;
    setState(() {
      _options = {for (final c in codes) c: names[c] ?? c};
      _stmt = null;
      _map.clear();
      _done = null;
    });
  }

  static const _common = {
    'PENSION',
    'FUND',
    'SCHEME',
    'CENTRAL',
    'GOVT',
    'NPS',
    'TRUST',
    'TIER'
  };

  /// A first guess: the account scheme run by the same fund manager.
  void _guess() {
    final used = <String>{};
    _map.clear();
    for (final s in _stmt!) {
      final words = RegExp(r'[A-Za-z]{3,}')
          .allMatches(s.name.toUpperCase())
          .map((m) => m.group(0)!)
          .where((w) => !_common.contains(w));
      String? pick;
      for (final o in _options.entries) {
        if (!used.contains(o.key) &&
            words.any((w) => o.value.toUpperCase().contains(w))) {
          pick = o.key;
          break;
        }
      }
      if (pick != null) used.add(pick);
      _map[s.name] = pick;
    }
  }

  Future<void> _pick() async {
    final picked = await FilePicker.pickFile(
        type: FileType.custom, allowedExtensions: ['pdf']);
    final path = picked?.path;
    if (path == null) return;
    final bytes = await File(path).readAsBytes();
    setState(() {
      _busy = true;
      _error = null;
      _done = null;
      _stmt = null;
    });
    try {
      String? password;
      String text;
      while (true) {
        try {
          text = casTextFromPdf(bytes, password: password);
          break;
        } on CasPasswordException {
          if (!mounted) return;
          password = await _askPassword(retry: password != null);
          if (password == null) {
            setState(() => _busy = false);
            return;
          }
        }
      }
      final schemes = parseNpsStatement(text);
      if (schemes.isEmpty || schemes.every((s) => s.rows.isEmpty)) {
        throw const FormatException(
            'No NPS transactions found. Is this an NPS Transaction Statement?');
      }
      setState(() {
        _stmt = schemes;
        _guess();
      });
    } catch (e) {
      setState(() => _error = e is FormatException
          ? e.message
          : 'Could not read the statement: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<String?> _askPassword({required bool retry}) {
    final c = TextEditingController();
    return showDialog<String>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('PDF password'),
        content: TextField(
          controller: c,
          obscureText: true,
          autofocus: true,
          decoration: InputDecoration(
            helperText: 'Used only to open the file on this device.',
            errorText: retry ? 'Wrong password' : null,
          ),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel')),
          FilledButton(
              onPressed: () => Navigator.pop(context, c.text),
              child: const Text('Open')),
        ],
      ),
    );
  }

  List<NpsImportEntry> get _entries =>
      _stmt == null ? [] : groupStatement(_stmt!, _map);

  Future<void> _import() async {
    setState(() => _busy = true);
    try {
      final r =
          await ref.read(npsServiceProvider).importEntries(_itemId!, _entries);
      setState(() {
        _stmt = null;
        _done = 'Imported ${r.imported} contributions'
            '${r.duplicates > 0 ? ' (${r.duplicates} already there, skipped)' : ''}.';
      });
    } catch (e) {
      setState(() => _error = 'Import failed: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _help() => showDialog<void>(
        context: context,
        builder: (_) => AlertDialog(
          title: const Text('How the NPS import works'),
          content: const SingleChildScrollView(
            child: Text(
              '1. First add your NPS account (Deposits → NPS) and choose its '
              'schemes and percentages.\n\n'
              '2. Download your "Transaction Statement" for Tier I from your '
              'NPS record keeper (CRA) website or app. For your full history, '
              'pick a period that starts at your registration date.\n\n'
              '3. Choose the account here, then select the PDF and type its '
              'password. The file is read on this phone only; nothing is '
              'uploaded.\n\n'
              '4. The statement lists each scheme by its own name, which can '
              'differ from the names in your account. For each one, choose '
              'which of your account\'s schemes it belongs to (or Skip). We '
              'make a first guess from the fund manager.\n\n'
              '5. The amount, date, NAV and units of every contribution come '
              'from the statement, so your units match it exactly.\n\n'
              'Good to know:\n'
              '• Importing the same statement twice is safe: contributions '
              'already there are skipped.\n'
              '• Units you held before the statement\'s first date have no '
              'amount in it, so they are not imported. Use a longer period '
              'to include them.\n'
              '• Withdrawals and other debits are ignored.\n'
              '• Your split for future contributions is not changed.',
            ),
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Got it')),
          ],
        ),
      );

  @override
  Widget build(BuildContext context) {
    final entries = _entries;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Import NPS statement'),
        actions: [
          IconButton(
            tooltip: 'How does this work?',
            icon: const Icon(Icons.help_outline_rounded),
            onPressed: _help,
          ),
        ],
      ),
      bottomNavigationBar: _stmt == null
          ? null
          : SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.md),
                child: FilledButton(
                  onPressed: _busy || entries.isEmpty ? null : _import,
                  child: Text('Import ${entries.length} contributions'),
                ),
              ),
            ),
      body: Stack(children: [
        ListView(
          padding: AppSpacing.scrollPadding(context),
          children: _content(entries),
        ),
        if (_busy)
          const Positioned.fill(
              child: ModalBarrier(color: Colors.black54, dismissible: false)),
        if (_busy) const Center(child: CircularProgressIndicator()),
      ]),
    );
  }

  List<Widget> _content(List<NpsImportEntry> entries) {
    if (_accounts.isEmpty) {
      return const [
        Text('Add an NPS account first (Deposits → NPS), then come back '
            'here to import its contributions.')
      ];
    }
    final stmt = _stmt;
    return [
      const Text(
          'Pick your NPS Transaction Statement PDF. It is read on this '
          'device. Tap ? above to see what happens.',
          style: AppTypography.bodyMedium),
      const SizedBox(height: AppSpacing.md),
      DropdownButtonFormField<int>(
        key: ValueKey(_itemId),
        initialValue: _itemId,
        decoration: const InputDecoration(
            labelText: 'Import into NPS account', border: OutlineInputBorder()),
        items: [
          for (final a in _accounts)
            DropdownMenuItem(value: a.id, child: Text(a.name)),
        ],
        onChanged: _busy
            ? null
            : (v) {
                _itemId = v;
                _loadOptions();
              },
      ),
      const SizedBox(height: AppSpacing.md),
      FilledButton.icon(
        onPressed: _busy || _options.isEmpty ? null : _pick,
        icon: const Icon(Icons.picture_as_pdf_rounded),
        label: const Text('Select statement PDF'),
      ),
      if (_error != null)
        Padding(
          padding: const EdgeInsets.only(top: AppSpacing.md),
          child:
              Text(_error!, style: const TextStyle(color: AppColors.liability)),
        ),
      if (_done != null)
        Padding(
          padding: const EdgeInsets.only(top: AppSpacing.md),
          child: Text(_done!, style: const TextStyle(color: AppColors.asset)),
        ),
      if (stmt != null) ...[
        const SizedBox(height: AppSpacing.md),
        const Text('Match each scheme in the statement to your account',
            style: AppTypography.titleMedium),
        const SizedBox(height: AppSpacing.sm),
        for (final s in stmt)
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.sm),
            child: FinCard(child: _schemeTile(s)),
          ),
        if (entries.isNotEmpty)
          Text(
              '${entries.length} contributions • '
              '${CurrencyFormatter.formatPaise(entries.fold(0, (a, e) => a + e.amountPaise))} • '
              '${DateFormatter.formatDate(entries.first.date)} to '
              '${DateFormatter.formatDate(entries.last.date)}',
              style: AppTypography.bodyMedium),
      ],
    ];
  }

  Widget _schemeTile(NpsStmtScheme s) {
    final total = s.rows.fold<int>(0, (a, r) => a + r.amountPaise);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(s.name, style: AppTypography.titleMedium),
        const SizedBox(height: 4),
        Text(
            '${s.rows.length} contributions • '
            '${CurrencyFormatter.formatPaise(total)}'
            '${s.ignored > 0 ? ' • ${s.ignored} other rows ignored' : ''}',
            style: AppTypography.bodySmall),
        if (s.openingUnitsMicro > 0)
          Text(
              '⚠ Starts with ${(s.openingUnitsMicro / 1e4).toStringAsFixed(4)} '
              'units from before this statement; those are not imported.',
              style: const TextStyle(color: AppColors.warning, fontSize: 12)),
        const SizedBox(height: AppSpacing.sm),
        DropdownButtonFormField<String?>(
          key: ValueKey('${s.name}|${_map[s.name]}'),
          initialValue: _map[s.name],
          isExpanded: true,
          decoration: const InputDecoration(
              labelText: 'Add to', border: OutlineInputBorder()),
          items: [
            const DropdownMenuItem<String?>(
                value: null, child: Text('Skip this scheme')),
            for (final o in _options.entries)
              DropdownMenuItem<String?>(
                  value: o.key,
                  child: Text(o.value, overflow: TextOverflow.ellipsis)),
          ],
          onChanged: (v) => setState(() => _map[s.name] = v),
        ),
      ],
    );
  }
}
