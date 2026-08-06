import 'package:flutter_test/flutter_test.dart';
import 'package:veegil/core/models/money.dart';
import 'package:veegil/features/transactions/models/transaction_model.dart';
import 'package:veegil/features/transactions/models/transaction_type.dart';

void main() {
  final json = {
    'id': 'tx_1',
    'type': 'credit',
    'amount': 150.75,
    'phoneNumber': '08012345678',
    'counterparty': '08087654321',
    'balance': 2000.00,
    'note': 'transfer_in',
    'created': '2026-08-06T10:30:00.000Z',
  };

  group('TransactionModel.fromJson', () {
    test('parses every field', () {
      final model = TransactionModel.fromJson(json);

      expect(model.id, 'tx_1');
      expect(model.type, TransactionType.credit);
      expect(model.amount, Money.fromDouble(150.75));
      expect(model.phoneNumber, '08012345678');
      expect(model.counterparty, '08087654321');
      expect(model.balance, Money.fromDouble(2000.00));
      expect(model.note, 'transfer_in');
      expect(model.created, DateTime.parse('2026-08-06T10:30:00.000Z'));
    });

    test('converts amounts to minor units', () {
      final model = TransactionModel.fromJson(json);

      expect(model.amount.minorUnits, 15075);
      expect(model.balance.minorUnits, 200000);
    });

    test('accepts an integer amount', () {
      final model = TransactionModel.fromJson({...json, 'amount': 100});

      expect(model.amount.minorUnits, 10000);
    });

    test('allows a null counterparty and note', () {
      final model = TransactionModel.fromJson({
        ...json,
        'counterparty': null,
        'note': null,
      });

      expect(model.counterparty, isNull);
      expect(model.note, isNull);
    });

    test('throws on an unknown transaction type', () {
      expect(
        () => TransactionModel.fromJson({...json, 'type': 'reversal'}),
        throwsA(isA<ArgumentError>()),
      );
    });
  });

  group('TransactionModel.toJson', () {
    test('round-trips back to an equal model', () {
      final model = TransactionModel.fromJson(json);

      expect(TransactionModel.fromJson(model.toJson()), model);
    });

    test('emits amounts as doubles', () {
      final model = TransactionModel.fromJson(json);

      expect(model.toJson()['amount'], 150.75);
      expect(model.toJson()['balance'], 2000.00);
    });
  });

  group('TransactionModel equality', () {
    test('two models parsed from the same json are equal', () {
      expect(TransactionModel.fromJson(json), TransactionModel.fromJson(json));
    });

    test('models differing by id are not equal', () {
      expect(
        TransactionModel.fromJson(json),
        isNot(TransactionModel.fromJson({...json, 'id': 'tx_2'})),
      );
    });
  });
}
