import 'package:flutter_test/flutter_test.dart';
import 'package:veegil/features/transactions/models/transaction_action.dart';

void main() {
  group('TransactionAction', () {
    test('has deposit, transfer, and withdraw values', () {
      expect(TransactionAction.values, [
        TransactionAction.deposit,
        TransactionAction.transfer,
        TransactionAction.withdraw,
      ]);
    });

    test('parses from string case-insensitively', () {
      expect(TransactionAction.fromString('deposit'), TransactionAction.deposit);
      expect(TransactionAction.fromString('TRANSFER'), TransactionAction.transfer);
      expect(TransactionAction.fromString('Withdraw'), TransactionAction.withdraw);
    });

    test('throws on invalid string', () {
      expect(
        () => TransactionAction.fromString('invalid'),
        throwsA(isA<ArgumentError>()),
      );
    });
  });
}
