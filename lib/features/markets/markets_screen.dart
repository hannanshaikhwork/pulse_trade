import 'package:flutter/material.dart';
import '../../app/app_scope.dart';
import '../../app/theme/app_theme.dart';
import '../../core/constants/stock_catalog.dart';
import '../shell/widgets/feed_settings_sheet.dart';
import '../trade/order_ticket_screen.dart';
import 'widgets/market_ticker_row.dart';

/// Continuously updating market overview surface for all 10 NSE stocks.
class MarketsScreen extends StatelessWidget {
  const MarketsScreen({
    super.key,
    required this.onNavigateToHoldings,
  });

  final VoidCallback onNavigateToHoldings;

  @override
  Widget build(BuildContext context) {
    final feed = AppScope.of(context).marketFeed;

    return Column(
      children: [
        // Live Feed Quick-Control Strip
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: const BoxDecoration(
            color: AppColors.surface,
            border: Border(
              bottom: BorderSide(color: AppColors.border, width: 1),
            ),
          ),
          child: ValueListenableBuilder<double>(
            valueListenable: feed.ticksPerSecondPerStock,
            builder: (context, rate, _) {
              final totalRate = (rate * StockCatalog.all.length).round();
              return Row(
                children: [
                  const Text(
                    'NSE 10 · LIVE',
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.7,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    '$totalRate ticks/s',
                    style: AppTheme.tabular(
                      const TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: AppColors.accent,
                      ),
                    ),
                  ),
                  const Spacer(),
                  _QuickRateButton(
                    label: '1.5x',
                    active: (rate - 1.5).abs() < 0.1,
                    onTap: () => feed.setTicksPerSecondPerStock(1.5),
                  ),
                  const SizedBox(width: 6),
                  _QuickRateButton(
                    label: '5x',
                    active: (rate - 5.0).abs() < 0.1,
                    onTap: () => feed.setTicksPerSecondPerStock(5.0),
                  ),
                  const SizedBox(width: 6),
                  _QuickRateButton(
                    label: '10x',
                    active: (rate - 10.0).abs() < 0.1,
                    onTap: () => feed.setTicksPerSecondPerStock(10.0),
                  ),
                  const SizedBox(width: 6),
                  IconButton(
                    tooltip: 'Feed Settings',
                    visualDensity: VisualDensity.compact,
                    onPressed: () => FeedSettingsSheet.show(context),
                    icon: const Icon(
                      Icons.tune,
                      size: 18,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              );
            },
          ),
        ),

        // Live 10-Stock List
        Expanded(
          child: ListView.separated(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 84),
            itemCount: StockCatalog.symbols.length,
            separatorBuilder: (_, _) => const SizedBox(height: 8),
            itemBuilder: (context, index) {
              final symbol = StockCatalog.symbols[index];
              return MarketTickerRow(
                key: ValueKey('market_$symbol'),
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
  }
}

class _QuickRateButton extends StatelessWidget {
  const _QuickRateButton({
    required this.label,
    required this.active,
    required this.onTap,
  });

  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(6),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: active
              ? AppColors.accent.withValues(alpha: 0.18)
              : AppColors.surfaceElevated,
          borderRadius: BorderRadius.circular(6),
          border: Border.all(
            color: active ? AppColors.accent : AppColors.border,
          ),
        ),
        child: Text(
          label,
          style: AppTheme.tabular(
            TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              color: active ? AppColors.accent : AppColors.textSecondary,
            ),
          ),
        ),
      ),
    );
  }
}
