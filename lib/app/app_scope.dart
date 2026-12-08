import 'package:flutter/material.dart';
import '../data/services/market_feed_service.dart';
import '../data/services/order_execution_service.dart';
import '../data/services/portfolio_store.dart';
import '../data/services/watchlist_store.dart';

/// Dependency container exposing app-wide live services and persisted stores.
class AppServices {
  const AppServices({
    required this.marketFeed,
    required this.watchlistStore,
    required this.portfolioStore,
    required this.orderService,
  });

  final MarketFeedService marketFeed;
  final WatchlistStore watchlistStore;
  final PortfolioStore portfolioStore;
  final OrderExecutionService orderService;
}

class AppScope extends InheritedWidget {
  const AppScope({
    super.key,
    required this.services,
    required super.child,
  });

  final AppServices services;

  static AppServices of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<AppScope>();
    assert(scope != null, 'AppScope not found in widget tree');
    return scope!.services;
  }

  /// Reads [AppServices] without registering an [InheritedWidget] dependency,
  /// useful inside callbacks and initState.
  static AppServices read(BuildContext context) {
    final scope =
        context.getInheritedWidgetOfExactType<AppScope>();
    assert(scope != null, 'AppScope not found in widget tree');
    return scope!.services;
  }

  @override
  bool updateShouldNotify(AppScope oldWidget) =>
      !identical(services, oldWidget.services);
}
