import '../../core/constants/stock_catalog.dart';
import '../../core/money/money.dart';
import '../models/order_record.dart';
import 'market_feed_service.dart';
import 'portfolio_store.dart';

class OrderValidationResult {
  const OrderValidationResult({
    required this.isValid,
    this.quantity,
    this.projectedValue = Money.zero,
    this.errorMessage,
  });

  final bool isValid;
  final int? quantity;
  final Money projectedValue;
  final String? errorMessage;
}

class OrderExecutionResult {
  const OrderExecutionResult._({
    required this.isSuccess,
    this.order,
    this.updatedBalance,
    this.errorMessage,
  });

  factory OrderExecutionResult.success({
    required OrderRecord order,
    required Money updatedBalance,
  }) {
    return OrderExecutionResult._(
      isSuccess: true,
      order: order,
      updatedBalance: updatedBalance,
    );
  }

  factory OrderExecutionResult.failure(String message) {
    return OrderExecutionResult._(
      isSuccess: false,
      errorMessage: message,
    );
  }

  final bool isSuccess;
  final OrderRecord? order;
  final Money? updatedBalance;
  final String? errorMessage;
}

/// Validates and executes simulated market orders at the live LTP at submission.
class OrderExecutionService {
  OrderExecutionService({
    required MarketFeedService marketFeed,
    required PortfolioStore portfolioStore,
  }) : _marketFeed = marketFeed,
       _portfolioStore = portfolioStore;

  static const int maxSingleOrderQuantity = 100000;

  final MarketFeedService _marketFeed;
  final PortfolioStore _portfolioStore;
  int _orderSequence = 0;

  OrderValidationResult validateDraft({
    required String symbol,
    required OrderSide side,
    required String quantityText,
    required Money ltp,
  }) {
    final trimmed = quantityText.trim();
    if (trimmed.isEmpty) {
      return const OrderValidationResult(
        isValid: false,
        errorMessage: null,
      );
    }

    if (trimmed.contains('.') || trimmed.contains(',')) {
      return const OrderValidationResult(
        isValid: false,
        errorMessage: 'Quantity must be a whole number of shares.',
      );
    }

    final qty = int.tryParse(trimmed);
    if (qty == null) {
      return const OrderValidationResult(
        isValid: false,
        errorMessage: 'Enter a valid integer quantity.',
      );
    }

    if (qty <= 0) {
      return const OrderValidationResult(
        isValid: false,
        errorMessage: 'Quantity must be greater than 0.',
      );
    }

    if (qty > maxSingleOrderQuantity) {
      return const OrderValidationResult(
        isValid: false,
        errorMessage: 'Maximum $maxSingleOrderQuantity shares per order.',
      );
    }

    final orderValue = ltp * qty;

    if (side == OrderSide.buy) {
      final available = _portfolioStore.walletBalance;
      if (orderValue > available) {
        return OrderValidationResult(
          isValid: false,
          quantity: qty,
          projectedValue: orderValue,
          errorMessage:
              'Insufficient balance: need ${orderValue.format()}, available ${available.format()}.',
        );
      }
    } else {
      final heldQty = _portfolioStore.heldQuantity(symbol);
      if (heldQty == 0) {
        return OrderValidationResult(
          isValid: false,
          quantity: qty,
          projectedValue: orderValue,
          errorMessage: 'You do not hold any shares of $symbol to sell.',
        );
      }
      if (qty > heldQty) {
        return OrderValidationResult(
          isValid: false,
          quantity: qty,
          projectedValue: orderValue,
          errorMessage:
              'Insufficient holdings: requested $qty, you hold $heldQty.',
        );
      }
    }

    return OrderValidationResult(
      isValid: true,
      quantity: qty,
      projectedValue: orderValue,
    );
  }

  /// Executes a market order using the live LTP at the exact moment of submission.
  Future<OrderExecutionResult> submitOrder({
    required String symbol,
    required OrderSide side,
    required int quantity,
  }) async {
    if (!StockCatalog.containsSymbol(symbol)) {
      return OrderExecutionResult.failure('Unknown stock symbol: $symbol.');
    }
    if (quantity <= 0 || quantity > maxSingleOrderQuantity) {
      return OrderExecutionResult.failure(
        'Quantity must be between 1 and $maxSingleOrderQuantity.',
      );
    }

    final liveLtp = _marketFeed.currentQuote(symbol).ltp;
    final orderValue = liveLtp * quantity;

    if (side == OrderSide.buy) {
      final available = _portfolioStore.walletBalance;
      if (orderValue > available) {
        return OrderExecutionResult.failure(
          'Price moved to ${liveLtp.format()}: order value ${orderValue.format()} exceeds balance ${available.format()}.',
        );
      }
    } else {
      final heldQty = _portfolioStore.heldQuantity(symbol);
      if (quantity > heldQty) {
        return OrderExecutionResult.failure(
          'Insufficient holdings: you hold $heldQty shares of $symbol.',
        );
      }
    }

    _orderSequence++;
    final now = DateTime.now();
    final order = OrderRecord(
      id: 'ORD-${now.millisecondsSinceEpoch}-$_orderSequence',
      symbol: symbol,
      side: side,
      quantity: quantity,
      executionPrice: liveLtp,
      totalValue: orderValue,
      executedAt: now,
    );

    await _portfolioStore.applyExecutedOrder(order);

    return OrderExecutionResult.success(
      order: order,
      updatedBalance: _portfolioStore.walletBalance,
    );
  }
}
