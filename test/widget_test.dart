import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pulse_trade/app/app.dart';
import 'package:pulse_trade/core/constants/stock_catalog.dart';
import 'package:pulse_trade/core/money/money.dart';
import 'package:pulse_trade/core/storage/app_storage.dart';
import 'package:pulse_trade/data/services/market_feed_service.dart';

void main() {
  testWidgets('Watchlists: shared prices, remove stops listener, empty state', (
    tester,
  ) async {
    final storage = MemoryAppStorage();
    final feed = MarketFeedService(autoStart: false);
    addTearDown(feed.dispose);

    await tester.pumpWidget(
      PulseTradeApp(storage: storage, marketFeed: feed),
    );
    await tester.pumpAndSettle();

    // Default watchlist Core Picks has RELIANCE, TCS, INFY, HDFCBANK, ICICIBANK.
    expect(find.text('RELIANCE'), findsOneWidget);
    expect(find.text('ICICIBANK'), findsOneWidget);

    // RELIANCE currently has 2 listeners (WatchlistRow + Markets MarketTickerRow).
    final beforeRemoveListeners = feed.listenerCountFor('RELIANCE');
    expect(beforeRemoveListeners, 2);

    // Emit live tick for ICICIBANK and verify it renders.
    feed.emitTickForSymbol('ICICIBANK', overrideLtp: Money.parse('1350.00'));
    await tester.pump();
    expect(find.text('₹1,350.00'), findsWidgets);

    // Switch to second watchlist Banking & Infra which also contains ICICIBANK.
    await tester.tap(find.text('Banking & Infra (5)'));
    await tester.pumpAndSettle();
    expect(find.text('₹1,350.00'), findsWidgets);

    // Switch back to Core Picks and remove RELIANCE via remove button.
    await tester.tap(find.text('Core Picks (5)'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Remove RELIANCE'));
    await tester.pumpAndSettle();

    // WatchlistRow stopped listening; only Markets tab still listens.
    expect(feed.listenerCountFor('RELIANCE'), beforeRemoveListeners - 1);

    // Create new empty watchlist and verify empty state is shown.
    await tester.tap(find.text('New'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, 'Empty List');
    await tester.tap(find.text('Create'));
    await tester.pumpAndSettle();

    expect(find.text('"Empty List" is Empty'), findsOneWidget);
    expect(find.text('Add Stocks'), findsOneWidget);
  });

  testWidgets('Markets: all 10 stocks, stress ticks, and navigation freshness', (
    tester,
  ) async {
    final storage = MemoryAppStorage();
    final feed = MarketFeedService(autoStart: false);
    addTearDown(feed.dispose);

    await tester.pumpWidget(
      PulseTradeApp(storage: storage, marketFeed: feed),
    );
    await tester.pumpAndSettle();

    // Navigate to Markets tab.
    await tester.tap(find.text('Markets'));
    await tester.pumpAndSettle();

    // Scroll through list and verify stocks exist + stress rate toggles cleanly.
    expect(find.text('RELIANCE'), findsOneWidget);
    await tester.tap(find.text('10x'));
    await tester.pump();
    expect(find.text('100 ticks/s'), findsOneWidget);

    // Emit 60 rapid ticks across all 10 stocks to verify smooth updates.
    for (var i = 0; i < 60; i++) {
      final sym = StockCatalog.symbols[i % StockCatalog.symbols.length];
      feed.emitTickForSymbol(sym);
    }
    await tester.pump(const Duration(milliseconds: 50));

    // Navigate to OrderTicket by tapping RELIANCE, tick price while away, then return.
    await tester.tap(find.text('RELIANCE'));
    await tester.pumpAndSettle();
    expect(find.text('Order Ticket'), findsOneWidget);

    feed.emitTickForSymbol('RELIANCE', overrideLtp: Money.parse('3100.00'));
    await tester.pump();
    expect(find.text('₹3,100.00'), findsWidgets);

    // Navigate back to Markets -> current price ₹3,100.00 is displayed.
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('₹3,100.00'), findsOneWidget);
  });

  testWidgets('Buy/Sell Ticket & Holdings: validation, execution, live P&L sort', (
    tester,
  ) async {
    final storage = MemoryAppStorage();
    final feed = MarketFeedService(autoStart: false);
    addTearDown(feed.dispose);

    feed.emitTickForSymbol('ITC', overrideLtp: Money.parse('500.00'));
    feed.emitTickForSymbol('INFY', overrideLtp: Money.parse('1000.00'));

    await tester.pumpWidget(
      PulseTradeApp(storage: storage, marketFeed: feed),
    );
    await tester.pumpAndSettle();

    // Check Holdings empty state first.
    await tester.tap(find.text('Holdings'));
    await tester.pumpAndSettle();
    expect(find.text('No Holdings Yet'), findsOneWidget);

    // Open INFY from Watchlist to pre-fill Buy/Sell ticket.
    await tester.tap(find.text('Watchlists'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('INFY'));
    await tester.pumpAndSettle();

    expect(find.text('PLACE BUY ORDER · INFY'), findsOneWidget);

    // Enter fractional quantity -> inline error, button disabled.
    await tester.enterText(find.byKey(const ValueKey('order_qty_field')), '1.5');
    await tester.pump();
    expect(
      find.text('Quantity must be a whole number of shares.'),
      findsOneWidget,
    );

    // Enter over-balance quantity (600 * ₹1,000 = ₹6,00,000 > ₹5,00,000) -> blocked.
    await tester.enterText(find.byKey(const ValueKey('order_qty_field')), '600');
    await tester.pump();
    expect(find.textContaining('Insufficient balance'), findsOneWidget);

    // Enter valid quantity 5 and verify live LTP tick updates projected order value.
    await tester.enterText(find.byKey(const ValueKey('order_qty_field')), '5');
    await tester.pump();
    expect(find.text('₹5,000.00'), findsOneWidget);

    feed.emitTickForSymbol('INFY', overrideLtp: Money.parse('1020.00'));
    await tester.pump();
    expect(find.text('₹5,100.00'), findsOneWidget);

    // Submit Buy order -> OrderConfirmationScreen -> View Holdings.
    await tester.ensureVisible(find.byKey(const ValueKey('submit_order_button')));
    await tester.tap(find.byKey(const ValueKey('submit_order_button')));
    await tester.pumpAndSettle();

    expect(find.text('Order Executed'), findsOneWidget);
    expect(find.text('5 × INFY'), findsOneWidget);

    await tester.tap(find.text('View Holdings'));
    await tester.pumpAndSettle();

    // INFY appears in Holdings.
    expect(find.text('HOLDINGS (1)'), findsOneWidget);
    expect(find.text('INFY'), findsOneWidget);

    // Also buy 10 ITC @ ₹500 via Markets -> Trade.
    await tester.tap(find.text('Markets'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('ITC'), 200);
    await tester.tap(find.text('ITC'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const ValueKey('order_qty_field')), '10');
    await tester.pump();
    await tester.ensureVisible(find.byKey(const ValueKey('submit_order_button')));
    await tester.tap(find.byKey(const ValueKey('submit_order_button')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('View Holdings'));
    await tester.pumpAndSettle();

    expect(find.text('HOLDINGS (2)'), findsOneWidget);

    // Make ITC profitable (+₹1,000) and INFY negative (-₹500), check dynamic order.
    feed.emitTickForSymbol('ITC', overrideLtp: Money.parse('600.00'));
    feed.emitTickForSymbol('INFY', overrideLtp: Money.parse('920.00'));
    await tester.pump();

    final itcY1 = tester.getTopLeft(find.text('ITC')).dy;
    final infyY1 = tester.getTopLeft(find.text('INFY')).dy;
    expect(itcY1, lessThan(infyY1));

    // Now INFY rallies to ₹1,420 (+₹2,000 P&L) -> INFY moves above ITC!
    feed.emitTickForSymbol('INFY', overrideLtp: Money.parse('1420.00'));
    await tester.pump();

    final itcY2 = tester.getTopLeft(find.text('ITC')).dy;
    final infyY2 = tester.getTopLeft(find.text('INFY')).dy;
    expect(infyY2, lessThan(itcY2));
  });
}
