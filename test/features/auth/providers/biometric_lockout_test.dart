import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:veegil/features/auth/providers/biometric_providers.dart';
import 'package:veegil/features/home/providers/balance_obfuscation_provider.dart';

import '../../../support/fake_biometric_credential_store.dart';

void main() {
  late FakeBiometricCredentialStore store;

  const enrolled = {
    'biometric_enabled': true,
    'biometric_account': '08134763507',
  };

  setUp(() {
    store = FakeBiometricCredentialStore(storedPassword: 'stored-password');
  });

  Future<ProviderContainer> containerWith(Map<String, Object> values) async {
    SharedPreferences.setMockInitialValues(values);
    final prefs = await SharedPreferences.getInstance();

    final container = ProviderContainer(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        biometricCredentialStoreProvider.overrideWithValue(store),
      ],
    );
    addTearDown(container.dispose);
    return container;
  }

  group('BiometricLockout counting failures', () {
    test('starts with no failures recorded', () async {
      final container = await containerWith(enrolled);

      expect(container.read(biometricFailureCountProvider), 0);
    });

    test('does not disable biometrics before the fifth failure', () async {
      final container = await containerWith(enrolled);
      final lockout = container.read(biometricLockoutProvider);

      for (var attempt = 1; attempt < BiometricLockout.allowedFailures; attempt++) {
        expect(await lockout.recordFailure(), isFalse);
      }

      expect(container.read(biometricEnabledProvider), isTrue);
      expect(store.storedPassword, 'stored-password');
    });

    test('disables biometrics on the fifth failure', () async {
      final container = await containerWith(enrolled);
      final lockout = container.read(biometricLockoutProvider);

      var disabled = false;
      for (var attempt = 0; attempt < BiometricLockout.allowedFailures; attempt++) {
        disabled = await lockout.recordFailure();
      }

      expect(disabled, isTrue);
      expect(container.read(biometricEnabledProvider), isFalse);
    });

    test('wipes the stored password when it disables biometrics', () async {
      final container = await containerWith(enrolled);
      final lockout = container.read(biometricLockoutProvider);

      for (var attempt = 0; attempt < BiometricLockout.allowedFailures; attempt++) {
        await lockout.recordFailure();
      }

      expect(store.storedPassword, isNull);
      expect(container.read(biometricAccountProvider), isNull);
    });
  });

  group('BiometricLockout persistence', () {
    test('keeps the count across a restart', () async {
      final container = await containerWith(enrolled);
      await container.read(biometricLockoutProvider).recordFailure();
      await container.read(biometricLockoutProvider).recordFailure();

      expect(
        container.read(sharedPreferencesProvider).getInt('biometric_failure_count'),
        2,
      );
    });

    test('a restart with four stored failures still disables on the next one', () async {
      final container = await containerWith({
        ...enrolled,
        'biometric_failure_count': BiometricLockout.allowedFailures - 1,
      });

      expect(await container.read(biometricLockoutProvider).recordFailure(), isTrue);
      expect(container.read(biometricEnabledProvider), isFalse);
    });
  });

  group('BiometricLockout resetting', () {
    test('a success clears the accumulated failures', () async {
      final container = await containerWith({
        ...enrolled,
        'biometric_failure_count': BiometricLockout.allowedFailures - 1,
      });

      await container.read(biometricLockoutProvider).recordSuccess();

      expect(container.read(biometricFailureCountProvider), 0);
    });

    test('a success restores the full allowance', () async {
      final container = await containerWith({
        ...enrolled,
        'biometric_failure_count': BiometricLockout.allowedFailures - 1,
      });
      final lockout = container.read(biometricLockoutProvider);

      await lockout.recordSuccess();

      expect(await lockout.recordFailure(), isFalse);
      expect(container.read(biometricEnabledProvider), isTrue);
    });

    test('a success removes the count from storage', () async {
      final container = await containerWith({
        ...enrolled,
        'biometric_failure_count': 3,
      });

      await container.read(biometricLockoutProvider).recordSuccess();

      expect(
        container.read(sharedPreferencesProvider).containsKey('biometric_failure_count'),
        isFalse,
      );
    });

    test('re-enrolling starts from a clean slate', () async {
      final container = await containerWith({
        'biometric_failure_count': BiometricLockout.allowedFailures,
      });

      await container.read(biometricEnrolmentProvider).enrol(
            phoneNumber: '08134763507',
            password: 'fresh-password',
          );

      expect(container.read(biometricFailureCountProvider), 0);
    });
  });
}
