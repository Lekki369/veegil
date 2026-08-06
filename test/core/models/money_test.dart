import 'package:flutter_test/flutter_test.dart';
import 'package:veegil/core/models/money.dart';

void main() {
  group('Money', () {
    test('creates from double with correct minor units', () {
      final money = Money.fromDouble(12.50);
      expect(money.minorUnits, 1250);
    });

    test('converts to double correctly', () {
      const money = Money(1250);
      expect(money.asDouble, 12.50);
    });

    test('formats with default NGN currency', () {
      final money = Money.fromDouble(1234.56);
      expect(money.formatted(), '₦1,234.56');
    });

    test('formats with custom currency code', () {
      final money = Money.fromDouble(1234.56);
      expect(money.formatted(currencyCode: 'USD'), r'$1,234.56');
    });

    test('handles zero correctly', () {
      final money = Money.fromDouble(0);
      expect(money.minorUnits, 0);
      expect(money.asDouble, 0.0);
    });

    test('handles negative amounts', () {
      final money = Money.fromDouble(-50.25);
      expect(money.minorUnits, -5025);
      expect(money.asDouble, -50.25);
    });

    test('equality works correctly', () {
      const money1 = Money(1000);
      const money2 = Money(1000);
      const money3 = Money(2000);

      expect(money1, money2);
      expect(money1, isNot(money3));
    });

    test('rounds floating point correctly', () {
      final money = Money.fromDouble(10.999);
      expect(money.minorUnits, 1100);
    });
  });
}
