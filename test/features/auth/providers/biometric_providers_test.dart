import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:veegil/features/auth/providers/biometric_providers.dart';
import 'package:veegil/features/home/providers/balance_obfuscation_provider.dart';

void main() {
  Future<ProviderContainer> containerWith(Map<String, Object> values) async {
    SharedPreferences.setMockInitialValues(values);
    final prefs = await SharedPreferences.getInstance();

    final container = ProviderContainer(
      overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
    );
    addTearDown(container.dispose);
    return container;
  }

  group('BiometricEnabledNotifier', () {
    test('is off until the user opts in', () async {
      final container = await containerWith({});

      expect(container.read(biometricEnabledProvider), isFalse);
    });

    test('reads an opt-in stored by a previous launch', () async {
      final container = await containerWith({'biometric_enabled': true});

      expect(container.read(biometricEnabledProvider), isTrue);
    });

    test('persists the opt-in so it survives a restart', () async {
      final container = await containerWith({});

      await container.read(biometricEnabledProvider.notifier).enable();

      expect(container.read(biometricEnabledProvider), isTrue);
      expect(
        container.read(sharedPreferencesProvider).getBool('biometric_enabled'),
        isTrue,
      );
    });

    test('persists the opt-out', () async {
      final container = await containerWith({'biometric_enabled': true});

      await container.read(biometricEnabledProvider.notifier).disable();

      expect(container.read(biometricEnabledProvider), isFalse);
      expect(
        container.read(sharedPreferencesProvider).getBool('biometric_enabled'),
        isFalse,
      );
    });
  });
}
