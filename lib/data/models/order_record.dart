import 'package:flutter/foundation.dart';
import '../../core/money/money.dart';

enum OrderSide { buy, sell }

/// Executed simulated market order stored in order history.
@immutable
class OrderRecord {
  const OrderRecord({
    required this.id,
    required this.symbol,
    required this.side,
    required this.quantity,
    required this.executionPrice,
    required this.totalValue,
    required this.executedAt,
  });

  factory OrderRecord.fromJson(Map<String, dynamic> json) {
    final sideName = json['side'] as String? ?? 'buy';
    return OrderRecord(
      id: json['id'] as String? ?? '',
      symbol: json['symbol'] as String? ?? '',
      side: sideName == 'sell' ? OrderSide.sell : OrderSide.buy,
      quantity: (json['quantity'] as num?)?.toInt() ?? 0,
      executionPrice: Money.fromPaise(
        (json['executionPricePaise'] as num?)?.toInt() ?? 0,
      ),
      totalValue: Money.fromPaise(
        (json['totalValuePaise'] as num?)?.toInt() ?? 0,
      ),
      executedAt: DateTime.tryParse(json['executedAt'] as String? ?? '') ??
          DateTime.fromMillisecondsSinceEpoch(0),
    );
  }

  final String id;
  final String symbol;
  final OrderSide side;
  final int quantity;
  final Money executionPrice;
  final Money totalValue;
  final DateTime executedAt;

  Map<String, dynamic> toJson() => {
        'id': id,
        'symbol': symbol,
        'side': side.name,
        'quantity': quantity,
        'executionPricePaise': executionPrice.paise,
        'totalValuePaise': totalValue.paise,
        'executedAt': executedAt.toIso8601String(),
      };
}
