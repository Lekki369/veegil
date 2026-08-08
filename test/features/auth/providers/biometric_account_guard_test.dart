import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:veegil/features/auth/providers/auth_providers.dart';
import 'package:veegil/features/auth/repositories/auth_repository.dart';
import 'package:veegil/features/auth/providers/biometric_providers.dart';
import 'package:veegil/features/home/providers/balance_obfuscation_provider.dart';

import '../../../support/fake_biometric_credential_store.dart';
import '../../../support/fake_http_client_adapter.dart';
import '../../../support/fake_token_storage.dart';

void main() {
  late FakeBiometricCredentialStore store;
  late FakeHttpClientAdapter adapter;

  Map<String, dynamic> loginBodyFor(String phoneNumber) {
    return {
      'data': {
        'token': 'jwt',
        'expiresIn': 3600,
        'user': {
          'phoneNumber': phoneNumber,
          'balance': 5000.0,
          'created': '2026-01-15T08:00:00.000Z',
        },
      },
    };
  }

  Future<ProviderContainer> containerWith(Map<String, Object> prefs) async {
    SharedPreferences.setMockInitialValues(prefs);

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

  setUp(() {
    store = FakeBiometricCredentialStore(storedPassword: 'account-a-password');
    adapter = FakeHttpClientAdapter();
  });

  const enrolledToA = {
    'biometric_enabled': true,
    'biometric_account': '08134763507',
  };

  group('Biometric enrolment when a different account logs in', () {
    test('wipes the stored password so it cannot be replayed', () async {
      adapter.responseBody = loginBodyFor('08100177435');
      final container = await containerWith(enrolledToA);

      await container
          .read(authNotifierProvider.notifier)
          .login('08100177435', 'account-b-password');

      expect(store.storedPassword, isNull);
      expect(store.clearCount, 1);
    });

    test('turns the opt-in off so payments fall back to the password', () async {
      adapter.responseBody = loginBodyFor('08100177435');
      final container = await containerWith(enrolledToA);

      await container
          .read(authNotifierProvider.notifier)
          .login('08100177435', 'account-b-password');

      expect(container.read(biometricEnabledProvider), isFalse);
      expect(container.read(biometricAccountProvider), isNull);
    });

    test('keeps the enrolment when the same account logs back in', () async {
      adapter.responseBody = loginBodyFor('08134763507');
      final container = await containerWith(enrolledToA);

      await container
          .read(authNotifierProvider.notifier)
          .login('08134763507', 'account-a-password');

      expect(store.storedPassword, 'account-a-password');
      expect(container.read(biometricEnabledProvider), isTrue);
      expect(container.read(biometricAccountProvider), '08134763507');
    });

    test('wipes the enrolment when a different account signs up', () async {
      adapter.responseBody = loginBodyFor('08222222222');
      final container = await containerWith(enrolledToA);

      await container
          .read(authNotifierProvider.notifier)
          .signup('08222222222', 'account-c-password');

      expect(store.storedPassword, isNull);
      expect(container.read(biometricEnabledProvider), isFalse);
    });
  });

  group('Biometric enrolment on logout', () {
    test('survives so the same account can unlock next time', () async {
      adapter.responseBody = loginBodyFor('08134763507');
      final container = await containerWith(enrolledToA);

      await container.read(authNotifierProvider.notifier).logout();

      expect(store.storedPassword, 'account-a-password');
      expect(container.read(biometricEnabledProvider), isTrue);
      expect(container.read(biometricAccountProvider), '08134763507');
    });

    test('is dropped when a different account logs in afterwards', () async {
      adapter.responseBody = loginBodyFor('08100177435');
      final container = await containerWith(enrolledToA);
      container.listen(authNotifierProvider, (_, _) {});

      await container.read(authNotifierProvider.notifier).logout();
      await container
          .read(authNotifierProvider.notifier)
          .login('08100177435', 'account-b-password');

      expect(store.storedPassword, isNull);
      expect(container.read(biometricEnabledProvider), isFalse);
      expect(container.read(biometricAccountProvider), isNull);
    });
  });
}
