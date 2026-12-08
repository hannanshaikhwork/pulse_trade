import 'package:flutter/material.dart';
import '../../app/app_scope.dart';
import '../../app/theme/app_theme.dart';
import '../../data/services/portfolio_store.dart';
import '../shared/widgets/empty_state_view.dart';
import '../trade/order_ticket_screen.dart';
import 'widgets/holding_row.dart';
import 'widgets/portfolio_summary_card.dart';

class HoldingsScreen extends StatelessWidget {
  const HoldingsScreen({
    super.key,
    required this.onExploreMarkets,
    required this.onNavigateToHoldings,
  });

  final VoidCallback onExploreMarkets;
  final VoidCallback onNavigateToHoldings;

  @override
  Widget build(BuildContext context) {
    final portfolio = AppScope.of(context).portfolioStore;

    return ValueListenableBuilder<List<String>>(
      valueListenable: portfolio.sortedSymbolsNotifier,
      builder: (context, symbols, _) {
        if (symbols.isEmpty) {
          return EmptyStateView(
            icon: Icons.pie_chart_outline,
            title: 'No Holdings Yet',
            subtitle:
                'Place a market Buy order from Watchlists or Markets to build your portfolio and track live P&L.',
            actionLabel: 'Explore Markets',
            onAction: onExploreMarkets,
          );
        }

        return Column(
          children: [
            const PortfolioSummaryCard(),

            // Sort Controls
            ListenableBuilder(
              listenable: portfolio,
              builder: (context, _) {
                return Padding(
                  padding: const EdgeInsets.fromLTRB(14, 4, 14, 8),
                  child: Row(
                    children: [
                      Text(
                        'HOLDINGS (${symbols.length})',
                        style: const TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.7,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      const Spacer(),
                      _SortChip(
                        label: 'P&L',
                        field: HoldingSortField.pnl,
                        activeField: portfolio.sortField,
                        ascending: portfolio.sortAscending,
                        onTap: () => portfolio.setSort(HoldingSortField.pnl),
                      ),
                      const SizedBox(width: 6),
                      _SortChip(
                        label: 'Value',
                        field: HoldingSortField.currentValue,
                        activeField: portfolio.sortField,
                        ascending: portfolio.sortAscending,
                        onTap: () =>
                            portfolio.setSort(HoldingSortField.currentValue),
                      ),
                      const SizedBox(width: 6),
                      _SortChip(
                        label: 'Symbol',
                        field: HoldingSortField.symbol,
                        activeField: portfolio.sortField,
                        ascending: portfolio.sortAscending,
                        onTap: () => portfolio.setSort(HoldingSortField.symbol),
                      ),
                    ],
                  ),
                );
              },
            ),

            // Live Holdings List
            Expanded(
              child: ListView.separated(
                padding: const EdgeInsets.fromLTRB(12, 0, 12, 84),
                itemCount: symbols.length,
                separatorBuilder: (_, _) => const SizedBox(height: 8),
                itemBuilder: (context, index) {
                  final symbol = symbols[index];
                  return HoldingRow(
                    key: ValueKey('holding_$symbol'),
                    symbol: symbol,
                    onTap: () => OrderTicketScreen.open(
                      context,
                      symbol: symbol,
                      onNavigateToHoldings: onNavigateToHoldings,
                    ),
                  );
                },
              ),
            ),
          ],
        );
      },
    );
  }
}

class _SortChip extends StatelessWidget {
  const _SortChip({
    required this.label,
    required this.field,
    required this.activeField,
    required this.ascending,
    required this.onTap,
  });

  final String label;
  final HoldingSortField field;
  final HoldingSortField activeField;
  final bool ascending;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final active = field == activeField;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
        decoration: BoxDecoration(
          color: active
              ? AppColors.accent.withValues(alpha: 0.16)
              : AppColors.surfaceElevated,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: active ? AppColors.accent : AppColors.border,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                color: active ? AppColors.accent : AppColors.textSecondary,
              ),
            ),
            if (active) ...[
              const SizedBox(width: 3),
              Icon(
                ascending ? Icons.arrow_upward : Icons.arrow_downward,
                size: 13,
                color: AppColors.accent,
              ),
            ],
          ],
        ),
      ),
    );
  }
}
