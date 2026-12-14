import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_typography.dart';
import '../../core/widgets/empty_state_view.dart';
import '../../core/widgets/fin_card.dart';
import '../../core/widgets/open_link.dart';
import '../../data/vault/vault_service.dart';

const vaultCategories = [
  'Mutual funds',
  'Stocks',
  'NPS',
  'Loans',
  'Bank',
  'Other',
];

/// Saved logins behind fingerprint / face / phone PIN. Screenshots are blocked
/// while it is open and it locks again when the app goes to the background.
class VaultScreen extends StatefulWidget {
  const VaultScreen({super.key, VaultService? service, this.unlock})
      : _service = service;

  final VaultService? _service;

  /// Replaced in tests.
  final Future<bool> Function()? unlock;

  @override
  State<VaultScreen> createState() => _VaultScreenState();
}

class _VaultScreenState extends State<VaultScreen> with WidgetsBindingObserver {
  late final VaultService _service = widget._service ?? VaultService();
  List<VaultEntry>? _entries; // null = locked
  final _shown = <String>{}; // '<id>:u' / '<id>:p' currently revealed
  Timer? _hideTimer;
  Timer? _clipTimer;
  String? _error;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    VaultService.secureScreen(true);
    _unlock();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _hideTimer?.cancel();
    _clipTimer?.cancel();
    VaultService.secureScreen(false);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused && _entries != null) _lock();
  }

  void _lock() => setState(() {
        _entries = null;
        _shown.clear();
      });

  Future<void> _unlock() async {
    setState(() => _error = null);
    final ok = await (widget.unlock ?? VaultService.unlock)();
    if (!mounted) return;
    if (!ok) {
      setState(() => _error =
          'Could not unlock. Set a screen lock or fingerprint on your phone, then try again.');
      return;
    }
    try {
      final list = await _service.load();
      if (mounted) setState(() => _entries = list);
    } catch (_) {
      if (mounted) {
        setState(() => _error =
            'The saved logins could not be read (the key may have been reset).');
      }
    }
  }

  Future<void> _persist() async {
    await _service.save(_entries!);
    if (mounted) setState(() {});
  }

  void _toggle(String key) {
    setState(() => _shown.contains(key) ? _shown.remove(key) : _shown.add(key));
    _hideTimer?.cancel();
    _hideTimer = Timer(const Duration(seconds: 15), () {
      if (mounted) setState(_shown.clear);
    });
  }

  void _copy(String what, String value) {
    Clipboard.setData(ClipboardData(text: value));
    _clipTimer?.cancel();
    _clipTimer = Timer(const Duration(seconds: 30),
        () => Clipboard.setData(const ClipboardData(text: '')));
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text('$what copied. It clears from the clipboard in 30 s.')));
  }

  Future<void> _edit([VaultEntry? old]) async {
    final e = old ??
        VaultEntry(
            id: DateTime.now().microsecondsSinceEpoch.toString(), name: '');
    final result = await Navigator.push<bool>(
        context,
        MaterialPageRoute(
            fullscreenDialog: true, builder: (_) => _EntryDialog(entry: e)));
    if (result != true) return;
    if (old == null) _entries!.add(e);
    await _persist();
  }

  Future<void> _delete(VaultEntry e) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Delete this login?'),
        content: Text(e.name),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(c, false),
              child: const Text('Cancel')),
          TextButton(
              onPressed: () => Navigator.pop(c, true),
              child: const Text('Delete')),
        ],
      ),
    );
    if (ok != true) return;
    _entries!.remove(e);
    await _persist();
  }

  @override
  Widget build(BuildContext context) {
    final entries = _entries;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Saved logins'),
        actions: [
          if (entries != null)
            IconButton(
              tooltip: 'Lock',
              icon: const Icon(Icons.lock_outline),
              onPressed: _lock,
            ),
        ],
      ),
      floatingActionButton: entries == null
          ? null
          : FloatingActionButton(
              onPressed: _edit, child: const Icon(Icons.add)),
      body: entries == null
          ? _locked()
          : entries.isEmpty
              ? const EmptyStateView(
                  icon: Icons.key_outlined,
                  title: 'No saved logins',
                  description:
                      'Tap + to keep a username and password for your MF, stocks, NPS or loan sites. They are encrypted on this phone only.')
              : ListView(
                  padding: AppSpacing.scrollPadding(context, bottom: 88),
                  children: [for (final e in entries) _card(e)],
                ),
    );
  }

  Widget _locked() => Center(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.xxl),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.lock_outline, size: 56),
              const SizedBox(height: AppSpacing.lg),
              Text(_error ?? 'Locked', textAlign: TextAlign.center),
              const SizedBox(height: AppSpacing.lg),
              FilledButton.icon(
                onPressed: _unlock,
                icon: const Icon(Icons.fingerprint),
                label: const Text('Unlock'),
              ),
            ],
          ),
        ),
      );

  Widget _card(VaultEntry e) => Padding(
        padding: const EdgeInsets.only(bottom: AppSpacing.sm),
        child: FinCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(children: [
                Expanded(child: Text(e.name, style: AppTypography.titleMedium)),
                Text(e.category, style: AppTypography.bodySmall),
                IconButton(
                    tooltip: 'Edit',
                    icon: const Icon(Icons.edit_outlined),
                    onPressed: () => _edit(e)),
                IconButton(
                    tooltip: 'Delete',
                    icon: const Icon(Icons.delete_outline),
                    onPressed: () => _delete(e)),
              ]),
              if (e.url.isNotEmpty)
                InkWell(
                  onTap: () => openLink(context,
                      e.url.contains('://') ? e.url : 'https://${e.url}'),
                  child: Text(e.url,
                      style: AppTypography.bodySmall
                          .copyWith(decoration: TextDecoration.underline)),
                ),
              _secret(e, 'u', 'Username', e.username),
              _secret(e, 'p', 'Password', e.password),
              if (e.notes.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: AppSpacing.xs),
                  child: Text(e.notes, style: AppTypography.bodySmall),
                ),
            ],
          ),
        ),
      );

  Widget _secret(VaultEntry e, String f, String label, String value) {
    if (value.isEmpty) return const SizedBox.shrink();
    final key = '${e.id}:$f';
    final shown = _shown.contains(key);
    return Row(children: [
      SizedBox(width: 76, child: Text(label, style: AppTypography.bodySmall)),
      Expanded(
        child: Text(shown ? value : '••••••••',
            key: ValueKey('vault-$key'), style: AppTypography.bodyMedium),
      ),
      IconButton(
        tooltip: shown ? 'Hide $label' : 'Show $label',
        icon: Icon(
            shown ? Icons.visibility_off_outlined : Icons.visibility_outlined),
        onPressed: () => _toggle(key),
      ),
      IconButton(
        tooltip: 'Copy $label',
        icon: const Icon(Icons.copy_outlined),
        onPressed: () => _copy(label, value),
      ),
    ]);
  }
}

class _EntryDialog extends StatefulWidget {
  const _EntryDialog({required this.entry});
  final VaultEntry entry;

  @override
  State<_EntryDialog> createState() => _EntryDialogState();
}

class _EntryDialogState extends State<_EntryDialog> {
  late final _name = TextEditingController(text: widget.entry.name);
  late final _url = TextEditingController(text: widget.entry.url);
  late final _user = TextEditingController(text: widget.entry.username);
  late final _pass = TextEditingController(text: widget.entry.password);
  late final _notes = TextEditingController(text: widget.entry.notes);
  late String _category = widget.entry.category;
  bool _hide = true;

  @override
  void dispose() {
    for (final c in [_name, _url, _user, _pass, _notes]) {
      c.dispose();
    }
    super.dispose();
  }

  void _save() {
    if (_name.text.trim().isEmpty) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Enter a name')));
      return;
    }
    widget.entry
      ..name = _name.text.trim()
      ..category = _category
      ..url = _url.text.trim()
      ..username = _user.text.trim()
      ..password = _pass.text
      ..notes = _notes.text.trim();
    Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    const gap = SizedBox(height: AppSpacing.lg);
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.entry.name.isEmpty ? 'Add login' : 'Edit login'),
      ),
      body: ListView(
        padding: AppSpacing.scrollPadding(context,
            bottom: AppSpacing.xxl, side: AppSpacing.lg),
        children: [
          const SizedBox(height: AppSpacing.sm),
          TextField(
              controller: _name,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(
                  labelText: 'Name', border: OutlineInputBorder())),
          gap,
          DropdownButtonFormField<String>(
            initialValue: _category,
            decoration: const InputDecoration(
                labelText: 'For', border: OutlineInputBorder()),
            items: [
              for (final c in vaultCategories)
                DropdownMenuItem(value: c, child: Text(c))
            ],
            onChanged: (v) => _category = v ?? _category,
          ),
          gap,
          TextField(
              controller: _url,
              keyboardType: TextInputType.url,
              autocorrect: false,
              decoration: const InputDecoration(
                  labelText: 'Website (URL)', border: OutlineInputBorder())),
          gap,
          TextField(
              controller: _user,
              autocorrect: false,
              decoration: const InputDecoration(
                  labelText: 'Username', border: OutlineInputBorder())),
          gap,
          TextField(
            controller: _pass,
            obscureText: _hide,
            autocorrect: false,
            enableSuggestions: false,
            decoration: InputDecoration(
              labelText: 'Password',
              border: const OutlineInputBorder(),
              suffixIcon: IconButton(
                tooltip: _hide ? 'Show password' : 'Hide password',
                icon: Icon(_hide
                    ? Icons.visibility_outlined
                    : Icons.visibility_off_outlined),
                onPressed: () => setState(() => _hide = !_hide),
              ),
            ),
          ),
          gap,
          TextField(
              controller: _notes,
              minLines: 3,
              maxLines: 6,
              decoration: const InputDecoration(
                  labelText: 'Notes', border: OutlineInputBorder())),
          const SizedBox(height: AppSpacing.xxl),
          FilledButton(onPressed: _save, child: const Text('Save')),
        ],
      ),
    );
  }
}
