import 'package:flutter_test/flutter_test.dart';
import 'package:veegil/core/models/money.dart';
import 'package:veegil/features/auth/models/user_model.dart';

void main() {
  final json = {
    'phoneNumber': '08012345678',
    'balance': 5000.50,
    'created': '2026-01-15T08:00:00.000Z',
  };

  group('UserModel.fromJson', () {
    test('parses every field', () {
      final user = UserModel.fromJson(json);

      expect(user.phoneNumber, '08012345678');
      expect(user.balance, Money.fromDouble(5000.50));
      expect(user.created, DateTime.parse('2026-01-15T08:00:00.000Z'));
    });

    test('converts the balance to minor units', () {
      expect(UserModel.fromJson(json).balance.minorUnits, 500050);
    });

    test('accepts an integer balance', () {
      expect(
        UserModel.fromJson({...json, 'balance': 100}).balance.minorUnits,
        10000,
      );
    });

    test('accepts a zero balance', () {
      expect(
        UserModel.fromJson({...json, 'balance': 0}).balance.minorUnits,
        0,
      );
    });
  });

  group('UserModel.copyWith', () {
    test('replaces only the balance', () {
      final user = UserModel.fromJson(json);

      final updated = user.copyWith(balance: Money.fromDouble(999.99));

      expect(updated.balance.minorUnits, 99999);
      expect(updated.phoneNumber, user.phoneNumber);
      expect(updated.created, user.created);
    });

    test('returns an equal model when given no arguments', () {
      final user = UserModel.fromJson(json);

      expect(user.copyWith(), user);
    });
  });

  group('UserModel equality', () {
    test('two models parsed from the same json are equal', () {
      expect(UserModel.fromJson(json), UserModel.fromJson(json));
    });

    test('models differing by balance are not equal', () {
      expect(
        UserModel.fromJson(json),
        isNot(UserModel.fromJson({...json, 'balance': 1.0})),
      );
    });
  });
}
