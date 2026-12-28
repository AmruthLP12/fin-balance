import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/providers/database_provider.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/fin_card.dart';
import '../../settings/widgets/support_developer_card.dart';

/// One gentle, dismissible request for support. It appears once, about two
/// weeks after the app was first opened, and never again after the user taps
/// either button. Nothing is sent anywhere; the state lives in app settings.
class SupportPromptCard extends ConsumerStatefulWidget {
  const SupportPromptCard({super.key});

  static const wait = Duration(days: 14);

  @override
  ConsumerState<SupportPromptCard> createState() => _SupportPromptCardState();
}

class _SupportPromptCardState extends ConsumerState<SupportPromptCard> {
  bool _show = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final dao = ref.read(databaseProvider).appSettingsDao;
    if (await dao.getSetting('support_prompt_done') == '1') return;
    final first =
        DateTime.tryParse(await dao.getSetting('support_first_seen') ?? '');
    if (first == null) {
      await dao.setSetting(
          'support_first_seen', DateTime.now().toUtc().toIso8601String());
      return;
    }
    if (DateTime.now().toUtc().difference(first) >= SupportPromptCard.wait &&
        mounted) {
      setState(() => _show = true);
    }
  }

  Future<void> _done() async {
    await ref
        .read(databaseProvider)
        .appSettingsDao
        .setSetting('support_prompt_done', '1');
    if (mounted) setState(() => _show = false);
  }

  Future<void> _support() async {
    await _done();
    if (!mounted) return;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => const SingleChildScrollView(
        padding:
            EdgeInsets.fromLTRB(AppSpacing.md, 0, AppSpacing.md, AppSpacing.xl),
        child: SupportDeveloperCard(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (!_show) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.md),
      child: FinCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Enjoying FinBalance?',
                style: AppTypography.titleMedium),
            const SizedBox(height: AppSpacing.xs),
            const Text(
              'It is free, has no ads, and keeps your data on your phone. If it helps you, you can chip in towards the price service and upkeep. Completely optional. This is shown only once.',
              style: AppTypography.bodySmall,
            ),
            const SizedBox(height: AppSpacing.sm),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton(onPressed: _done, child: const Text('Not now')),
                const SizedBox(width: AppSpacing.sm),
                FilledButton(onPressed: _support, child: const Text('Support')),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
