import 'package:flutter/foundation.dart';
import '../../core/money/money.dart';

/// Portfolio position for a single stock, maintaining exact invested cost.
@immutable
class Holding {
  const Holding({
    required this.symbol,
    required this.quantity,
    required this.investedAmount,
  });

  factory Holding.fromJson(Map<String, dynamic> json) {
    return Holding(
      symbol: json['symbol'] as String? ?? '',
      quantity: (json['quantity'] as num?)?.toInt() ?? 0,
      investedAmount: Money.fromPaise(
        (json['investedPaise'] as num?)?.toInt() ?? 0,
      ),
    );
  }

  final String symbol;
  final int quantity;
  final Money investedAmount;

  /// Weighted average buy cost per share, rounded half-up to nearest paisa.
  Money get avgCost => quantity > 0
      ? investedAmount.divideAndRoundHalfUp(quantity)
      : Money.zero;

  Money currentValue(Money ltp) => ltp * quantity;

  Money pnl(Money ltp) => currentValue(ltp) - investedAmount;

  int pnlBasisPoints(Money ltp) =>
      Money.basisPointsChange(currentValue(ltp), investedAmount);

  Holding copyWith({
    int? quantity,
    Money? investedAmount,
  }) {
    return Holding(
      symbol: symbol,
      quantity: quantity ?? this.quantity,
      investedAmount: investedAmount ?? this.investedAmount,
    );
  }

  Map<String, dynamic> toJson() => {
        'symbol': symbol,
        'quantity': quantity,
        'investedPaise': investedAmount.paise,
      };
}
