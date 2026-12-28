import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/providers/stock_providers.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/empty_state_view.dart';
import '../../../core/widgets/fin_card.dart';
import 'stock_trade_screen.dart';

/// Search NSE and BSE stocks and ETFs by symbol or name; tapping one opens the buy form.
class StockSearchScreen extends ConsumerStatefulWidget {
  const StockSearchScreen({super.key});

  @override
  ConsumerState<StockSearchScreen> createState() => _StockSearchScreenState();
}

class _StockSearchScreenState extends ConsumerState<StockSearchScreen> {
  final _controller = TextEditingController();
  Timer? _debounce;
  String _query = '';

  @override
  void dispose() {
    _controller.dispose();
    _debounce?.cancel();
    super.dispose();
  }

  void _onChanged(String text) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 400), () {
      if (mounted) setState(() => _query = text.trim());
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Stocks & ETFs')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: TextField(
              controller: _controller,
              onChanged: _onChanged,
              autofocus: true,
              decoration: const InputDecoration(
                hintText: 'Search by symbol or name (e.g. TCS, Reliance)...',
                prefixIcon: Icon(Icons.search_rounded),
              ),
            ),
          ),
          Expanded(child: _results()),
        ],
      ),
    );
  }

  Widget _results() {
    if (!ref.watch(stockPriceClientProvider).configured) {
      return const EmptyStateView(
        icon: Icons.cloud_off_rounded,
        title: 'Price service not set up',
        description:
            'This build has no price service, so stocks cannot be searched.',
      );
    }
    if (_query.length < 2) {
      return const EmptyStateView(
        icon: Icons.manage_search_rounded,
        title: 'Search NSE and BSE stocks and ETFs',
        description:
            'Type at least 2 characters of the symbol or company name. Prices are end-of-day closes.',
      );
    }
    return ref.watch(stockSearchProvider(_query)).when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (_, __) => EmptyStateView(
            icon: Icons.cloud_off_rounded,
            title: 'Search Error',
            description:
                'Could not reach the price service. Please check your connection.',
            actionLabel: 'Retry',
            onAction: () => ref.invalidate(stockSearchProvider(_query)),
          ),
          data: (hits) => hits.isEmpty
              ? EmptyStateView(
                  icon: Icons.search_off_rounded,
                  title: 'No Stocks Found',
                  description: 'Nothing matches "$_query".',
                )
              : ListView.separated(
                  padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.md, vertical: AppSpacing.sm),
                  itemCount: hits.length,
                  separatorBuilder: (_, __) =>
                      const SizedBox(height: AppSpacing.sm),
                  itemBuilder: (context, i) {
                    final h = hits[i];
                    return FinCard(
                      onTap: () async {
                        final saved = await Navigator.of(context).push<bool>(
                            MaterialPageRoute(
                                builder: (_) => StockTradeScreen(
                                    symbol: h.symbol, name: h.name)));
                        if (saved == true && context.mounted) {
                          Navigator.of(context).pop();
                        }
                      },
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(h.symbol,
                              style: AppTypography.titleMedium
                                  .copyWith(fontWeight: FontWeight.w700)),
                          if (h.name.isNotEmpty)
                            Text(h.name, style: AppTypography.labelSmall),
                        ],
                      ),
                    );
                  },
                ),
        );
  }
}
