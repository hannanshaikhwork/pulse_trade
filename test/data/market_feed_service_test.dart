import 'package:flutter_test/flutter_test.dart';
import 'package:pulse_trade/core/constants/stock_catalog.dart';
import 'package:pulse_trade/core/money/money.dart';
import 'package:pulse_trade/data/models/stock_quote.dart';
import 'package:pulse_trade/data/services/market_feed_service.dart';

void main() {
  group('MarketFeedService', () {
    test('exposes all 10 required stocks as single source of truth', () {
      final feed = MarketFeedService(autoStart: false);
      addTearDown(feed.dispose);

      expect(StockCatalog.symbols, [
        'RELIANCE',
        'TCS',
        'INFY',
        'HDFCBANK',
        'ICICIBANK',
        'SBIN',
        'ITC',
        'LT',
        'BHARTIARTL',
        'AXISBANK',
      ]);

      for (final symbol in StockCatalog.symbols) {
        final quote = feed.currentQuote(symbol);
        expect(quote.symbol, symbol);
        expect(quote.ltp.isPositive, isTrue);
      }
    });

    test('only notifies the ticked symbol and tracks direction/high/low', () {
      final feed = MarketFeedService(autoStart: false);
      addTearDown(feed.dispose);

      var relianceNotifies = 0;
      var tcsNotifies = 0;

      void onReliance() => relianceNotifies++;
      void onTcs() => tcsNotifies++;

      feed.quoteListenable('RELIANCE').addListener(onReliance);
      feed.quoteListenable('TCS').addListener(onTcs);
      expect(feed.listenerCountFor('RELIANCE'), 1);
      expect(feed.listenerCountFor('TCS'), 1);

      final startPrice = feed.currentQuote('RELIANCE').ltp;
      final upPrice = startPrice + Money.parse('10.00');
      feed.emitTickForSymbol('RELIANCE', overrideLtp: upPrice);

      expect(relianceNotifies, 1);
      expect(tcsNotifies, 0);
      expect(feed.currentQuote('RELIANCE').lastTickDirection, TickDirection.up);
      expect(feed.currentQuote('RELIANCE').dayHigh, upPrice);

      final downPrice = startPrice - Money.parse('40.00');
      feed.emitTickForSymbol('RELIANCE', overrideLtp: downPrice);
      expect(relianceNotifies, 2);
      expect(
        feed.currentQuote('RELIANCE').lastTickDirection,
        TickDirection.down,
      );
      expect(feed.currentQuote('RELIANCE').dayLow, downPrice);

      feed.quoteListenable('RELIANCE').removeListener(onReliance);
      expect(feed.listenerCountFor('RELIANCE'), 0);
    });

    test('supports configurable tick rate up to stress speed and pause/resume', () {
      final feed = MarketFeedService(autoStart: false);
      addTearDown(feed.dispose);

      feed.setTicksPerSecondPerStock(10.0);
      expect(feed.ticksPerSecondPerStock.value, 10.0);
      expect(feed.totalTicksPerSecond, 100.0);

      feed.setTicksPerSecondPerStock(999.0);
      expect(
        feed.ticksPerSecondPerStock.value,
        MarketFeedService.maxTicksPerSecondPerStock,
      );

      feed.setPaused(true);
      expect(feed.isPaused.value, isTrue);
      feed.setPaused(false);
      expect(feed.isPaused.value, isFalse);
    });
  });
}
