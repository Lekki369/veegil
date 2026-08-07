import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:veegil/core/models/money.dart';
import 'package:veegil/core/security/biometric_availability.dart';
import 'package:veegil/features/auth/models/user_model.dart';
import 'package:veegil/features/auth/providers/auth_providers.dart';
import 'package:veegil/features/auth/providers/biometric_providers.dart';
import 'package:veegil/features/auth/providers/remembered_phone_provider.dart';
import 'package:veegil/features/home/providers/balance_obfuscation_provider.dart';
import 'package:veegil/features/home/ui/settings_bottom_sheet.dart';

import '../../../support/fake_auth_notifier.dart';
import '../../../support/fake_biometric_credential_store.dart';

void main() {
  const biometricTile = 'Approve payments with biometrics';
  const rememberTile = 'Remember my phone number';

  final user = UserModel(
    phoneNumber: '08134763507',
    balance: Money.fromDouble(5000),
    created: DateTime(2026, 1, 1),
  );

  late FakeBiometricCredentialStore store;

  setUp(() => store = FakeBiometricCredentialStore());

  Future<ProviderContainer> pumpSheet(
    WidgetTester tester, {
    BiometricAvailability availability = BiometricAvailability.available,
    Map<String, Object> prefs = const {},
    bool passwordMatches = true,
  }) async {
    SharedPreferences.setMockInitialValues(prefs);

    final container = ProviderContainer(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(
          await SharedPreferences.getInstance(),
        ),
        authNotifierProvider.overrideWith(
          () => FakeAuthNotifier(user, passwordMatches: passwordMatches),
        ),
        biometricAvailabilityProvider.overrideWith((_) async => availability),
        biometricCredentialStoreProvider.overrideWithValue(store),
      ],
    );
    addTearDown(container.dispose);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(
          home: Scaffold(body: SettingsBottomSheet()),
        ),
      ),
    );
    await tester.pumpAndSettle();

    return container;
  }

  SwitchListTile tileFor(WidgetTester tester, String title) {
    return tester.widget<SwitchListTile>(
      find.ancestor(
        of: find.text(title),
        matching: find.byType(SwitchListTile),
      ),
    );
  }

  group('SettingsBottomSheet biometric toggle', () {
    testWidgets('starts off when the user has never opted in', (tester) async {
      await pumpSheet(tester);

      expect(tileFor(tester, biometricTile).value, isFalse);
    });

    testWidgets('shows the enrolled state when the user has opted in', (tester) async {
      await pumpSheet(tester, prefs: {'biometric_enabled': true});

      expect(tileFor(tester, biometricTile).value, isTrue);
    });

    testWidgets('asks for the password before storing anything', (tester) async {
      await pumpSheet(tester);

      await tester.tap(find.text(biometricTile));
      await tester.pumpAndSettle();

      expect(find.text('Confirm it is you'), findsOneWidget);
      expect(store.storedPassword, isNull);
    });

    testWidgets('stores the password once it has been verified', (tester) async {
      final container = await pumpSheet(tester);

      await tester.tap(find.text(biometricTile));
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField), 'correct-horse');
      await tester.tap(find.text('Confirm'));
      await tester.pumpAndSettle();

      expect(store.storedPassword, 'correct-horse');
      expect(container.read(biometricEnabledProvider), isTrue);
      expect(container.read(biometricAccountProvider), '08134763507');
    });

    testWidgets('stores nothing when the password is wrong', (tester) async {
      final container = await pumpSheet(tester, passwordMatches: false);

      await tester.tap(find.text(biometricTile));
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField), 'wrong');
      await tester.tap(find.text('Confirm'));
      await tester.pumpAndSettle();

      expect(store.storedPassword, isNull);
      expect(container.read(biometricEnabledProvider), isFalse);
    });

    testWidgets('forgets the stored password when switched off', (tester) async {
      final container = await pumpSheet(
        tester,
        prefs: {
          'biometric_enabled': true,
          'biometric_account': '08134763507',
        },
      );

      await tester.tap(find.text(biometricTile));
      await tester.pumpAndSettle();

      expect(store.clearCount, 1);
      expect(container.read(biometricEnabledProvider), isFalse);
      expect(container.read(biometricAccountProvider), isNull);
    });

    testWidgets('cannot be turned on when the device has no hardware', (tester) async {
      await pumpSheet(
        tester,
        availability: BiometricAvailability.noHardware,
      );

      expect(tileFor(tester, biometricTile).onChanged, isNull);
    });

    testWidgets('explains why the toggle is unavailable', (tester) async {
      await pumpSheet(
        tester,
        availability: BiometricAvailability.noneEnrolled,
      );

      expect(
        find.text(BiometricAvailability.noneEnrolled.explanation),
        findsOneWidget,
      );
    });
  });

  group('SettingsBottomSheet remembered phone toggle', () {
    testWidgets('starts off when no number is remembered', (tester) async {
      await pumpSheet(tester);

      expect(tileFor(tester, rememberTile).value, isFalse);
    });

    testWidgets('remembers the signed-in number when switched on', (tester) async {
      final container = await pumpSheet(tester);

      await tester.tap(find.text(rememberTile));
      await tester.pumpAndSettle();

      expect(container.read(rememberedPhoneProvider), '08134763507');
    });

    testWidgets('forgets the number when switched off', (tester) async {
      final container = await pumpSheet(
        tester,
        prefs: {'remembered_phone': '08134763507'},
      );

      await tester.tap(find.text(rememberTile));
      await tester.pumpAndSettle();

      expect(container.read(rememberedPhoneProvider), isNull);
    });
  });
}
