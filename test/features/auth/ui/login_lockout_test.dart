import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:veegil/core/security/biometric_availability.dart';
import 'package:veegil/core/security/biometric_result.dart';
import 'package:veegil/features/auth/models/user_model.dart';
import 'package:veegil/features/auth/providers/auth_providers.dart';
import 'package:veegil/features/auth/providers/biometric_providers.dart';
import 'package:veegil/features/auth/ui/login_screen.dart';
import 'package:veegil/features/home/providers/balance_obfuscation_provider.dart';

import '../../../support/fake_biometric_credential_store.dart';

void main() {
  const account = '08134763507';

  late FakeBiometricCredentialStore store;

  setUp(() {
    store = FakeBiometricCredentialStore(storedPassword: 'stored-password');
  });

  Future<SharedPreferences> seedPrefs({int storedFailures = 0}) async {
    SharedPreferences.setMockInitialValues({
      'biometric_account': account,
      'biometric_enabled': true,
      'biometric_failure_count': storedFailures,
    });
    return SharedPreferences.getInstance();
  }

  Future<ProviderContainer> pumpLoginWith(
    WidgetTester tester,
    SharedPreferences prefs,
  ) async {
    final container = ProviderContainer(
      overrides: [
        authNotifierProvider.overrideWith(SignedOutAuthNotifier.new),
        sharedPreferencesProvider.overrideWithValue(prefs),
        biometricCredentialStoreProvider.overrideWithValue(store),
        biometricAvailabilityProvider.overrideWith(
          (_) async => BiometricAvailability.available,
        ),
      ],
    );
    addTearDown(container.dispose);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(home: LoginScreen()),
      ),
    );
    await tester.pumpAndSettle();

    return container;
  }

  Future<void> tapUnlock(WidgetTester tester) async {
    await tester.tap(find.text('Log in with biometrics'));
    await tester.pumpAndSettle();
  }

  group('LoginScreen biometric lockout', () {
    testWidgets('counts a failed unlock against the allowance', (tester) async {
      store.readResult = BiometricResult.failed;

      final container = await pumpLoginWith(tester, await seedPrefs());
      await tapUnlock(tester);

      expect(container.read(biometricFailureCountProvider), 1);
      expect(container.read(biometricEnabledProvider), isTrue);
    });

    testWidgets('does not count a cancelled prompt', (tester) async {
      store.readResult = BiometricResult.cancelled;

      final container = await pumpLoginWith(tester, await seedPrefs());
      await tapUnlock(tester);

      expect(container.read(biometricFailureCountProvider), 0);
    });

    testWidgets('disables biometrics on the fifth failed unlock', (tester) async {
      store.readResult = BiometricResult.failed;

      final container = await pumpLoginWith(
        tester,
        await seedPrefs(storedFailures: BiometricLockout.allowedFailures - 1),
      );
      await tapUnlock(tester);

      expect(container.read(biometricEnabledProvider), isFalse);
    });

    testWidgets('tells the user why biometrics stopped working', (tester) async {
      store.readResult = BiometricResult.failed;

      await pumpLoginWith(
        tester,
        await seedPrefs(storedFailures: BiometricLockout.allowedFailures - 1),
      );
      await tapUnlock(tester);

      expect(find.text(BiometricLockout.message), findsOne);
    });

    testWidgets('withdraws the unlock button once locked out', (tester) async {
      store.readResult = BiometricResult.failed;

      await pumpLoginWith(
        tester,
        await seedPrefs(storedFailures: BiometricLockout.allowedFailures - 1),
      );
      await tapUnlock(tester);

      expect(find.text('Log in with biometrics'), findsNothing);
    });

    testWidgets('stays locked out after a restart', (tester) async {
      store.readResult = BiometricResult.failed;

      final prefs = await seedPrefs(
        storedFailures: BiometricLockout.allowedFailures - 1,
      );
      await pumpLoginWith(tester, prefs);
      await tapUnlock(tester);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpAndSettle();

      final container = await pumpLoginWith(tester, prefs);

      expect(container.read(biometricEnabledProvider), isFalse);
      expect(find.text('Log in with biometrics'), findsNothing);
    });
  });
}

class SignedOutAuthNotifier extends AuthNotifier {
  @override
  Future<UserModel?> build() async => null;

  @override
  Future<void> login(String phone, String password) async {}
}
