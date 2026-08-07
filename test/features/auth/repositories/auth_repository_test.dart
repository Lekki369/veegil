import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:veegil/core/network/exceptions/api_exception.dart';
import 'package:veegil/core/storage/secure_token_storage.dart';
import 'package:veegil/features/auth/repositories/auth_repository.dart';

import '../../../support/fake_http_client_adapter.dart';
import '../../../support/fake_token_storage.dart';

void main() {
  late FakeHttpClientAdapter adapter;
  late FakeTokenStorage storage;
  late AuthRepository repository;

  const userJson = {
    'phoneNumber': '08012345678',
    'balance': 5000.0,
    'created': '2026-01-15T08:00:00.000Z',
  };

  setUp(() {
    adapter = FakeHttpClientAdapter();
    storage = FakeTokenStorage();
    final dio = Dio(BaseOptions(baseUrl: 'https://example.test/api/v1'))
      ..httpClientAdapter = adapter;
    repository = AuthRepository(dio: dio, tokenStorage: storage);
  });

  group('AuthRepository.authenticate', () {
    setUp(() {
      adapter.responseBody = {
        'data': {
          'token': 'jwt_token',
          'expiresIn': 3600,
          'user': userJson,
        },
      };
    });

    test('returns the parsed user', () async {
      final user = await repository.authenticate('/auth/login', '08012345678', 'pw');

      expect(user.phoneNumber, '08012345678');
      expect(user.balance.minorUnits, 500000);
    });

    test('persists the token with the returned expiry', () async {
      await repository.authenticate('/auth/login', '08012345678', 'pw');

      expect(storage.savedToken, 'jwt_token');
      expect(storage.savedExpiresIn, 3600);
    });

    test('posts the credentials to the given path', () async {
      await repository.authenticate('/auth/register', '08012345678', 'pw');

      expect(adapter.lastRequest.path, '/auth/register');
      expect(adapter.lastRequest.method, 'POST');
      expect(adapter.lastRequest.data, {
        'phoneNumber': '08012345678',
        'password': 'pw',
      });
    });

    test('passes a null expiry through when the server omits it', () async {
      adapter.responseBody = {
        'data': {'token': 'jwt_token', 'user': userJson},
      };

      await repository.authenticate('/auth/login', '08012345678', 'pw');

      expect(storage.savedToken, 'jwt_token');
      expect(storage.savedExpiresIn, isNull);
    });

    test('throws the mapped message as an ApiException on failure', () async {
      adapter.statusCode = 401;
      adapter.responseBody = {'message': 'Invalid credentials'};

      await expectLater(
        repository.authenticate('/auth/login', '08012345678', 'pw'),
        throwsA(
          isA<ApiException>()
              .having((e) => e.message, 'message', 'Invalid credentials')
              .having((e) => e.statusCode, 'statusCode', 401),
        ),
      );
    });

    test('does not store a token when the request fails', () async {
      adapter.statusCode = 401;
      adapter.responseBody = {'message': 'Invalid credentials'};

      try {
        await repository.authenticate('/auth/login', '08012345678', 'pw');
      } catch (_) {}

      expect(storage.savedToken, isNull);
    });
  });

  group('AuthRepository.fetchCurrentUser', () {
    test('returns the parsed user from the data envelope', () async {
      adapter.responseBody = {'data': userJson};

      final user = await repository.fetchCurrentUser();

      expect(user.phoneNumber, '08012345678');
      expect(adapter.lastRequest.path, '/auth/me');
    });

    test('throws the mapped message as an ApiException on failure', () async {
      adapter.statusCode = 500;
      adapter.responseBody = {'message': 'Server exploded'};

      await expectLater(
        repository.fetchCurrentUser(),
        throwsA(isA<ApiException>()),
      );
    });
  });

  group('AuthRepository.logout', () {
    test('clears the stored token', () async {
      await storage.saveToken('jwt_token');

      await repository.logout();

      expect(storage.wasCleared, true);
      expect(await storage.getToken(), isNull);
    });

    test('is safe to call with no token stored', () async {
      await repository.logout();

      expect(await storage.getToken(), isNull);
    });
  });

  group('FakeTokenStorage', () {
    test('substitutes for the real storage contract', () {
      expect(storage, isA<SecureTokenStorage>());
    });
  });
}
