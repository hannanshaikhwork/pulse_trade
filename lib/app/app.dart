import 'package:flutter/material.dart';
import '../core/storage/app_storage.dart';
import '../data/services/market_feed_service.dart';
import '../data/services/order_execution_service.dart';
import '../data/services/portfolio_store.dart';
import '../data/services/watchlist_store.dart';
import '../features/shell/home_shell.dart';
import 'app_scope.dart';
import 'theme/app_theme.dart';

class PulseTradeApp extends StatefulWidget {
  const PulseTradeApp({
    super.key,
    required this.storage,
    this.autoStartFeed = true,
    this.marketFeed,
  });

  final AppStorage storage;
  final bool autoStartFeed;
  final MarketFeedService? marketFeed;

  @override
  State<PulseTradeApp> createState() => _PulseTradeAppState();
}

class _PulseTradeAppState extends State<PulseTradeApp> {
  late final bool _ownsFeed;
  late final MarketFeedService _marketFeed;
  late final WatchlistStore _watchlistStore;
  late final PortfolioStore _portfolioStore;
  late final OrderExecutionService _orderService;
  late final AppServices _services;

  @override
  void initState() {
    super.initState();
    _ownsFeed = widget.marketFeed == null;
    _marketFeed =
        widget.marketFeed ?? MarketFeedService(autoStart: widget.autoStartFeed);
    _watchlistStore = WatchlistStore(widget.storage);
    _portfolioStore = PortfolioStore(
      storage: widget.storage,
      marketFeed: _marketFeed,
    );
    _orderService = OrderExecutionService(
      marketFeed: _marketFeed,
      portfolioStore: _portfolioStore,
    );
    _services = AppServices(
      marketFeed: _marketFeed,
      watchlistStore: _watchlistStore,
      portfolioStore: _portfolioStore,
      orderService: _orderService,
    );
  }

  @override
  void dispose() {
    _portfolioStore.dispose();
    _watchlistStore.dispose();
    if (_ownsFeed) {
      _marketFeed.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AppScope(
      services: _services,
      child: MaterialApp(
        title: 'PulseTrade',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.buildDarkTheme(),
        home: const HomeShell(),
      ),
    );
  }
}
