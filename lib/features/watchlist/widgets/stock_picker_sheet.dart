import 'package:flutter/material.dart';
import '../../../app/app_scope.dart';
import '../../../app/theme/app_theme.dart';
import '../../../core/constants/stock_catalog.dart';
import '../../../core/money/money.dart';
import '../../../data/models/stock_quote.dart';

/// Modal picker listing all 10 stocks to add/remove in the active watchlist.
class StockPickerSheet extends StatelessWidget {
  const StockPickerSheet({super.key, required this.watchlistId});

  final String watchlistId;

  static Future<void> show(BuildContext context, {required String watchlistId}) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (_) => StockPickerSheet(watchlistId: watchlistId),
    );
  }

  @override
  Widget build(BuildContext context) {
    final services = AppScope.of(context);
    final watchlistStore = services.watchlistStore;
    final feed = services.marketFeed;

    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.78,
      minChildSize: 0.5,
      maxChildSize: 0.92,
      builder: (context, scrollController) {
        return ListenableBuilder(
          listenable: watchlistStore,
          builder: (context, _) {
            final watchlist = watchlistStore.byId(watchlistId);
            if (watchlist == null) {
              return const SizedBox.shrink();
            }

            return Column(
              children: [
                const SizedBox(height: 10),
                Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.border,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 14, 12, 10),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Add Stocks to ${watchlist.name}',
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 16.5,
                                fontWeight: FontWeight.w700,
                                color: AppColors.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '${watchlist.symbols.length} of ${StockCatalog.all.length} selected',
                              style: const TextStyle(
                                fontSize: 12.5,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      TextButton(
                        onPressed: () => Navigator.pop(context),
                        child: const Text('Done'),
                      ),
                    ],
                  ),
                ),
                const Divider(height: 1),
                Expanded(
                  child: ListView.separated(
                    controller: scrollController,
                    itemCount: StockCatalog.all.length,
                    separatorBuilder: (_, _) => const Divider(height: 1),
                    itemBuilder: (context, index) {
                      final stock = StockCatalog.all[index];
                      final isSelected = watchlist.symbols.contains(stock.symbol);

                      return ListTile(
                        onTap: () =>
                            watchlistStore.toggleStock(watchlistId, stock.symbol),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 20,
                          vertical: 4,
                        ),
                        title: Row(
                          children: [
                            Text(
                              stock.symbol,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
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
                                stock.sector,
                                style: const TextStyle(
                                  fontSize: 10.5,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            ),
                          ],
                        ),
                        subtitle: Text(
                          stock.companyName,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 12.5,
                            color: AppColors.textSecondary,
                          ),
                        ),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            ValueListenableBuilder<StockQuote>(
                              valueListenable: feed.quoteListenable(stock.symbol),
                              builder: (context, quote, _) {
                                final pctColor = AppTheme.directionalColor(
                                  quote.change.paise,
                                );
                                return Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    Text(
                                      quote.ltp.format(),
                                      style: AppTheme.tabular(
                                        const TextStyle(
                                          fontSize: 13.5,
                                          fontWeight: FontWeight.w700,
                                          color: AppColors.textPrimary,
                                        ),
                                      ),
                                    ),
                                    Text(
                                      Money.formatBasisPoints(
                                        quote.changeBasisPoints,
                                      ),
                                      style: AppTheme.tabular(
                                        TextStyle(
                                          fontSize: 11.5,
                                          fontWeight: FontWeight.w600,
                                          color: pctColor,
                                        ),
                                      ),
                                    ),
                                  ],
                                );
                              },
                            ),
                            const SizedBox(width: 12),
                            Icon(
                              isSelected
                                  ? Icons.check_circle
                                  : Icons.add_circle_outline,
                              color: isSelected
                                  ? AppColors.gain
                                  : AppColors.textSecondary,
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }
}
