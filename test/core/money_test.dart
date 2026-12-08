import 'package:flutter_test/flutter_test.dart';
import 'package:pulse_trade/core/money/money.dart';

void main() {
  group('Money exact decimal arithmetic', () {
    test('avoids IEEE-754 floating point drift on addition and multiplication', () {
      final a = Money.parse('0.10');
      final b = Money.parse('0.20');
      expect(a + b, Money.parse('0.30'));
      expect((a + b).format(), '₹0.30');

      final price = Money.parse('2945.55');
      final total = price * 37;
      expect(total.paise, 294555 * 37);
      expect(total.format(), '₹1,08,985.35');
    });

    test('parses and formats Indian grouping with signs', () {
      expect(Money.fromRupees(500000).format(), '₹5,00,000.00');
      expect(Money.fromRupees(1234567, 89).format(), '₹12,34,567.89');
      expect(Money.parse('-1240.5').format(), '-₹1,240.50');
      expect(Money.parse('250.05').format(showPlus: true), '+₹250.05');
      expect(Money.zero.format(showPlus: true), '₹0.00');
    });

    test('divideAndRoundHalfUp and scaleRational round deterministically', () {
      // ₹100.01 / 2 = ₹50.005 -> half-up = ₹50.01
      expect(
        Money.parse('100.01').divideAndRoundHalfUp(2),
        Money.parse('50.01'),
      );
      // ₹302.00 / 3 = ₹100.6666... -> ₹100.67
      expect(
        Money.parse('302.00').divideAndRoundHalfUp(3),
        Money.parse('100.67'),
      );
      // Scale rational (₹302.00 * 2 / 3) = 20133.33... -> ₹201.33
      expect(
        Money.parse('302.00').scaleRational(2, 3),
        Money.parse('201.33'),
      );
    });

    test('basisPointsChange computes exact percentage change', () {
      final base = Money.parse('1000.00');
      final up = Money.parse('1025.50');
      final down = Money.parse('987.50');

      expect(Money.basisPointsChange(up, base), 255);
      expect(Money.formatBasisPoints(255), '+2.55%');

      expect(Money.basisPointsChange(down, base), -125);
      expect(Money.formatBasisPoints(-125), '-1.25%');
    });
  });
}
