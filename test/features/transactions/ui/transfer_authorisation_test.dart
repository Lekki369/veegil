import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:veegil/core/models/money.dart';
import 'package:veegil/core/security/biometric_result.dart';
import 'package:veegil/features/accounts/models/directory_user_model.dart';
import 'package:veegil/features/accounts/providers/directory_search_provider.dart';
import 'package:veegil/features/auth/models/user_model.dart';
import 'package:veegil/features/auth/providers/auth_providers.dart';
import 'package:veegil/features/auth/providers/biometric_providers.dart';
import 'package:veegil/features/home/providers/balance_obfuscation_provider.dart';
import 'package:veegil/features/transactions/providers/transaction_repository_provider.dart';
import 'package:veegil/features/transactions/repositories/transaction_repository.dart';
import 'package:veegil/features/transactions/ui/transfer_bottom_sheet.dart';

import '../../../support/fake_auth_notifier.dart';
import '../../../support/fake_biometric_service.dart';
import '../../../support/fake_http_client_adapter.dart';
import '../../../support/fake_local_transaction_cache.dart';

void main() {
  late FakeHttpClientAdapter adapter;
  late FakeLocalTransactionCache cache;
  late TransactionRepository repository;
  late FakeBiometricService biometrics;

  final user = UserModel(
    phoneNumber: '08100177435',
    balance: const Money(23992550),
    created: DateTime(2026, 1, 1),
  );

  setUp(() {
    adapter = FakeHttpClientAdapter();
    cache = FakeLocalTransactionCache();
    biometrics = FakeBiometricService();
    final dio = Dio(BaseOptions(baseUrl: 'https://example.test/api/v1'))
      ..httpClientAdapter = adapter;
    repository = TransactionRepository(dio, cache);
  });

  Future<void> pumpSheet(
    WidgetTester tester, {
    required bool biometricEnabled,
    bool passwordMatches = true,
  }) async {
    SharedPreferences.setMockInitialValues({
      'biometric_enabled': biometricEnabled,
    });
    final prefs = await SharedPreferences.getInstance();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          transactionRepositoryProvider.overrideWithValue(repository),
          authNotifierProvider.overrideWith(
            () => FakeAuthNotifier(user, passwordMatches: passwordMatches),
          ),
          directorySearchProvider.overrideWith((ref) => <DirectoryUser>[]),
          biometricServiceProvider.overrideWithValue(biometrics),
        ],
        child: const MaterialApp(
          home: Scaffold(body: TransferBottomSheet()),
        ),
      ),
    );
    await tester.pump();
  }

  Future<void> tapSend(WidgetTester tester) async {
    await tester.enterText(find.byType(TextField).at(0), '08008796844');
    await tester.pump();
    await tester.enterText(find.byType(TextField).at(1), '50000');
    await tester.pump();
    await tester.tap(find.text('Send Money'));
    await tester.pumpAndSettle();
  }

  group('Transfer authorisation', () {
    testWidgets('sends the transfer once the biometric succeeds', (tester) async {
      await pumpSheet(tester, biometricEnabled: true);
      await tapSend(tester);

      expect(biometrics.promptCount, 1);
      expect(adapter.requests, hasLength(1));
      expect(adapter.lastRequest.path, '/accounts/transfer');
    });

    testWidgets('names the amount and the recipient in the prompt', (tester) async {
      await pumpSheet(tester, biometricEnabled: true);
      await tapSend(tester);

      expect(biometrics.reasons.single, contains('₦500.00'));
      expect(biometrics.reasons.single, contains('08008796844'));
    });

    testWidgets('sends nothing when the prompt is cancelled', (tester) async {
      biometrics.authenticateResult = BiometricResult.cancelled;

      await pumpSheet(tester, biometricEnabled: true);
      await tapSend(tester);

      expect(adapter.requests, isEmpty);
      expect(find.byType(SnackBar), findsNothing);
    });

    testWidgets('asks for the password when biometrics are off', (tester) async {
      await pumpSheet(tester, biometricEnabled: false);
      await tapSend(tester);

      expect(biometrics.promptCount, 0);
      expect(find.text('Confirm it is you'), findsOne);
      expect(adapter.requests, isEmpty);
    });

    testWidgets('sends the transfer once the password is accepted', (tester) async {
      await pumpSheet(tester, biometricEnabled: false);
      await tapSend(tester);

      await tester.enterText(find.byType(TextField).last, 'correct-horse');
      await tester.tap(find.text('Confirm'));
      await tester.pumpAndSettle();

      expect(adapter.requests, hasLength(1));
      expect(adapter.lastRequest.path, '/accounts/transfer');
      expect(adapter.lastRequest.data, {
        'phoneNumber': '08008796844',
        'amount': 500.0,
      });
    });
  });
}
