import 'package:flutter_test/flutter_test.dart';
import 'package:veegil/features/transactions/models/transaction_type.dart';

void main() {
  group('TransactionType', () {
    test('has credit and debit values', () {
      expect(TransactionType.values, [
        TransactionType.credit,
        TransactionType.debit,
      ]);
    });

    test('parses credit from string', () {
      expect(TransactionType.fromString('credit'), TransactionType.credit);
      expect(TransactionType.fromString('CREDIT'), TransactionType.credit);
    });

    test('parses debit from string', () {
      expect(TransactionType.fromString('debit'), TransactionType.debit);
      expect(TransactionType.fromString('DEBIT'), TransactionType.debit);
    });

    test('throws on invalid string', () {
      expect(
        () => TransactionType.fromString('invalid'),
        throwsA(isA<ArgumentError>()),
      );
    });
  });
}
