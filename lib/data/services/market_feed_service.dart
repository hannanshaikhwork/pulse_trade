import 'dart:async';
import 'dart:math';
import 'package:flutter/foundation.dart';
import '../../core/constants/stock_catalog.dart';
import '../../core/money/money.dart';
import '../models/stock_quote.dart';

/// [ValueNotifier] that tracks active listener count for diagnostics/tests.
class QuoteNotifier extends ValueNotifier<StockQuote> {
  QuoteNotifier(super.value);

  int _listenerCount = 0;

  int get listenerCount => _listenerCount;

  @override
  void addListener(VoidCallback listener) {
    _listenerCount++;
    super.addListener(listener);
  }

  @override
  void removeListener(VoidCallback listener) {
    if (_listenerCount > 0) {
      _listenerCount--;
    }
    super.removeListener(listener);
  }
}

/// Single source of truth for live market prices across the entire app.
///
/// Each symbol owns an isolated [QuoteNotifier] so price ticks only rebuild
/// widgets subscribed to that specific symbol.
class MarketFeedService {
  MarketFeedService({
    double initialTicksPerSecondPerStock = defaultTicksPerSecondPerStock,
    bool autoStart = true,
    int? randomSeed,
  }) : _random = Random(randomSeed),
       _running = autoStart {
    final now = DateTime.now();
    for (final stock in StockCatalog.all) {
      final high = stock.initialLtp > stock.prevClose
          ? stock.initialLtp
          : stock.prevClose;
      final low = stock.initialLtp < stock.prevClose
          ? stock.initialLtp
          : stock.prevClose;
      _notifiers[stock.symbol] = QuoteNotifier(
        StockQuote(
          symbol: stock.symbol,
          ltp: stock.initialLtp,
          prevClose: stock.prevClose,
          dayHigh: high,
          dayLow: low,
          lastTickDirection: stock.initialLtp >= stock.prevClose
              ? TickDirection.up
              : TickDirection.down,
          tickSequence: 0,
          updatedAt: now,
        ),
      );
    }
    ticksPerSecondPerStock.value = initialTicksPerSecondPerStock.clamp(
      minTicksPerSecondPerStock,
      maxTicksPerSecondPerStock,
    );
    if (autoStart) {
      _rescheduleTimer();
    }
  }

  static const double defaultTicksPerSecondPerStock = 1.5;
  static const double minTicksPerSecondPerStock = 0.5;
  static const double maxTicksPerSecondPerStock = 20.0;

  final Random _random;
  final Map<String, QuoteNotifier> _notifiers = {};
  final List<String> _rotationQueue = List<String>.from(StockCatalog.symbols);
  int _rotationIndex = 0;
  double _pendingTicksAccumulator = 0;
  Timer? _timer;
  final bool _running;
  bool _disposed = false;

  /// Configurable tick rate per stock (0.5 to 20.0 ticks/sec/stock = 5 to 200/sec total).
  final ValueNotifier<double> ticksPerSecondPerStock = ValueNotifier<double>(
    defaultTicksPerSecondPerStock,
  );

  final ValueNotifier<bool> isPaused = ValueNotifier<bool>(false);

  /// Monotonic counter of total ticks emitted across all symbols.
  final ValueNotifier<int> totalTicks = ValueNotifier<int>(0);

  double get totalTicksPerSecond =>
      ticksPerSecondPerStock.value * StockCatalog.all.length;

  /// Returns a per-symbol [ValueListenable] for surgical UI updates.
  ValueListenable<StockQuote> quoteListenable(String symbol) {
    final notifier = _notifiers[symbol];
    if (notifier == null) {
      throw ArgumentError.value(symbol, 'symbol', 'Unknown stock symbol');
    }
    return notifier;
  }

  /// Synchronous snapshot of the latest quote for [symbol].
  StockQuote currentQuote(String symbol) => quoteListenable(symbol).value;

  /// Number of active UI/service listeners currently subscribed to [symbol].
  int listenerCountFor(String symbol) => _notifiers[symbol]?.listenerCount ?? 0;

  void setTicksPerSecondPerStock(double rate) {
    if (_disposed) return;
    final clamped = rate.clamp(
      minTicksPerSecondPerStock,
      maxTicksPerSecondPerStock,
    );
    if ((clamped - ticksPerSecondPerStock.value).abs() < 0.001) return;
    ticksPerSecondPerStock.value = clamped;
    _pendingTicksAccumulator = 0;
    _rescheduleTimer();
  }

  void setPaused(bool paused) {
    if (_disposed || isPaused.value == paused) return;
    isPaused.value = paused;
    _rescheduleTimer();
  }

  void togglePaused() => setPaused(!isPaused.value);

  /// Emits one random-walk tick for [symbol], or sets an exact [overrideLtp]
  /// (useful for deterministic testing).
  void emitTickForSymbol(String symbol, {Money? overrideLtp}) {
    if (_disposed) return;
    final notifier = _notifiers[symbol];
    if (notifier == null) {
      throw ArgumentError.value(symbol, 'symbol', 'Unknown stock symbol');
    }
    final current = notifier.value;
    final nextLtp = overrideLtp ?? _nextRandomWalkLtp(symbol, current.ltp);

    final TickDirection direction;
    if (nextLtp > current.ltp) {
      direction = TickDirection.up;
    } else if (nextLtp < current.ltp) {
      direction = TickDirection.down;
    } else {
      direction = TickDirection.flat;
    }

    final newHigh = nextLtp > current.dayHigh ? nextLtp : current.dayHigh;
    final newLow = nextLtp < current.dayLow ? nextLtp : current.dayLow;

    notifier.value = current.copyWith(
      ltp: nextLtp,
      dayHigh: newHigh,
      dayLow: newLow,
      lastTickDirection: direction,
      tickSequence: current.tickSequence + 1,
      updatedAt: DateTime.now(),
    );
    totalTicks.value = totalTicks.value + 1;
  }

  void _rescheduleTimer() {
    _timer?.cancel();
    _timer = null;
    if (_disposed || !_running || isPaused.value) return;

    final totalRate = totalTicksPerSecond;
    if (totalRate <= 25.0) {
      // Smooth single-tick cadence at normal rates.
      final intervalMs = (1000.0 / totalRate).round().clamp(20, 500);
      _timer = Timer.periodic(Duration(milliseconds: intervalMs), (_) {
        if (_disposed || isPaused.value) return;
        emitTickForSymbol(_nextRotationSymbol());
      });
    } else {
      // At stress rates (50-200 ticks/sec), batch at a steady 50Hz (20ms) frame budget.
      const intervalMs = 20;
      _timer = Timer.periodic(const Duration(milliseconds: intervalMs), (_) {
        if (_disposed || isPaused.value) return;
        _pendingTicksAccumulator += totalTicksPerSecond * (intervalMs / 1000.0);
        final due = _pendingTicksAccumulator.floor();
        if (due <= 0) return;
        _pendingTicksAccumulator -= due;
        // Cap burst per frame so a debugger pause cannot cause a runaway catch-up.
        final count = due.clamp(1, StockCatalog.all.length);
        for (var i = 0; i < count; i++) {
          emitTickForSymbol(_nextRotationSymbol());
        }
      });
    }
  }

  String _nextRotationSymbol() {
    if (_rotationIndex >= _rotationQueue.length) {
      _rotationQueue.shuffle(_random);
      _rotationIndex = 0;
    }
    return _rotationQueue[_rotationIndex++];
  }

  Money _nextRandomWalkLtp(String symbol, Money currentLtp) {
    final anchor = StockCatalog.bySymbol(symbol).initialLtp;
    // Scale step count modestly by stock price (~0.01% to 0.05% per tick).
    final maxSteps = (anchor.paise ~/ 50000).clamp(2, 10);
    final steps = 1 + _random.nextInt(maxSteps);
    final deltaPaise = steps * StockCatalog.tickSizePaise;

    // Gentle mean reversion if price drifts >8% from anchor.
    final driftBps = Money.basisPointsChange(currentLtp, anchor);
    var upProbability = 0.5;
    if (driftBps > 800) {
      upProbability = 0.35;
    } else if (driftBps < -800) {
      upProbability = 0.65;
    }

    final moveUp = _random.nextDouble() < upProbability;
    final candidate = Money.fromPaise(
      currentLtp.paise + (moveUp ? deltaPaise : -deltaPaise),
    );
    final floor = Money.fromRupees(1);
    return candidate < floor ? floor : candidate;
  }

  void dispose() {
    _disposed = true;
    _timer?.cancel();
    _timer = null;
    for (final notifier in _notifiers.values) {
      notifier.dispose();
    }
    ticksPerSecondPerStock.dispose();
    isPaused.dispose();
    totalTicks.dispose();
  }
}
