import 'package:flutter/material.dart';
import '../../app/app_scope.dart';
import '../../app/theme/app_theme.dart';
import '../../core/constants/stock_catalog.dart';
import '../holdings/holdings_screen.dart';
import '../markets/markets_screen.dart';
import '../orders/orders_screen.dart';
import '../trade/order_ticket_screen.dart';
import '../watchlist/watchlist_screen.dart';
import 'widgets/feed_settings_sheet.dart';
import 'widgets/wallet_badge.dart';

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _selectedIndex = 0;

  void _selectTab(int index) {
    if (_selectedIndex == index) return;
    setState(() => _selectedIndex = index);
  }

  void _openQuickTrade() {
    final services = AppScope.read(context);
    final activeWl = services.watchlistStore.activeWatchlist;
    final defaultSymbol = (activeWl != null && activeWl.symbols.isNotEmpty)
        ? activeWl.symbols.first
        : StockCatalog.symbols.first;

    OrderTicketScreen.open(
      context,
      symbol: defaultSymbol,
      onNavigateToHoldings: () => _selectTab(2),
    );
  }

  @override
  Widget build(BuildContext context) {
    final feed = AppScope.of(context).marketFeed;

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 14,
        title: Row(
          children: [
            const Text(
              'PulseTrade',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.3,
              ),
            ),
            const SizedBox(width: 10),
            InkWell(
              onTap: () => FeedSettingsSheet.show(context),
              borderRadius: BorderRadius.circular(20),
              child: ValueListenableBuilder<bool>(
                valueListenable: feed.isPaused,
                builder: (context, paused, _) {
                  return ValueListenableBuilder<double>(
                    valueListenable: feed.ticksPerSecondPerStock,
                    builder: (context, rate, _) {
                      final totalRate = (rate * StockCatalog.all.length).round();
                      final isStress = !paused && rate >= 5.0;
                      final dotColor = paused
                          ? AppColors.textMuted
                          : (isStress ? AppColors.warning : AppColors.gain);
                      final label = paused
                          ? 'PAUSED'
                          : '${isStress ? 'STRESS' : 'LIVE'} · $totalRate/s';

                      return Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: dotColor.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: dotColor.withValues(alpha: 0.35),
                            width: 0.8,
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 6,
                              height: 6,
                              decoration: BoxDecoration(
                                color: dotColor,
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 5),
                            Text(
                              label,
                              style: AppTheme.tabular(
                                TextStyle(
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w700,
                                  color: dotColor,
                                ),
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: Center(
              child: WalletBadge(onTap: () => _selectTab(3)),
            ),
          ),
        ],
      ),
      body: IndexedStack(
        index: _selectedIndex,
        children: [
          WatchlistScreen(onNavigateToHoldings: () => _selectTab(2)),
          MarketsScreen(onNavigateToHoldings: () => _selectTab(2)),
          HoldingsScreen(
            onExploreMarkets: () => _selectTab(1),
            onNavigateToHoldings: () => _selectTab(2),
          ),
          OrdersScreen(
            onExploreMarkets: () => _selectTab(1),
            onNavigateToHoldings: () => _selectTab(2),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _openQuickTrade,
        backgroundColor: AppColors.accent,
        foregroundColor: const Color(0xFF04101B),
        icon: const Icon(Icons.swap_vert_rounded, size: 20),
        label: const Text(
          'Trade',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: _selectTab,
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.bookmark_border_rounded),
            selectedIcon: Icon(Icons.bookmark_rounded),
            label: 'Watchlists',
          ),
          NavigationDestination(
            icon: Icon(Icons.show_chart_rounded),
            selectedIcon: Icon(Icons.candlestick_chart_rounded),
            label: 'Markets',
          ),
          NavigationDestination(
            icon: Icon(Icons.pie_chart_outline_rounded),
            selectedIcon: Icon(Icons.pie_chart_rounded),
            label: 'Holdings',
          ),
          NavigationDestination(
            icon: Icon(Icons.receipt_long_outlined),
            selectedIcon: Icon(Icons.receipt_long_rounded),
            label: 'Orders',
          ),
        ],
      ),
    );
  }
}
