import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:veegil/features/home/providers/balance_obfuscation_provider.dart';
import 'package:veegil/features/transactions/providers/transaction_repository_provider.dart';
import 'package:veegil/main.dart';

import 'support/fake_local_transaction_cache.dart';

void main() {
  testWidgets('App launches without crashing', (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    final preferences = await SharedPreferences.getInstance();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(preferences),
          localTransactionCacheProvider.overrideWithValue(
            FakeLocalTransactionCache(),
          ),
        ],
        child: const VeegilApp(),
      ),
    );

    expect(find.text('Welcome Back'), findsOneWidget);
  });
}
