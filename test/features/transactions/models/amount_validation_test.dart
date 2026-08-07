import 'package:flutter_test/flutter_test.dart';
import 'package:veegil/core/models/money.dart';
import 'package:veegil/features/transactions/models/amount_validation.dart';

void main() {
  group('AmountValidation.parse', () {
    test('reads a plain decimal string as minor units', () {
      expect(AmountValidation.parse('1250.75'), const Money(125075));
    });

    test('strips thousands separators before parsing', () {
      expect(AmountValidation.parse('50,000.00'), const Money(5000000));
    });

    test('returns null for empty text', () {
      expect(AmountValidation.parse(''), isNull);
    });

    test('returns null for non-numeric text', () {
      expect(AmountValidation.parse('abc'), isNull);
      expect(AmountValidation.parse('₦500'), isNull);
    });
  });

  group('AmountValidation.problemWith', () {
    test('reports a missing amount for null', () {
      expect(AmountValidation.problemWith(null), AmountProblem.missing);
    });

    test('reports a missing amount for zero', () {
      expect(
        AmountValidation.problemWith(const Money(0)),
        AmountProblem.missing,
      );
    });

    test('reports a not positive amount for a negative value', () {
      expect(
        AmountValidation.problemWith(const Money(-100)),
        AmountProblem.notPositive,
      );
    });

    test('accepts a valid amount within the available balance', () {
      expect(
        AmountValidation.problemWith(
          const Money(500000),
          available: const Money(1000000),
        ),
        isNull,
      );
    });

    test('reports an amount above the available balance', () {
      expect(
        AmountValidation.problemWith(
          const Money(1000001),
          available: const Money(1000000),
        ),
        AmountProblem.aboveBalance,
      );
    });

    test('reports an amount above the transfer limit', () {
      expect(
        AmountValidation.problemWith(const Money(1000000001)),
        AmountProblem.aboveLimit,
      );
    });

    test('prefers the limit over the balance when both are exceeded', () {
      expect(
        AmountValidation.problemWith(
          const Money(1000000001),
          available: const Money(100),
        ),
        AmountProblem.aboveLimit,
      );
    });
  });

  group('AmountValidation.problemWith boundaries', () {
    test('allows an amount exactly equal to the available balance', () {
      expect(
        AmountValidation.problemWith(
          const Money(1000000),
          available: const Money(1000000),
        ),
        isNull,
      );
    });

    test('rejects one minor unit above the available balance', () {
      expect(
        AmountValidation.problemWith(
          const Money(1000001),
          available: const Money(1000000),
        ),
        AmountProblem.aboveBalance,
      );
    });

    test('allows an amount exactly equal to the limit', () {
      expect(AmountValidation.problemWith(AmountValidation.limit), isNull);
    });

    test('rejects one minor unit above the limit', () {
      expect(
        AmountValidation.problemWith(
          Money(AmountValidation.limit.minorUnits + 1),
        ),
        AmountProblem.aboveLimit,
      );
    });
  });

  group('AmountValidation.problemWith without an available balance', () {
    test('skips the balance rule entirely', () {
      expect(AmountValidation.problemWith(const Money(999999999)), isNull);
    });

    test('still applies the limit rule', () {
      expect(
        AmountValidation.problemWith(
          Money(AmountValidation.limit.minorUnits + 1),
        ),
        AmountProblem.aboveLimit,
      );
    });

    test('still reports a missing amount for zero', () {
      expect(
        AmountValidation.problemWith(const Money(0)),
        AmountProblem.missing,
      );
    });
  });

  group('AmountValidation.messageFor', () {
    test('returns no message when there is no problem', () {
      expect(AmountValidation.messageFor(null), isNull);
    });

    test('returns no message for a missing amount so an untouched field '
        'shows no error', () {
      expect(AmountValidation.messageFor(AmountProblem.missing), isNull);
    });

    test('asks for an amount greater than zero when not positive', () {
      expect(
        AmountValidation.messageFor(AmountProblem.notPositive),
        'Enter an amount greater than zero.',
      );
    });

    test('names the formatted limit when above it', () {
      expect(
        AmountValidation.messageFor(AmountProblem.aboveLimit),
        'Enter ₦10,000,000.00 or less.',
      );
    });

    test('names the formatted balance when above it', () {
      expect(
        AmountValidation.messageFor(
          AmountProblem.aboveBalance,
          available: const Money(23992550),
        ),
        contains('₦239,925.50'),
      );
    });

    test('falls back to a generic message when no balance is supplied', () {
      expect(
        AmountValidation.messageFor(AmountProblem.aboveBalance),
        'Amount exceeds your available balance.',
      );
    });
  });
}
