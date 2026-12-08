import 'package:flutter/foundation.dart';
import '../../core/money/money.dart';

/// Exact portfolio aggregate computed as the sum of individual holdings.
@immutable
class PortfolioSummary {
  const PortfolioSummary({
    required this.totalInvested,
    required this.totalCurrentValue,
    required this.totalPnl,
    required this.totalPnlBasisPoints,
    required this.holdingsCount,
  });

  static const PortfolioSummary empty = PortfolioSummary(
    totalInvested: Money.zero,
    totalCurrentValue: Money.zero,
    totalPnl: Money.zero,
    totalPnlBasisPoints: 0,
    holdingsCount: 0,
  );

  final Money totalInvested;
  final Money totalCurrentValue;
  final Money totalPnl;
  final int totalPnlBasisPoints;
  final int holdingsCount;

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other is PortfolioSummary &&
            other.totalInvested == totalInvested &&
            other.totalCurrentValue == totalCurrentValue &&
            other.totalPnl == totalPnl &&
            other.totalPnlBasisPoints == totalPnlBasisPoints &&
            other.holdingsCount == holdingsCount);
  }

  @override
  int get hashCode => Object.hash(
        totalInvested,
        totalCurrentValue,
        totalPnl,
        totalPnlBasisPoints,
        holdingsCount,
      );
}
