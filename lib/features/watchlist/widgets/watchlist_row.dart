import 'package:flutter/material.dart';
import '../../../app/app_scope.dart';
import '../../../app/theme/app_theme.dart';
import '../../../core/constants/stock_catalog.dart';
import '../../../core/money/money.dart';
import '../../../data/models/stock_quote.dart';
import '../../shared/widgets/price_flash_text.dart';

/// Single stock row inside a watchlist.
///
/// Subscribes only to [symbol]'s isolated [ValueListenable<StockQuote>] so
/// ticks on other symbols never rebuild this row.
class WatchlistRow extends StatelessWidget {
  const WatchlistRow({
    super.key,
    required this.symbol,
    required this.index,
    required this.onTap,
    required this.onRemove,
  });

  final String symbol;
  final int index;
  final VoidCallback onTap;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final feed = AppScope.of(context).marketFeed;
    final stock = StockCatalog.bySymbol(symbol);

    return RepaintBoundary(
      child: Dismissible(
        key: ValueKey('dismiss_$symbol'),
        direction: DismissDirection.endToStart,
        onDismissed: (_) => onRemove(),
        background: Container(
          alignment: Alignment.centerRight,
          padding: const EdgeInsets.only(right: 20),
          color: AppColors.loss.withValues(alpha: 0.2),
          child: const Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Remove',
                style: TextStyle(
                  color: AppColors.lossBright,
                  fontWeight: FontWeight.w700,
                ),
              ),
              SizedBox(width: 6),
              Icon(Icons.delete_outline, color: AppColors.lossBright),
            ],
          ),
        ),
        child: Material(
          color: AppColors.surface,
          child: InkWell(
            onTap: onTap,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
              decoration: const BoxDecoration(
                border: Border(
                  bottom: BorderSide(color: AppColors.divider, width: 1),
                ),
              ),
              child: Row(
                children: [
                  ReorderableDragStartListener(
                    index: index,
                    child: const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 4, vertical: 6),
                      child: Icon(
                        Icons.drag_indicator,
                        size: 20,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Text(
                              stock.symbol,
                              style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                                color: AppColors.textPrimary,
                              ),
                            ),
                            const SizedBox(width: 6),
                            const Text(
                              'NSE',
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w600,
                                color: AppColors.textMuted,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 2),
                        Text(
                          stock.companyName,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  ValueListenableBuilder<StockQuote>(
                    valueListenable: feed.quoteListenable(symbol),
                    builder: (context, quote, _) {
                      final changeColor = AppTheme.directionalColor(
                        quote.change.paise,
                      );
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          PriceFlashBadge(
                            quote: quote,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${quote.change.format(showPlus: true)} (${Money.formatBasisPoints(quote.changeBasisPoints)})',
                            style: AppTheme.tabular(
                              TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w600,
                                color: changeColor,
                              ),
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                  const SizedBox(width: 4),
                  IconButton(
                    tooltip: 'Remove $symbol',
                    visualDensity: VisualDensity.compact,
                    onPressed: onRemove,
                    icon: const Icon(
                      Icons.close,
                      size: 18,
                      color: AppColors.textMuted,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
