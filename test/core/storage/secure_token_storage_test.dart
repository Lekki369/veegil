import 'package:flutter_test/flutter_test.dart';
import 'package:veegil/core/storage/secure_token_storage.dart';

void main() {
  group('SecureTokenStorage', () {
    setUp(() async {
      await SecureTokenStorage().clearToken();
    });

    test('is a singleton', () {
      expect(SecureTokenStorage(), same(SecureTokenStorage()));
    });

    test('returns null when no token saved', () async {
      expect(await SecureTokenStorage().getToken(), isNull);
    });

    test('returns saved token', () async {
      await SecureTokenStorage().saveToken('jwt-abc');

      expect(await SecureTokenStorage().getToken(), 'jwt-abc');
    });

    test('token without expiry never expires', () async {
      await SecureTokenStorage().saveToken('jwt-abc');

      expect(await SecureTokenStorage().getToken(), 'jwt-abc');
      expect(await SecureTokenStorage().getToken(), 'jwt-abc');
    });

    test('token with future expiry is returned', () async {
      await SecureTokenStorage().saveToken('jwt-abc', expiresIn: 3600);

      expect(await SecureTokenStorage().getToken(), 'jwt-abc');
    });

    test('expired token returns null', () async {
      await SecureTokenStorage().saveToken('jwt-abc', expiresIn: -1);

      expect(await SecureTokenStorage().getToken(), isNull);
    });

    test('expired token is cleared from memory', () async {
      await SecureTokenStorage().saveToken('jwt-abc', expiresIn: -1);

      await SecureTokenStorage().getToken();

      expect(await SecureTokenStorage().getToken(), isNull);
    });

    test('clearToken removes the token', () async {
      await SecureTokenStorage().saveToken('jwt-abc');

      await SecureTokenStorage().clearToken();

      expect(await SecureTokenStorage().getToken(), isNull);
    });

    test('saving a new token replaces the previous one', () async {
      await SecureTokenStorage().saveToken('first');
      await SecureTokenStorage().saveToken('second');

      expect(await SecureTokenStorage().getToken(), 'second');
    });

    test('saving without expiry clears a previous expiry', () async {
      await SecureTokenStorage().saveToken('first', expiresIn: -1);
      await SecureTokenStorage().saveToken('second');

      expect(await SecureTokenStorage().getToken(), 'second');
    });
  });
}
