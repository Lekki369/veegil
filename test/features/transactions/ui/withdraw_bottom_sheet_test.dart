import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:veegil/features/transactions/models/transaction_action.dart';
import 'package:veegil/features/transactions/models/transaction_sync_status.dart';
import 'package:veegil/features/transactions/providers/transaction_repository_provider.dart';
import 'package:veegil/features/transactions/repositories/transaction_repository.dart';
import 'package:veegil/features/transactions/ui/withdraw_bottom_sheet.dart';

import '../../../support/fake_http_client_adapter.dart';
import '../../../support/fake_local_transaction_cache.dart';

void main() {
  late FakeHttpClientAdapter adapter;
  late FakeLocalTransactionCache cache;
  late TransactionRepository repository;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    adapter = FakeHttpClientAdapter();
    cache = FakeLocalTransactionCache();
    final dio = Dio(BaseOptions(baseUrl: 'https://example.test/api/v1'))
      ..httpClientAdapter = adapter;
    repository = TransactionRepository(dio, cache);
  });

  Future<void> pumpSheet(WidgetTester tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          transactionRepositoryProvider.overrideWithValue(repository),
        ],
        child: const MaterialApp(
          home: Scaffold(body: WithdrawBottomSheet()),
        ),
      ),
    );
    await tester.pump();
  }

  Future<void> enterAmount(WidgetTester tester, String amount) async {
    await tester.enterText(find.byType(TextField), amount);
    await tester.pump();
  }

  group('WithdrawBottomSheet', () {
    testWidgets('renders the withdraw title and confirm action', (tester) async {
      await pumpSheet(tester);

      expect(find.text('Withdraw Funds'), findsOneWidget);
      expect(find.text('Confirm Withdrawal'), findsOneWidget);
    });

    testWidgets('disables the confirm button until an amount is entered', (tester) async {
      await pumpSheet(tester);

      final button = tester.widget<ElevatedButton>(find.byType(ElevatedButton));
      expect(button.onPressed, isNull);
    });

    testWidgets('enables the confirm button for a positive amount', (tester) async {
      await pumpSheet(tester);
      await enterAmount(tester, '50000');

      final button = tester.widget<ElevatedButton>(find.byType(ElevatedButton));
      expect(button.onPressed, isNotNull);
    });

    testWidgets('keeps the confirm button disabled for a zero amount', (tester) async {
      await pumpSheet(tester);
      await enterAmount(tester, '0');

      final button = tester.widget<ElevatedButton>(find.byType(ElevatedButton));
      expect(button.onPressed, isNull);
    });

    testWidgets('posts the withdrawal to the withdraw endpoint', (tester) async {
      await pumpSheet(tester);
      await enterAmount(tester, '50000');

      await tester.tap(find.byType(ElevatedButton));
      await tester.pumpAndSettle();

      expect(adapter.requests, hasLength(1));
      expect(adapter.lastRequest.path, '/accounts/withdraw');
      expect(adapter.lastRequest.data, {'amount': 500.0});
    });

    testWidgets('sends an idempotency key with the withdrawal', (tester) async {
      await pumpSheet(tester);
      await enterAmount(tester, '50000');

      await tester.tap(find.byType(ElevatedButton));
      await tester.pumpAndSettle();

      final key = adapter.lastRequest.headers['Idempotency-Key'];
      expect(key, isA<String>());
      expect(key as String, isNotEmpty);
    });

    testWidgets('records the intent as a withdrawal', (tester) async {
      await pumpSheet(tester);
      await enterAmount(tester, '50000');

      await tester.tap(find.byType(ElevatedButton));
      await tester.pumpAndSettle();

      expect(cache.intents, hasLength(1));
      final intent = cache.intents.values.single;
      expect(intent.action, TransactionAction.withdraw);
      expect(intent.amount, 50000);
      expect(intent.status, TransactionSyncStatus.confirmed);
    });

    testWidgets('surfaces the server message when the withdrawal fails', (tester) async {
      adapter.statusCode = 400;
      adapter.responseBody = {'message': 'Insufficient funds'};

      await pumpSheet(tester);
      await enterAmount(tester, '50000');

      await tester.tap(find.byType(ElevatedButton));
      await tester.pumpAndSettle();

      expect(find.text('Insufficient funds'), findsOneWidget);
    });

    testWidgets('leaves the intent replayable when the withdrawal times out', (tester) async {
      adapter.errorToThrow = DioException(
        requestOptions: RequestOptions(path: '/accounts/withdraw'),
        type: DioExceptionType.connectionTimeout,
      );

      await pumpSheet(tester);
      await enterAmount(tester, '50000');

      await tester.tap(find.byType(ElevatedButton));
      await tester.pumpAndSettle();

      expect(cache.intents.values.single.status, TransactionSyncStatus.pending);
    });
  });
}
