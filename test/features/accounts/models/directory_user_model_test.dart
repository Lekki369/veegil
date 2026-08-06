import 'package:flutter_test/flutter_test.dart';
import 'package:veegil/features/accounts/models/directory_user_model.dart';

void main() {
  group('DirectoryUser', () {
    test('parses from json', () {
      final user = DirectoryUser.fromJson({
        'phoneNumber': '08012345678',
        'created': '2026-01-15T08:00:00.000Z',
      });

      expect(user.phoneNumber, '08012345678');
      expect(user.created, DateTime.parse('2026-01-15T08:00:00.000Z'));
    });

    test('two users parsed from the same json are equal', () {
      final json = {
        'phoneNumber': '08012345678',
        'created': '2026-01-15T08:00:00.000Z',
      };

      expect(DirectoryUser.fromJson(json), DirectoryUser.fromJson(json));
    });

    test('users with different phone numbers are not equal', () {
      expect(
        DirectoryUser.fromJson({
          'phoneNumber': '08011111111',
          'created': '2026-01-15T08:00:00.000Z',
        }),
        isNot(DirectoryUser.fromJson({
          'phoneNumber': '08022222222',
          'created': '2026-01-15T08:00:00.000Z',
        })),
      );
    });
  });
}
