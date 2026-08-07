import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:veegil/core/models/money.dart';
import 'package:veegil/core/network/exceptions/api_exception.dart';
import 'package:veegil/features/auth/models/user_model.dart';
import 'package:veegil/features/auth/providers/auth_providers.dart';
import 'package:veegil/features/transactions/providers/transaction_action_provider.dart';
import 'package:veegil/features/transactions/providers/transaction_repository_provider.dart';
import 'package:veegil/features/transactions/repositories/transaction_repository.dart';

import '../../../support/fake_auth_notifier.dart';
import '../../../support/fake_http_client_adapter.dart';
import '../../../support/fake_local_transaction_cache.dart';

void main() {
  const startingBalance = Money(50000000);
  const serverBalance = Money(23992550);

  final loadedUser = UserModel(
    phoneNumber: '08012345678',
    balance: startingBalance,
    created: DateTime.utc(2026, 1, 1),
  );

  late FakeHttpClientAdapter httpAdapter;
  late FakeLocalTransactionCache cache;
  late Dio dio;

  setUp(() {
    httpAdapter = FakeHttpClientAdapter();
    cache = FakeLocalTransactionCache();
    dio = Dio()..httpClientAdapter = httpAdapter;
  });

  Future<ProviderContainer> containerWith({UserModel? user}) async {
    final container = ProviderContainer(
      overrides: [
        transactionRepositoryProvider.overrideWithValue(
          TransactionRepository(dio, cache),
        ),
        authNotifierProvider.overrideWith(() => FakeAuthNotifier(user)),
      ],
    );
    addTearDown(container.dispose);

    container.listen(authNotifierProvider, (previous, next) {});
    container.listen(transactionActionProvider, (previous, next) {});

    await container.read(authNotifierProvider.future);
    await container.read(transactionActionProvider.future);
    return container;
  }

  void armFailure(String path, Map<String, dynamic> body, {int status = 400}) {
    final requestOptions = RequestOptions(path: path);
    httpAdapter.errorToThrow = DioException(
      requestOptions: requestOptions,
      response: Response(
        requestOptions: requestOptions,
        statusCode: status,
        data: body,
      ),
    );
  }

  Money balanceIn(ProviderContainer container) {
    return container.read(authNotifierProvider).value!.balance;
  }

  ApiException errorIn(ProviderContainer container) {
    return container.read(transactionActionProvider).error! as ApiException;
  }

  group('TransactionActionNotifier on success', () {
    test('a deposit that the server accepts leaves the state as data', () async {
      final container = await containerWith(user: loadedUser);

      await container
          .read(transactionActionProvider.notifier)
          .executeDeposit(amount: 100.0);

      expect(container.read(transactionActionProvider).hasError, isFalse);
      expect(container.read(transactionActionProvider), isA<AsyncData<void>>());
      expect(httpAdapter.lastRequest.path, '/accounts/deposit');
    });

    test('a withdraw that the server accepts leaves the state as data', () async {
      final container = await containerWith(user: loadedUser);

      await container
          .read(transactionActionProvider.notifier)
          .executeWithdraw(amount: 100.0);

      expect(container.read(transactionActionProvider).hasError, isFalse);
      expect(container.read(transactionActionProvider), isA<AsyncData<void>>());
      expect(httpAdapter.lastRequest.path, '/accounts/withdraw');
    });

    test('a transfer that the server accepts leaves the state as data', () async {
      final container = await containerWith(user: loadedUser);

      await container
          .read(transactionActionProvider.notifier)
          .executeTransfer(phoneNumber: '08099999999', amount: 100.0);

      expect(container.read(transactionActionProvider).hasError, isFalse);
      expect(container.read(transactionActionProvider), isA<AsyncData<void>>());
      expect(httpAdapter.lastRequest.path, '/accounts/transfer');
    });

    test('a successful withdraw does not touch the cached balance', () async {
      final container = await containerWith(user: loadedUser);

      await container
          .read(transactionActionProvider.notifier)
          .executeWithdraw(amount: 100.0);

      expect(balanceIn(container), startingBalance);
    });
  });

  group('TransactionActionNotifier reconciling a stale balance', () {
    Map<String, dynamic> insufficientFundsBody() => {
          'status': 'error',
          'message': 'Insufficient balance',
          'data': {'balance': 239925.50},
          'code': 'INSUFFICIENT_FUNDS',
        };

    test('a rejected withdraw puts the notifier in an error state', () async {
      final container = await containerWith(user: loadedUser);
      armFailure('/accounts/withdraw', insufficientFundsBody());

      await container
          .read(transactionActionProvider.notifier)
          .executeWithdraw(amount: 400000.0);

      expect(container.read(transactionActionProvider).hasError, isTrue);
    });

    test('a rejected withdraw adopts the balance the server reported', () async {
      final container = await containerWith(user: loadedUser);
      armFailure('/accounts/withdraw', insufficientFundsBody());

      await container
          .read(transactionActionProvider.notifier)
          .executeWithdraw(amount: 400000.0);

      expect(balanceIn(container), serverBalance);
    });

    test('reconciling the balance leaves the rest of the user intact', () async {
      final container = await containerWith(user: loadedUser);
      armFailure('/accounts/withdraw', insufficientFundsBody());

      await container
          .read(transactionActionProvider.notifier)
          .executeWithdraw(amount: 400000.0);

      final user = container.read(authNotifierProvider).value!;
      expect(user.phoneNumber, '08012345678');
      expect(user.created, DateTime.utc(2026, 1, 1));
    });

    test('the surfaced error is an ApiException with the enriched message',
        () async {
      final container = await containerWith(user: loadedUser);
      armFailure('/accounts/withdraw', insufficientFundsBody());

      await container
          .read(transactionActionProvider.notifier)
          .executeWithdraw(amount: 400000.0);

      final error = errorIn(container);
      expect(error.isInsufficientFunds, isTrue);
      expect(error.statusCode, 400);
      expect(error.balance, serverBalance);
      expect(error.toString(), 'Insufficient balance. You have ₦239,925.50 available.');
    });

    test('a rejected transfer adopts the balance the server reported', () async {
      final container = await containerWith(user: loadedUser);
      armFailure('/accounts/transfer', insufficientFundsBody());

      await container
          .read(transactionActionProvider.notifier)
          .executeTransfer(phoneNumber: '08099999999', amount: 400000.0);

      expect(container.read(transactionActionProvider).hasError, isTrue);
      expect(balanceIn(container), serverBalance);
    });

    test('an error carrying no balance leaves the cached balance alone', () async {
      final container = await containerWith(user: loadedUser);
      armFailure('/accounts/withdraw', {
        'status': 'error',
        'message': 'Daily limit exceeded',
        'code': 'LIMIT_EXCEEDED',
      }, status: 422);

      await container
          .read(transactionActionProvider.notifier)
          .executeWithdraw(amount: 400000.0);

      expect(container.read(transactionActionProvider).hasError, isTrue);
      expect(errorIn(container).toString(), 'Daily limit exceeded');
      expect(balanceIn(container), startingBalance);
    });

    test('a timeout leaves the cached balance alone', () async {
      final container = await containerWith(user: loadedUser);
      httpAdapter.errorToThrow = DioException(
        requestOptions: RequestOptions(path: '/accounts/withdraw'),
        type: DioExceptionType.connectionTimeout,
      );

      await container
          .read(transactionActionProvider.notifier)
          .executeWithdraw(amount: 400000.0);

      expect(container.read(transactionActionProvider).hasError, isTrue);
      expect(errorIn(container).balance, isNull);
      expect(balanceIn(container), startingBalance);
    });

    test('a rejection while no user is loaded does not raise a second error',
        () async {
      final container = await containerWith();
      armFailure('/accounts/withdraw', insufficientFundsBody());

      await container
          .read(transactionActionProvider.notifier)
          .executeWithdraw(amount: 400000.0);

      expect(container.read(transactionActionProvider).hasError, isTrue);
      expect(container.read(authNotifierProvider).value, isNull);
    });
  });

  group('AuthNotifier.syncBalance', () {
    test('replaces the balance on the loaded user', () async {
      final container = await containerWith(user: loadedUser);

      container.read(authNotifierProvider.notifier).syncBalance(serverBalance);

      expect(balanceIn(container), serverBalance);
    });

    test('keeps the other user fields when replacing the balance', () async {
      final container = await containerWith(user: loadedUser);

      container.read(authNotifierProvider.notifier).syncBalance(serverBalance);

      final user = container.read(authNotifierProvider).value!;
      expect(user.phoneNumber, loadedUser.phoneNumber);
      expect(user.created, loadedUser.created);
    });

    test('is a no-op when no user is loaded', () async {
      final container = await containerWith();

      container.read(authNotifierProvider.notifier).syncBalance(serverBalance);

      expect(container.read(authNotifierProvider), isA<AsyncData<UserModel?>>());
      expect(container.read(authNotifierProvider).value, isNull);
    });

    test('leaves the state identical when the balance already matches', () async {
      final container = await containerWith(user: loadedUser);
      final before = container.read(authNotifierProvider).value;

      container.read(authNotifierProvider.notifier).syncBalance(startingBalance);

      expect(container.read(authNotifierProvider).value, same(before));
    });
  });
}
