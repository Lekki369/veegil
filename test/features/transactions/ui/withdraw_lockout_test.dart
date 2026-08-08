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
import '../../../support/fake_biometric_credential_store.dart';
import '../../../support/fake_biometric_service.dart';
import '../../../support/fake_http_client_adapter.dart';
import '../../../support/fake_local_transaction_cache.dart';

void main() {
  late FakeHttpClientAdapter adapter;
  late FakeLocalTransactionCache cache;
  late TransactionRepository repository;
  late FakeBiometricService biometrics;
  late FakeBiometricCredentialStore store;
  late ProviderContainer container;

  final user = UserModel(
    phoneNumber: '08100177435',
    balance: const Money(23992550),
    created: DateTime(2026, 1, 1),
  );

  setUp(() {
    adapter = FakeHttpClientAdapter();
    cache = FakeLocalTransactionCache();
    biometrics = FakeBiometricService();
    store = FakeBiometricCredentialStore(storedPassword: 'correct-password');
    final dio = Dio(BaseOptions(baseUrl: 'https://example.test/api/v1'))
      ..httpClientAdapter = adapter;
    repository = TransactionRepository(dio, cache);
    adapter.responseBody = {
      'status': 'success',
      'data': {'balance': 1000.0},
    };
  });

  Future<SharedPreferences> seedPrefs({int storedFailures = 0}) async {
    SharedPreferences.setMockInitialValues({
      'biometric_enabled': true,
      'biometric_account': user.phoneNumber,
      'biometric_failure_count': storedFailures,
    });
    return SharedPreferences.getInstance();
  }

  Future<void> pumpSheetWith(
    WidgetTester tester,
    SharedPreferences prefs, {
    bool passwordMatches = true,
  }) async {
    final scope = ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        transactionRepositoryProvider.overrideWithValue(repository),
        authNotifierProvider.overrideWith(
          () => FakeAuthNotifier(user, passwordMatches: passwordMatches),
        ),
        biometricServiceProvider.overrideWithValue(biometrics),
        biometricCredentialStoreProvider.overrideWithValue(store),
      ],
      child: const MaterialApp(
        home: Scaffold(body: WithdrawBottomSheet()),
      ),
    );

    await tester.pumpWidget(scope);
    await tester.pump();

    container = ProviderScope.containerOf(
      tester.element(find.byType(WithdrawBottomSheet)),
    );
  }

  Future<void> pumpSheet(
    WidgetTester tester, {
    int storedFailures = 0,
    bool passwordMatches = true,
  }) async {
    final prefs = await seedPrefs(storedFailures: storedFailures);
    await pumpSheetWith(tester, prefs, passwordMatches: passwordMatches);
  }

  Future<void> attemptWithdrawal(WidgetTester tester) async {
    await tester.enterText(find.byType(TextField), '50000');
    await tester.pump();
    await tester.tap(find.text('Confirm Withdrawal'));
    await tester.pumpAndSettle();
  }

  Future<void> dismissPasswordSheet(WidgetTester tester) async {
    if (find.text('Confirm it is you').evaluate().isEmpty) return;

    Navigator.of(tester.element(find.text('Confirm it is you'))).pop();
    await tester.pumpAndSettle();
  }

  group('Withdrawal biometric lockout', () {
    testWidgets('counts a failed biometric against the allowance', (tester) async {
      biometrics.authenticateResult = BiometricResult.failed;

      await pumpSheet(tester);
      await attemptWithdrawal(tester);
      await dismissPasswordSheet(tester);

      expect(container.read(biometricFailureCountProvider), 1);
      expect(container.read(biometricEnabledProvider), isTrue);
    });

    testWidgets('disables biometrics on the fifth failed attempt', (tester) async {
      biometrics.authenticateResult = BiometricResult.failed;

      await pumpSheet(tester, storedFailures: BiometricLockout.allowedFailures - 1);
      await attemptWithdrawal(tester);

      expect(container.read(biometricEnabledProvider), isFalse);
    });

    testWidgets('tells the user why biometrics stopped working', (tester) async {
      biometrics.authenticateResult = BiometricResult.failed;

      await pumpSheet(tester, storedFailures: BiometricLockout.allowedFailures - 1);
      await attemptWithdrawal(tester);

      expect(find.text(BiometricLockout.message), findsOne);
    });

    testWidgets('still offers the password so the money stays reachable', (tester) async {
      biometrics.authenticateResult = BiometricResult.failed;

      await pumpSheet(tester, storedFailures: BiometricLockout.allowedFailures - 1);
      await attemptWithdrawal(tester);

      expect(find.text('Confirm it is you'), findsOne);
    });

    testWidgets('stays disabled after a restart, with no prompt raised', (tester) async {
      biometrics.authenticateResult = BiometricResult.failed;

      final prefs = await seedPrefs(
        storedFailures: BiometricLockout.allowedFailures - 1,
      );
      await pumpSheetWith(tester, prefs);
      await attemptWithdrawal(tester);
      await dismissPasswordSheet(tester);

      final promptsBeforeRestart = biometrics.promptCount;

      await pumpSheetWith(tester, prefs);
      await attemptWithdrawal(tester);

      expect(container.read(biometricEnabledProvider), isFalse);
      expect(biometrics.promptCount, promptsBeforeRestart);
      expect(find.text('Confirm it is you'), findsOne);
    });

    testWidgets('a cancelled prompt is not counted as a failure', (tester) async {
      biometrics.authenticateResult = BiometricResult.cancelled;

      await pumpSheet(tester);
      await attemptWithdrawal(tester);

      expect(container.read(biometricFailureCountProvider), 0);
    });

    testWidgets('a completed withdrawal clears the accumulated failures', (tester) async {
      await pumpSheet(tester, storedFailures: BiometricLockout.allowedFailures - 1);
      await attemptWithdrawal(tester);

      expect(container.read(biometricFailureCountProvider), 0);
      expect(container.read(biometricEnabledProvider), isTrue);
    });

    testWidgets('a passing biometric alone does not clear them', (tester) async {
      adapter.errorToThrow = DioException(
        requestOptions: RequestOptions(path: '/accounts/withdraw'),
        response: Response(
          requestOptions: RequestOptions(path: '/accounts/withdraw'),
          statusCode: 400,
          data: {'message': 'Insufficient balance', 'code': 'INSUFFICIENT_FUNDS'},
        ),
        type: DioExceptionType.badResponse,
      );

      await pumpSheet(tester, storedFailures: 3);
      await attemptWithdrawal(tester);

      expect(container.read(biometricFailureCountProvider), 3);
    });

    testWidgets('a password-authorised withdrawal that lands clears them', (tester) async {
      biometrics.authenticateResult = BiometricResult.failed;

      await pumpSheet(tester, storedFailures: 2);
      await attemptWithdrawal(tester);
      await tester.enterText(find.byType(TextField).last, 'correct-password');
      await tester.pump();
      await tester.tap(find.text('Confirm'));
      await tester.pumpAndSettle();

      expect(container.read(biometricFailureCountProvider), 0);
    });

    testWidgets('an accepted password alone does not clear them', (tester) async {
      biometrics.authenticateResult = BiometricResult.failed;
      adapter.errorToThrow = DioException(
        requestOptions: RequestOptions(path: '/accounts/withdraw'),
        response: Response(
          requestOptions: RequestOptions(path: '/accounts/withdraw'),
          statusCode: 400,
          data: {'message': 'Insufficient balance', 'code': 'INSUFFICIENT_FUNDS'},
        ),
        type: DioExceptionType.badResponse,
      );

      await pumpSheet(tester, storedFailures: 2);
      await attemptWithdrawal(tester);
      await tester.enterText(find.byType(TextField).last, 'correct-password');
      await tester.pump();
      await tester.tap(find.text('Confirm'));
      await tester.pumpAndSettle();

      expect(container.read(biometricFailureCountProvider), 3);
    });
  });
}
