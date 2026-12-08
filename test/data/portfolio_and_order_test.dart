import 'package:flutter_test/flutter_test.dart';
import 'package:pulse_trade/core/money/money.dart';
import 'package:pulse_trade/core/storage/app_storage.dart';
import 'package:pulse_trade/data/models/order_record.dart';
import 'package:pulse_trade/data/services/market_feed_service.dart';
import 'package:pulse_trade/data/services/order_execution_service.dart';
import 'package:pulse_trade/data/services/portfolio_store.dart';

void main() {
  group('OrderExecutionService & PortfolioStore', () {
    late MemoryAppStorage storage;
    late MarketFeedService feed;
    late PortfolioStore portfolio;
    late OrderExecutionService orders;

    setUp(() {
      storage = MemoryAppStorage();
      feed = MarketFeedService(autoStart: false);
      portfolio = PortfolioStore(storage: storage, marketFeed: feed);
      orders = OrderExecutionService(
        marketFeed: feed,
        portfolioStore: portfolio,
      );
    });

    tearDown(() {
      portfolio.dispose();
      feed.dispose();
    });

    test('validates fractional, zero, negative, and over-balance quantities', () {
      final ltp = Money.parse('1000.00');

      expect(
        orders
            .validateDraft(
              symbol: 'TCS',
              side: OrderSide.buy,
              quantityText: '1.5',
              ltp: ltp,
            )
            .isValid,
        isFalse,
      );
      expect(
        orders
            .validateDraft(
              symbol: 'TCS',
              side: OrderSide.buy,
              quantityText: '0',
              ltp: ltp,
            )
            .isValid,
        isFalse,
      );
      expect(
        orders
            .validateDraft(
              symbol: 'TCS',
              side: OrderSide.buy,
              quantityText: '-3',
              ltp: ltp,
            )
            .isValid,
        isFalse,
      );
      // 501 shares * ₹1,000 = ₹5,01,000 > ₹5,00,000 starting balance
      final overBalance = orders.validateDraft(
        symbol: 'TCS',
        side: OrderSide.buy,
        quantityText: '501',
        ltp: ltp,
      );
      expect(overBalance.isValid, isFalse);
      expect(overBalance.errorMessage, contains('Insufficient balance'));

      // Sell without holding
      final sellEmpty = orders.validateDraft(
        symbol: 'TCS',
        side: OrderSide.sell,
        quantityText: '1',
        ltp: ltp,
      );
      expect(sellEmpty.isValid, isFalse);
    });

    test('executes Buy/Sell at live LTP, updates avgCost, removes on 0, persists', () async {
      feed.emitTickForSymbol('INFY', overrideLtp: Money.parse('1000.00'));
      final res1 = await orders.submitOrder(
        symbol: 'INFY',
        side: OrderSide.buy,
        quantity: 2,
      );
      expect(res1.isSuccess, isTrue);
      expect(portfolio.walletBalance, Money.parse('498000.00'));
      expect(portfolio.holdingFor('INFY')!.quantity, 2);
      expect(portfolio.holdingFor('INFY')!.avgCost, Money.parse('1000.00'));

      // Second Buy at ₹1,030.00 -> total invested ₹4,060.00 for 4 shares -> avg ₹1,015.00
      feed.emitTickForSymbol('INFY', overrideLtp: Money.parse('1030.00'));
      final res2 = await orders.submitOrder(
        symbol: 'INFY',
        side: OrderSide.buy,
        quantity: 2,
      );
      expect(res2.isSuccess, isTrue);
      expect(portfolio.walletBalance, Money.parse('495940.00'));
      expect(portfolio.holdingFor('INFY')!.quantity, 4);
      expect(portfolio.holdingFor('INFY')!.investedAmount, Money.parse('4060.00'));
      expect(portfolio.holdingFor('INFY')!.avgCost, Money.parse('1015.00'));

      // Selling more than held (5 > 4) is blocked
      final overSell = await orders.submitOrder(
        symbol: 'INFY',
        side: OrderSide.sell,
        quantity: 5,
      );
      expect(overSell.isSuccess, isFalse);

      // Partial sell 1 @ ₹1,050.00 -> 3 shares left, invested ₹3,045.00
      feed.emitTickForSymbol('INFY', overrideLtp: Money.parse('1050.00'));
      final res3 = await orders.submitOrder(
        symbol: 'INFY',
        side: OrderSide.sell,
        quantity: 1,
      );
      expect(res3.isSuccess, isTrue);
      expect(portfolio.holdingFor('INFY')!.quantity, 3);
      expect(portfolio.holdingFor('INFY')!.avgCost, Money.parse('1015.00'));

      // Restart app with same storage -> balance, holdings, and orders restored
      final restored = PortfolioStore(storage: storage, marketFeed: feed);
      addTearDown(restored.dispose);
      expect(restored.walletBalance, portfolio.walletBalance);
      expect(restored.holdingFor('INFY')!.quantity, 3);
      expect(restored.orders.length, 3);

      // Sell remaining 3 shares -> holding removed
      final orders2 = OrderExecutionService(
        marketFeed: feed,
        portfolioStore: restored,
      );
      final res4 = await orders2.submitOrder(
        symbol: 'INFY',
        side: OrderSide.sell,
        quantity: 3,
      );
      expect(res4.isSuccess, isTrue);
      expect(restored.holdingFor('INFY'), isNull);
    });

    test('aggregate summary equals sum of rows and re-sorts dynamically on ticks', () async {
      feed.emitTickForSymbol('TCS', overrideLtp: Money.parse('4000.00'));
      feed.emitTickForSymbol('ITC', overrideLtp: Money.parse('500.00'));

      await orders.submitOrder(symbol: 'TCS', side: OrderSide.buy, quantity: 10);
      await orders.submitOrder(symbol: 'ITC', side: OrderSide.buy, quantity: 20);

      // Move ITC up by +₹50/share (+₹1,000 P&L) and TCS down by -₹20/share (-₹200 P&L)
      feed.emitTickForSymbol('ITC', overrideLtp: Money.parse('550.00'));
      feed.emitTickForSymbol('TCS', overrideLtp: Money.parse('3980.00'));

      // Default sort is P&L descending -> ITC (+₹1,000) before TCS (-₹200)
      expect(portfolio.sortedSymbolsNotifier.value, ['ITC', 'TCS']);

      final summary = portfolio.summaryNotifier.value;
      final sumInvested = portfolio.holdingFor('TCS')!.investedAmount +
          portfolio.holdingFor('ITC')!.investedAmount;
      final sumValue =
          portfolio.holdingFor('TCS')!.currentValue(Money.parse('3980.00')) +
              portfolio.holdingFor('ITC')!.currentValue(Money.parse('550.00'));
      expect(summary.totalInvested, sumInvested);
      expect(summary.totalCurrentValue, sumValue);
      expect(summary.totalPnl, sumValue - sumInvested);
      expect(summary.totalPnl, Money.parse('800.00'));

      // Now TCS surges to ₹4,200 (+₹2,000 P&L) -> overtakes ITC (+₹1,000)
      feed.emitTickForSymbol('TCS', overrideLtp: Money.parse('4200.00'));
      expect(portfolio.sortedSymbolsNotifier.value, ['TCS', 'ITC']);
    });
  });
}
