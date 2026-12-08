import 'package:flutter/foundation.dart';
import '../../core/money/money.dart';

enum TickDirection { up, down, flat }

/// Immutable live quote snapshot for a single stock symbol.
@immutable
class StockQuote {
  const StockQuote({
    required this.symbol,
    required this.ltp,
    required this.prevClose,
    required this.dayHigh,
    required this.dayLow,
    required this.lastTickDirection,
    required this.tickSequence,
    required this.updatedAt,
  });

  final String symbol;
  final Money ltp;
  final Money prevClose;
  final Money dayHigh;
  final Money dayLow;
  final TickDirection lastTickDirection;
  final int tickSequence;
  final DateTime updatedAt;

  /// Change vs previous close in exact paise.
  Money get change => ltp - prevClose;

  /// Percentage change vs previous close in basis points (100 bps = 1.00%).
  int get changeBasisPoints => Money.basisPointsChange(ltp, prevClose);

  bool get isGainFromClose => ltp >= prevClose;

  StockQuote copyWith({
    Money? ltp,
    Money? dayHigh,
    Money? dayLow,
    TickDirection? lastTickDirection,
    int? tickSequence,
    DateTime? updatedAt,
  }) {
    return StockQuote(
      symbol: symbol,
      ltp: ltp ?? this.ltp,
      prevClose: prevClose,
      dayHigh: dayHigh ?? this.dayHigh,
      dayLow: dayLow ?? this.dayLow,
      lastTickDirection: lastTickDirection ?? this.lastTickDirection,
      tickSequence: tickSequence ?? this.tickSequence,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
