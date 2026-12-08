import 'package:flutter/material.dart';
import '../../../app/app_scope.dart';
import '../../../app/theme/app_theme.dart';
import '../../../core/constants/stock_catalog.dart';
import '../../../core/money/money.dart';
import '../../../data/models/stock_quote.dart';
import '../../shared/widgets/price_flash_text.dart';

/// Individual holding row displaying quantity, avg cost, live LTP, current
/// value, and real-time P&L (₹ and %).
class HoldingRow extends StatelessWidget {
  const HoldingRow({
    super.key,
    required this.symbol,
    required this.onTap,
  });

  final String symbol;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final services = AppScope.of(context);
    final portfolio = services.portfolioStore;
    final feed = services.marketFeed;
    final stock = StockCatalog.bySymbol(symbol);

    return RepaintBoundary(
      child: ValueListenableBuilder<StockQuote>(
        valueListenable: feed.quoteListenable(symbol),
        builder: (context, quote, _) {
          final holding = portfolio.holdingFor(symbol);
          if (holding == null) return const SizedBox.shrink();

          final currentValue = holding.currentValue(quote.ltp);
          final pnl = holding.pnl(quote.ltp);
          final pnlBps = holding.pnlBasisPoints(quote.ltp);
          final pnlColor = AppTheme.directionalColor(pnl.paise);

          return Material(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(12),
            child: InkWell(
              onTap: onTap,
              borderRadius: BorderRadius.circular(12),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.border, width: 0.9),
                ),
                child: Column(
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Text(
                                    stock.symbol,
                                    style: const TextStyle(
                                      fontSize: 15.5,
                                      fontWeight: FontWeight.w800,
                                      color: AppColors.textPrimary,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 6,
                                      vertical: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color: AppColors.surfaceElevated,
                                      borderRadius: BorderRadius.circular(4),
                                    ),
                                    child: Text(
                                      '${holding.quantity} qty',
                                      style: AppTheme.tabular(
                                        const TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w700,
                                          color: AppColors.accent,
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 3),
                              Text(
                                'Avg ${holding.avgCost.format()} · Inv ${holding.investedAmount.format()}',
                                overflow: TextOverflow.ellipsis,
                                style: AppTheme.tabular(
                                  const TextStyle(
                                    fontSize: 12,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 10),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              '${pnl.format(showPlus: true)} (${Money.formatBasisPoints(pnlBps)})',
                              style: AppTheme.tabular(
                                TextStyle(
                                  fontSize: 14.5,
                                  fontWeight: FontWeight.w800,
                                  color: pnlColor,
                                ),
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              'Val ${currentValue.format()}',
                              style: AppTheme.tabular(
                                const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    const Divider(height: 1),
                    const SizedBox(height: 6),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          stock.companyName,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 11.5,
                            color: AppColors.textMuted,
                          ),
                        ),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Text(
                              'LTP ',
                              style: TextStyle(
                                fontSize: 11.5,
                                color: AppColors.textMuted,
                              ),
                            ),
                            PriceFlashBadge(
                              quote: quote,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 5,
                                vertical: 1,
                              ),
                              textStyle: const TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
