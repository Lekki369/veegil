import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:veegil/core/security/biometric_result.dart';
import 'package:veegil/features/auth/providers/auth_providers.dart';
import 'package:veegil/features/auth/providers/biometric_providers.dart';
import 'package:veegil/features/auth/repositories/auth_repository.dart';
import 'package:veegil/features/home/providers/balance_obfuscation_provider.dart';

import '../../../support/fake_biometric_credential_store.dart';
import '../../../support/fake_http_client_adapter.dart';
import '../../../support/fake_token_storage.dart';

void main() {
  const account = '08134763507';

  late FakeBiometricCredentialStore store;
  late FakeHttpClientAdapter adapter;

  setUp(() {
    store = FakeBiometricCredentialStore(storedPassword: 'stored-password');
    adapter = FakeHttpClientAdapter()
      ..responseBody = {
        'data': {
          'token': 'jwt',
          'expiresIn': 3600,
          'user': {
            'phoneNumber': account,
            'balance': 5000.0,
            'created': '2026-01-15T08:00:00.000Z',
          },
        },
      };
  });

  Future<ProviderContainer> containerWith({required int storedFailures}) async {
    SharedPreferences.setMockInitialValues({
      'biometric_enabled': true,
      'biometric_account': account,
      'biometric_failure_count': storedFailures,
    });

    final dio = Dio(BaseOptions(baseUrl: 'https://example.test/api/v1'))
      ..httpClientAdapter = adapter;

    final container = ProviderContainer(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(
          await SharedPreferences.getInstance(),
        ),
        biometricCredentialStoreProvider.overrideWithValue(store),
        authRepositoryProvider.overrideWithValue(
          AuthRepository(dio: dio, tokenStorage: FakeTokenStorage()),
        ),
      ],
    );
    addTearDown(container.dispose);

    await container.read(authNotifierProvider.future);
    return container;
  }

  group('Logging in with a password after failed biometrics', () {
    test('clears the accumulated failures', () async {
      final container = await containerWith(
        storedFailures: BiometricLockout.allowedFailures - 1,
      );

      await container
          .read(authNotifierProvider.notifier)
          .login(account, 'stored-password');

      expect(container.read(biometricFailureCountProvider), 0);
    });

    test('restores the full allowance for the next session', () async {
      final container = await containerWith(
        storedFailures: BiometricLockout.allowedFailures - 1,
      );

      await container
          .read(authNotifierProvider.notifier)
          .login(account, 'stored-password');

      store.readResult = BiometricResult.failed;
      final unlock = await container
          .read(authNotifierProvider.notifier)
          .loginWithBiometrics();

      expect(unlock.biometricsDisabled, isFalse);
      expect(container.read(biometricEnabledProvider), isTrue);
    });

    test('leaves the enrolment usable', () async {
      final container = await containerWith(
        storedFailures: BiometricLockout.allowedFailures - 1,
      );

      await container
          .read(authNotifierProvider.notifier)
          .login(account, 'stored-password');

      expect(container.read(biometricEnabledProvider), isTrue);
      expect(container.read(biometricAccountProvider), account);
    });

    test('a failed login leaves the count untouched', () async {
      adapter.statusCode = 401;
      adapter.responseBody = {'message': 'Invalid credentials'};

      final container = await containerWith(
        storedFailures: BiometricLockout.allowedFailures - 1,
      );

      await container
          .read(authNotifierProvider.notifier)
          .login(account, 'wrong-password');

      expect(
        container.read(biometricFailureCountProvider),
        BiometricLockout.allowedFailures - 1,
      );
    });
  });

  group('Unlocking with biometrics after failures', () {
    test('a successful unlock clears the accumulated failures', () async {
      final container = await containerWith(
        storedFailures: BiometricLockout.allowedFailures - 1,
      );

      final unlock = await container
          .read(authNotifierProvider.notifier)
          .loginWithBiometrics();

      expect(unlock.handled, isTrue);
      expect(container.read(biometricFailureCountProvider), 0);
    });
  });
}
