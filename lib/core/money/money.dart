import 'package:flutter/foundation.dart';

/// Exact fixed-point monetary value stored in minor units (paise: 1 INR = 100 paise).
///
/// All arithmetic uses integer / [BigInt] operations so there is zero IEEE-754
/// floating-point drift across order values, wallet balances, and P&L totals.
@immutable
final class Money implements Comparable<Money> {
  const Money.fromPaise(this.paise);

  /// Creates [Money] from whole rupees and optional paise (0..99).
  factory Money.fromRupees(int rupees, [int extraPaise = 0]) {
    final sign = rupees < 0 ? -1 : 1;
    final absPaise = rupees.abs() * 100 + extraPaise.abs();
    return Money.fromPaise(sign * absPaise);
  }

  /// Parses a decimal string like "2945.50" or "-120.5" into exact paise
  /// without converting through `double`.
  factory Money.parse(String input) {
    final parsed = tryParse(input);
    if (parsed == null) {
      throw FormatException('Invalid Money string: "$input"');
    }
    return parsed;
  }

  static const Money zero = Money.fromPaise(0);

  /// Exact integer value in paise (1/100 of a rupee).
  final int paise;

  bool get isZero => paise == 0;
  bool get isPositive => paise > 0;
  bool get isNegative => paise < 0;

  Money abs() => paise < 0 ? Money.fromPaise(-paise) : this;

  Money operator +(Money other) => Money.fromPaise(paise + other.paise);
  Money operator -(Money other) => Money.fromPaise(paise - other.paise);
  Money operator -() => Money.fromPaise(-paise);
  Money operator *(int multiplier) => Money.fromPaise(paise * multiplier);

  bool operator <(Money other) => paise < other.paise;
  bool operator <=(Money other) => paise <= other.paise;
  bool operator >(Money other) => paise > other.paise;
  bool operator >=(Money other) => paise >= other.paise;

  /// Divides this monetary amount by [divisor] using half-up rounding to the
  /// nearest paisa, computed via [BigInt] to avoid overflow or float drift.
  Money divideAndRoundHalfUp(int divisor) {
    if (divisor == 0) {
      throw ArgumentError.value(divisor, 'divisor', 'Cannot divide by zero');
    }
    final dividend = BigInt.from(paise);
    final bigDivisor = BigInt.from(divisor);
    final isNeg = (dividend.isNegative) ^ (bigDivisor.isNegative);
    final absNum = dividend.abs();
    final absDen = bigDivisor.abs();
    final quotient = absNum ~/ absDen;
    final remainder = absNum % absDen;
    final rounded = (remainder * BigInt.two >= absDen)
        ? quotient + BigInt.one
        : quotient;
    final signed = isNeg ? -rounded : rounded;
    return Money.fromPaise(signed.toInt());
  }

  /// Computes `(this * numerator) / denominator` with half-up rounding via [BigInt].
  Money scaleRational(int numerator, int denominator) {
    if (denominator == 0) {
      throw ArgumentError.value(
        denominator,
        'denominator',
        'Cannot divide by zero',
      );
    }
    final numBig = BigInt.from(paise) * BigInt.from(numerator);
    final denBig = BigInt.from(denominator);
    final isNeg = numBig.isNegative ^ denBig.isNegative;
    final absNum = numBig.abs();
    final absDen = denBig.abs();
    final quotient = absNum ~/ absDen;
    final remainder = absNum % absDen;
    final rounded = (remainder * BigInt.two >= absDen)
        ? quotient + BigInt.one
        : quotient;
    final signed = isNeg ? -rounded : rounded;
    return Money.fromPaise(signed.toInt());
  }

  /// Computes percentage change from [base] to [current] in basis points
  /// (100 bps = 1.00%, 1 bps = 0.01%), rounded half-up with [BigInt].
  static int basisPointsChange(Money current, Money base) {
    if (base.isZero) return 0;
    final diff = BigInt.from(current.paise - base.paise) * BigInt.from(10000);
    final baseBig = BigInt.from(base.paise);
    final isNeg = diff.isNegative ^ baseBig.isNegative;
    final absNum = diff.abs();
    final absDen = baseBig.abs();
    final quotient = absNum ~/ absDen;
    final remainder = absNum % absDen;
    final rounded = (remainder * BigInt.two >= absDen)
        ? quotient + BigInt.one
        : quotient;
    return (isNeg ? -rounded : rounded).toInt();
  }

  /// Formats basis points (10000 = 100.00%) into e.g. `+2.45%` or `-0.85%`.
  static String formatBasisPoints(int bps, {bool showPlus = true}) {
    final sign = bps < 0 ? '-' : (showPlus && bps > 0 ? '+' : '');
    final absBps = bps.abs();
    final whole = absBps ~/ 100;
    final frac = (absBps % 100).toString().padLeft(2, '0');
    return '$sign$whole.$frac%';
  }

  /// Parses an exact decimal string into [Money], returning null if invalid.
  static Money? tryParse(String input) {
    final trimmed = input.trim().replaceAll(',', '');
    if (trimmed.isEmpty) return null;
    final match = RegExp(r'^([+-])?(\d+)(?:\.(\d{1,2}))?$').firstMatch(trimmed);
    if (match == null) return null;
    final signStr = match.group(1);
    final wholeStr = match.group(2)!;
    final fracStr = (match.group(3) ?? '').padRight(2, '0');
    final whole = int.tryParse(wholeStr);
    final frac = int.tryParse(fracStr);
    if (whole == null || frac == null) return null;
    final total = whole * 100 + frac;
    return Money.fromPaise(signStr == '-' ? -total : total);
  }

  /// Formats using Indian digit grouping (e.g. `₹5,00,000.00`, `+₹1,240.50`).
  String format({bool showSymbol = true, bool showPlus = false}) {
    final sign = paise < 0 ? '-' : (showPlus && paise > 0 ? '+' : '');
    final absPaise = paise.abs();
    final wholeRupees = absPaise ~/ 100;
    final decPaise = (absPaise % 100).toString().padLeft(2, '0');
    final groupedWhole = _formatIndianGrouping(wholeRupees);
    final currency = showSymbol ? '₹' : '';
    return '$sign$currency$groupedWhole.$decPaise';
  }

  /// Compact representation for tight summary badges (e.g. `₹1.25L` or `₹5,000`).
  String formatCompact() {
    final absPaise = paise.abs();
    final sign = paise < 0 ? '-' : '';
    if (absPaise >= 1000000000) {
      // >= 1 Crore (10^7 rupees = 10^9 paise)
      final crTenths = (BigInt.from(absPaise) ~/ BigInt.from(100000000)).toInt();
      return '$sign₹${crTenths ~/ 10}.${crTenths % 10}Cr';
    }
    if (absPaise >= 10000000) {
      // >= 1 Lakh (10^5 rupees = 10^7 paise)
      final lakhHundredths =
          (BigInt.from(absPaise) ~/ BigInt.from(100000)).toInt();
      final whole = lakhHundredths ~/ 100;
      final dec = (lakhHundredths % 100).toString().padLeft(2, '0');
      return '$sign₹$whole.$dec L';
    }
    return format();
  }

  static String _formatIndianGrouping(int number) {
    final str = number.toString();
    if (str.length <= 3) return str;
    final lastThree = str.substring(str.length - 3);
    final rest = str.substring(0, str.length - 3);
    final buf = StringBuffer();
    for (var i = 0; i < rest.length; i++) {
      final remainingFromEnd = rest.length - i;
      buf.write(rest[i]);
      if (remainingFromEnd > 1 && remainingFromEnd.isOdd) {
        buf.write(',');
      }
    }
    buf.write(',');
    buf.write(lastThree);
    return buf.toString();
  }

  @override
  int compareTo(Money other) => paise.compareTo(other.paise);

  @override
  bool operator ==(Object other) =>
      identical(this, other) || (other is Money && other.paise == paise);

  @override
  int get hashCode => paise.hashCode;

  @override
  String toString() => format();
}
