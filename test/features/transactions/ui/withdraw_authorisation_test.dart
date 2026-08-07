import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:veegil/core/models/money.dart';
import 'package:veegil/core/security/biometric_result.dart';
import 'package:veegil/features/auth/models/user_model.dart';
import 'package:veegil/features/auth/providers/auth_providers.dart';
import 'package:veegil/features/auth/providers/biometric_providers.dart';
import 'package:veegil/features/home/providers/balance_obfuscation_provider.dart';
import 'package:veegil/features/transactions/providers/transaction_repository_provider.dart';
import 'package:veegil/features/transactions/repositories/transaction_repository.dart';
import 'package:veegil/features/transactions/ui/withdraw_bottom_sheet.dart';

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
    SharedPreferences.setMockInitialValues({});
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
          biometricServiceProvider.overrideWithValue(biometrics),
        ],
        child: const MaterialApp(
          home: Scaffold(body: WithdrawBottomSheet()),
        ),
      ),
    );
    await tester.pump();
  }

  Future<void> tapConfirm(WidgetTester tester) async {
    await tester.enterText(find.byType(TextField), '50000');
    await tester.pump();
    await tester.tap(find.text('Confirm Withdrawal'));
    await tester.pumpAndSettle();
  }

  group('Withdrawal authorisation with biometrics enabled', () {
    testWidgets('sends the withdrawal once the biometric succeeds', (tester) async {
      await pumpSheet(tester, biometricEnabled: true);
      await tapConfirm(tester);

      expect(biometrics.promptCount, 1);
      expect(adapter.requests, hasLength(1));
      expect(adapter.lastRequest.path, '/accounts/withdraw');
    });

    testWidgets('names the amount in the prompt so the user knows what they approve', (tester) async {
      await pumpSheet(tester, biometricEnabled: true);
      await tapConfirm(tester);

      expect(biometrics.reasons.single, contains('₦500.00'));
    });

    testWidgets('never asks for the password when the biometric succeeds', (tester) async {
      await pumpSheet(tester, biometricEnabled: true);
      await tapConfirm(tester);

      expect(find.text('Confirm it is you'), findsNothing);
    });

    testWidgets('abandons the payment silently when the prompt is cancelled', (tester) async {
      biometrics.authenticateResult = BiometricResult.cancelled;

      await pumpSheet(tester, biometricEnabled: true);
      await tapConfirm(tester);

      expect(adapter.requests, isEmpty);
      expect(find.text('Confirm it is you'), findsNothing);
      expect(find.byType(SnackBar), findsNothing);
    });

    testWidgets('falls back to the password when the biometric fails', (tester) async {
      biometrics.authenticateResult = BiometricResult.failed;

      await pumpSheet(tester, biometricEnabled: true);
      await tapConfirm(tester);

      expect(find.text('Confirm it is you'), findsOne);
      expect(adapter.requests, isEmpty);
    });

    testWidgets('falls back to the password when biometrics are locked out', (tester) async {
      biometrics.authenticateResult = BiometricResult.lockedOut;

      await pumpSheet(tester, biometricEnabled: true);
      await tapConfirm(tester);

      expect(find.text('Confirm it is you'), findsOne);
    });
  });

  group('Withdrawal authorisation with biometrics disabled', () {
    testWidgets('asks for the password instead of raising a prompt', (tester) async {
      await pumpSheet(tester, biometricEnabled: false);
      await tapConfirm(tester);

      expect(biometrics.promptCount, 0);
      expect(find.text('Confirm it is you'), findsOne);
      expect(adapter.requests, isEmpty);
    });

    testWidgets('sends the withdrawal once the password is accepted', (tester) async {
      await pumpSheet(tester, biometricEnabled: false);
      await tapConfirm(tester);

      await tester.enterText(find.byType(TextField).last, 'correct-horse');
      await tester.tap(find.text('Confirm'));
      await tester.pumpAndSettle();

      expect(adapter.requests, hasLength(1));
      expect(adapter.lastRequest.path, '/accounts/withdraw');
    });

    testWidgets('sends nothing while the password stays wrong', (tester) async {
      await pumpSheet(tester, biometricEnabled: false, passwordMatches: false);
      await tapConfirm(tester);

      await tester.enterText(find.byType(TextField).last, 'wrong');
      await tester.tap(find.text('Confirm'));
      await tester.pumpAndSettle();

      expect(find.text('That password is incorrect.'), findsOne);
      expect(adapter.requests, isEmpty);
    });

    testWidgets('sends nothing when the password sheet is dismissed', (tester) async {
      await pumpSheet(tester, biometricEnabled: false);
      await tapConfirm(tester);

      Navigator.of(tester.element(find.text('Confirm it is you'))).pop();
      await tester.pumpAndSettle();

      expect(adapter.requests, isEmpty);
    });
  });
}
