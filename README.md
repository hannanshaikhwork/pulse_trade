# PulseTrade

A high-performance Flutter trading simulator with live mock market data, multiple persisted watchlists, simulated market order execution, and real-time portfolio P&L tracking.

## Quick Start

```bash
flutter pub get && flutter run
```

No backend, API keys, or code generation steps required.

## Stocks Covered

`RELIANCE`, `TCS`, `INFY`, `HDFCBANK`, `ICICIBANK`, `SBIN`, `ITC`, `LT`, `BHARTIARTL`, `AXISBANK`

## Architecture & Folder Structure

```text
lib/
  main.dart
  app/
    app.dart                  # Service lifecycle & root MaterialApp
    app_scope.dart            # InheritedWidget DI container
    theme/app_theme.dart      # Dark terminal palette & tabular figure helpers
  core/
    constants/stock_catalog.dart
    money/money.dart          # Fixed-point integer paise & BigInt rounding
    storage/app_storage.dart  # SharedPreferences JSON persistence + MemoryAppStorage
  data/
    models/                   # Immutable StockQuote, Watchlist, Holding, OrderRecord, PortfolioSummary
    services/
      market_feed_service.dart
      watchlist_store.dart
      portfolio_store.dart
      order_execution_service.dart
  features/
    shell/                    # HomeShell, FeedSettingsSheet, WalletBadge
    watchlist/                # WatchlistScreen, StockPickerSheet, WatchlistRow
    markets/                  # MarketsScreen, MarketTickerRow
    trade/                    # OrderTicketScreen, OrderConfirmationScreen
    holdings/                 # HoldingsScreen, PortfolioSummaryCard, HoldingRow
    orders/                   # OrdersScreen (Wallet & Order History)
    shared/                   # PriceFlashBadge, ChangePill, EmptyStateView
```

## Key Engineering Highlights

- **Surgical Realtime Updates**: `MarketFeedService` maintains an isolated `QuoteNotifier` (`ValueNotifier<StockQuote>`) per symbol. Each UI row binds only to its symbol's notifier via `ValueListenableBuilder` wrapped in `RepaintBoundary`, so ticking one stock never rebuilds unrelated rows.
- **Stress-Rate Resilience**: The feed scheduler handles `0.5x` (`5 ticks/sec`) up to `20x` (`200 ticks/sec` overall) using batched 50 Hz frame ticks above `25 ticks/sec`.
- **Exact Money Math**: `Money` stores values as integer paise (`1 INR = 100 paise`) with `BigInt` intermediate division/rounding (`ROUND_HALF_UP`), eliminating floating-point drift across order totals, weighted average cost, wallet balance, and P&L sums.
- **Persistence**: Watchlists, active watchlist selection, wallet balance (initial `₹5,00,000.00`), holdings, and order history persist across restarts via `shared_preferences`.

## Verification

```bash
flutter analyze
flutter test
```
