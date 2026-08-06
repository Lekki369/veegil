import 'package:flutter_test/flutter_test.dart';
import 'package:veegil/features/transactions/models/transaction_sync_status.dart';

void main() {
  group('TransactionSyncStatus', () {
    test('has pending, confirmed, and failed values', () {
      expect(TransactionSyncStatus.values, [
        TransactionSyncStatus.pending,
        TransactionSyncStatus.confirmed,
        TransactionSyncStatus.failed,
      ]);
    });

    test('parses from string case-insensitively', () {
      expect(
        TransactionSyncStatus.fromString('pending'),
        TransactionSyncStatus.pending,
      );
      expect(
        TransactionSyncStatus.fromString('CONFIRMED'),
        TransactionSyncStatus.confirmed,
      );
      expect(
        TransactionSyncStatus.fromString('Failed'),
        TransactionSyncStatus.failed,
      );
    });

    test('throws on invalid string', () {
      expect(
        () => TransactionSyncStatus.fromString('invalid'),
        throwsA(isA<ArgumentError>()),
      );
    });
  });
}
