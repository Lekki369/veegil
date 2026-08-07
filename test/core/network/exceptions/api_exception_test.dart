import 'package:flutter_test/flutter_test.dart';
import 'package:veegil/core/models/money.dart';
import 'package:veegil/core/network/exceptions/api_exception.dart';

void main() {
  group('ApiException', () {
    test('is an Exception', () {
      expect(const ApiException(message: 'boom'), isA<Exception>());
    });

    test('carries the message, code, balance and status code', () {
      const error = ApiException(
        message: 'Insufficient balance',
        code: 'INSUFFICIENT_FUNDS',
        balance: Money(26581350),
        statusCode: 400,
      );

      expect(error.message, 'Insufficient balance');
      expect(error.code, 'INSUFFICIENT_FUNDS');
      expect(error.balance, const Money(26581350));
      expect(error.statusCode, 400);
    });

    test('leaves the code, balance and status code null when not supplied', () {
      const error = ApiException(message: 'boom');

      expect(error.code, isNull);
      expect(error.balance, isNull);
      expect(error.statusCode, isNull);
    });
  });

  group('ApiException.toString', () {
    test('returns the message verbatim so existing display paths keep working', () {
      const error = ApiException(message: 'Invalid credentials');

      expect(error.toString(), 'Invalid credentials');
    });

    test('omits the code and balance from the displayed text', () {
      const error = ApiException(
        message: 'Insufficient balance. You have ₦265,813.50 available.',
        code: 'INSUFFICIENT_FUNDS',
        balance: Money(26581350),
        statusCode: 400,
      );

      expect(
        error.toString(),
        'Insufficient balance. You have ₦265,813.50 available.',
      );
    });
  });

  group('ApiException.isInsufficientFunds', () {
    test('is true for the insufficient funds code', () {
      const error = ApiException(
        message: 'Insufficient balance',
        code: ApiException.insufficientFundsCode,
      );

      expect(error.isInsufficientFunds, isTrue);
    });

    test('is false for another code', () {
      const error = ApiException(message: 'Nope', code: 'ACCOUNT_NOT_FOUND');

      expect(error.isInsufficientFunds, isFalse);
    });

    test('is false when there is no code', () {
      expect(
        const ApiException(message: 'Nope').isInsufficientFunds,
        isFalse,
      );
    });

    test('matches the code the server actually sends', () {
      expect(ApiException.insufficientFundsCode, 'INSUFFICIENT_FUNDS');
    });
  });
}
