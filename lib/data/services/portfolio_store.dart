import 'package:flutter/foundation.dart';
import '../../core/constants/stock_catalog.dart';
import '../../core/money/money.dart';
import '../../core/storage/app_storage.dart';
import '../models/holding.dart';
import '../models/order_record.dart';
import '../models/portfolio_summary.dart';
import 'market_feed_service.dart';

enum HoldingSortField { pnl, symbol, currentValue }

/// Manages persisted wallet balance, holdings, order history, and live
/// portfolio summary + dynamic holding sort order.
class PortfolioStore extends ChangeNotifier {
  PortfolioStore({
    required AppStorage storage,
    required MarketFeedService marketFeed,
    Money? defaultInitialBalance,
  }) : _storage = storage,
       _marketFeed = marketFeed,
       _defaultBalance = defaultInitialBalance ?? initialDefaultBalance {
    _load();
    _syncFeedSubscriptions();
    _recomputeLivePortfolio();
  }

  /// ₹5,00,000.00 default paper-trading margin.
  static final Money initialDefaultBalance = Money.fromRupees(500000);

  static const String _balanceKey = 'wallet_balance_paise_v1';
  static const String _holdingsKey = 'holdings_v1';
  static const String _ordersKey = 'orders_v1';

  final AppStorage _storage;
  final MarketFeedService _marketFeed;
  final Money _defaultBalance;

  late Money _walletBalance;
  final Map<String, Holding> _holdings = {};
  final List<OrderRecord> _orders = [];

  HoldingSortField _sortField = HoldingSortField.pnl;
  bool _sortAscending = false;

  final Set<String> _subscribedSymbols = {};

  /// Live aggregate summary that updates whenever a held symbol ticks.
  final ValueNotifier<PortfolioSummary> summaryNotifier = ValueNotifier(
    PortfolioSummary.empty,
  );

  /// Live sorted list of held symbols. Only emits when sort order actually changes.
  final ValueNotifier<List<String>> sortedSymbolsNotifier = ValueNotifier(
    const [],
  );

  Money get walletBalance => _walletBalance;
  List<OrderRecord> get orders => List<OrderRecord>.unmodifiable(_orders);
  HoldingSortField get sortField => _sortField;
  bool get sortAscending => _sortAscending;

  Holding? holdingFor(String symbol) => _holdings[symbol];
  int heldQuantity(String symbol) => _holdings[symbol]?.quantity ?? 0;
  bool get hasHoldings => _holdings.isNotEmpty;

  void setSort(HoldingSortField field, {bool? ascending}) {
    final nextAsc = ascending ??
        (_sortField == field
            ? !_sortAscending
            : (field == HoldingSortField.symbol));
    if (_sortField == field && _sortAscending == nextAsc) return;
    _sortField = field;
    _sortAscending = nextAsc;
    _recomputeLivePortfolio();
    notifyListeners();
  }

  /// Applies an already-validated executed order atomically and persists state.
  Future<void> applyExecutedOrder(OrderRecord order) async {
    if (order.side == OrderSide.buy) {
      _walletBalance = _walletBalance - order.totalValue;
      final existing = _holdings[order.symbol];
      if (existing == null) {
        _holdings[order.symbol] = Holding(
          symbol: order.symbol,
          quantity: order.quantity,
          investedAmount: order.totalValue,
        );
      } else {
        _holdings[order.symbol] = existing.copyWith(
          quantity: existing.quantity + order.quantity,
          investedAmount: existing.investedAmount + order.totalValue,
        );
      }
    } else {
      _walletBalance = _walletBalance + order.totalValue;
      final existing = _holdings[order.symbol];
      if (existing != null) {
        final remainingQty = existing.quantity - order.quantity;
        if (remainingQty <= 0) {
          _holdings.remove(order.symbol);
        } else {
          // Proportionally scale invested cost so average cost per share stays constant.
          final remainingInvested = existing.investedAmount.scaleRational(
            remainingQty,
            existing.quantity,
          );
          _holdings[order.symbol] = existing.copyWith(
            quantity: remainingQty,
            investedAmount: remainingInvested,
          );
        }
      }
    }

    _orders.insert(0, order);
    _syncFeedSubscriptions();
    _recomputeLivePortfolio();
    await _persistAll();
    notifyListeners();
  }

  Future<void> resetPortfolio() async {
    _walletBalance = _defaultBalance;
    _holdings.clear();
    _orders.clear();
    _syncFeedSubscriptions();
    _recomputeLivePortfolio();
    await _persistAll();
    notifyListeners();
  }

  void _syncFeedSubscriptions() {
    final desired = _holdings.keys.toSet();
    final toRemove = _subscribedSymbols.difference(desired);
    final toAdd = desired.difference(_subscribedSymbols);

    for (final symbol in toRemove) {
      _marketFeed.quoteListenable(symbol).removeListener(_onHeldQuoteTick);
      _subscribedSymbols.remove(symbol);
    }
    for (final symbol in toAdd) {
      _marketFeed.quoteListenable(symbol).addListener(_onHeldQuoteTick);
      _subscribedSymbols.add(symbol);
    }
  }

  void _onHeldQuoteTick() {
    _recomputeLivePortfolio();
  }

  void _recomputeLivePortfolio() {
    if (_holdings.isEmpty) {
      summaryNotifier.value = PortfolioSummary.empty;
      if (sortedSymbolsNotifier.value.isNotEmpty) {
        sortedSymbolsNotifier.value = const [];
      }
      return;
    }

    var totalInvested = Money.zero;
    var totalCurrentValue = Money.zero;
    final rows = <_SortableHolding>[];

    for (final holding in _holdings.values) {
      final ltp = _marketFeed.currentQuote(holding.symbol).ltp;
      final currentVal = holding.currentValue(ltp);
      final pnl = currentVal - holding.investedAmount;

      totalInvested = totalInvested + holding.investedAmount;
      totalCurrentValue = totalCurrentValue + currentVal;

      rows.add(
        _SortableHolding(
          symbol: holding.symbol,
          currentValue: currentVal,
          pnl: pnl,
        ),
      );
    }

    final totalPnl = totalCurrentValue - totalInvested;
    final totalPnlBps = Money.basisPointsChange(totalCurrentValue, totalInvested);

    summaryNotifier.value = PortfolioSummary(
      totalInvested: totalInvested,
      totalCurrentValue: totalCurrentValue,
      totalPnl: totalPnl,
      totalPnlBasisPoints: totalPnlBps,
      holdingsCount: rows.length,
    );

    rows.sort((a, b) {
      final int cmp;
      switch (_sortField) {
        case HoldingSortField.pnl:
          cmp = a.pnl.compareTo(b.pnl);
        case HoldingSortField.symbol:
          cmp = a.symbol.compareTo(b.symbol);
        case HoldingSortField.currentValue:
          cmp = a.currentValue.compareTo(b.currentValue);
      }
      final directed = _sortAscending ? cmp : -cmp;
      if (directed != 0) return directed;
      return a.symbol.compareTo(b.symbol);
    });

    final nextOrder = rows.map((r) => r.symbol).toList(growable: false);
    if (!listEquals(sortedSymbolsNotifier.value, nextOrder)) {
      sortedSymbolsNotifier.value = nextOrder;
    }
  }

  void _load() {
    final savedPaise = _storage.getInt(_balanceKey);
    _walletBalance = savedPaise != null
        ? Money.fromPaise(savedPaise)
        : _defaultBalance;

    final rawHoldings = _storage.getJsonList(_holdingsKey);
    if (rawHoldings != null) {
      for (final item in rawHoldings) {
        if (item is Map<String, dynamic>) {
          final holding = Holding.fromJson(item);
          if (StockCatalog.containsSymbol(holding.symbol) &&
              holding.quantity > 0) {
            _holdings[holding.symbol] = holding;
          }
        }
      }
    }

    final rawOrders = _storage.getJsonList(_ordersKey);
    if (rawOrders != null) {
      for (final item in rawOrders) {
        if (item is Map<String, dynamic>) {
          final order = OrderRecord.fromJson(item);
          if (StockCatalog.containsSymbol(order.symbol) && order.quantity > 0) {
            _orders.add(order);
          }
        }
      }
    }
  }

  Future<void> _persistAll() async {
    await _storage.setInt(_balanceKey, _walletBalance.paise);
    await _storage.setJsonList(
      _holdingsKey,
      _holdings.values.map((h) => h.toJson()).toList(),
    );
    await _storage.setJsonList(
      _ordersKey,
      _orders.map((o) => o.toJson()).toList(),
    );
  }

  @override
  void dispose() {
    for (final symbol in _subscribedSymbols) {
      _marketFeed.quoteListenable(symbol).removeListener(_onHeldQuoteTick);
    }
    _subscribedSymbols.clear();
    summaryNotifier.dispose();
    sortedSymbolsNotifier.dispose();
    super.dispose();
  }
}

class _SortableHolding {
  const _SortableHolding({
    required this.symbol,
    required this.currentValue,
    required this.pnl,
  });

  final String symbol;
  final Money currentValue;
  final Money pnl;
}
