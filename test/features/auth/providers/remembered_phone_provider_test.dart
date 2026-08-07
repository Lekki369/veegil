import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:veegil/features/auth/providers/remembered_phone_provider.dart';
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

  group('RememberedPhoneNotifier', () {
    test('remembers nothing until asked to', () async {
      final container = await containerWith({});

      expect(container.read(rememberedPhoneProvider), isNull);
    });

    test('persists the phone number for the next launch', () async {
      final container = await containerWith({});

      await container
          .read(rememberedPhoneProvider.notifier)
          .remember('08134763507');

      expect(container.read(rememberedPhoneProvider), '08134763507');
      expect(
        container.read(sharedPreferencesProvider).getString('remembered_phone'),
        '08134763507',
      );
    });

    test('forgetting removes the stored value entirely', () async {
      final container = await containerWith({
        'remembered_phone': '08134763507',
      });

      await container.read(rememberedPhoneProvider.notifier).forget();

      expect(container.read(rememberedPhoneProvider), isNull);
      expect(
        container.read(sharedPreferencesProvider).containsKey(
              'remembered_phone',
            ),
        isFalse,
      );
    });
  });

  group('RememberedPhoneNotifier account guard', () {
    test('matches the account that stored the credential', () async {
      final container = await containerWith({
        'remembered_phone': '08134763507',
      });

      expect(
        container.read(rememberedPhoneProvider.notifier).matches('08134763507'),
        isTrue,
      );
    });

    test('ignores surrounding whitespace when matching', () async {
      final container = await containerWith({
        'remembered_phone': '08134763507',
      });

      expect(
        container
            .read(rememberedPhoneProvider.notifier)
            .matches('  08134763507 '),
        isTrue,
      );
    });

    test('rejects a different account so its credential is not replayed',
        () async {
      final container = await containerWith({
        'remembered_phone': '08134763507',
      });

      expect(
        container.read(rememberedPhoneProvider.notifier).matches('08100177435'),
        isFalse,
      );
    });

    test('rejects every phone number when nothing is remembered', () async {
      final container = await containerWith({});

      expect(
        container.read(rememberedPhoneProvider.notifier).matches('08134763507'),
        isFalse,
      );
    });
  });
}
