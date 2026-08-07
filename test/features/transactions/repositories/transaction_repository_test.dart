import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:veegil/core/network/exceptions/api_exception.dart';
import 'package:veegil/features/transactions/models/transaction_action.dart';
import 'package:veegil/features/transactions/models/transaction_sync_status.dart';
import 'package:veegil/features/transactions/repositories/transaction_repository.dart';

import '../../../support/fake_http_client_adapter.dart';
import '../../../support/fake_local_transaction_cache.dart';

void main() {
  group('TransactionRepository', () {
    late FakeHttpClientAdapter httpAdapter;
    late FakeLocalTransactionCache cache;
    late Dio dio;
    late TransactionRepository repository;

    setUp(() {
      httpAdapter = FakeHttpClientAdapter();
      cache = FakeLocalTransactionCache();
      dio = Dio()..httpClientAdapter = httpAdapter;
      repository = TransactionRepository(dio, cache);
    });

    group('deposit', () {
      test('saves the intent before making the request', () async {
        httpAdapter.errorToThrow = DioException(
          requestOptions: RequestOptions(path: '/accounts/deposit'),
          type: DioExceptionType.connectionTimeout,
        );

        try {
          await repository.deposit(amount: 100.0);
        } catch (_) {}

        expect(cache.intents.length, 1);
        final intent = cache.intents.values.first;
        expect(intent.action, TransactionAction.deposit);
        expect(intent.amount, 10000);
        expect(intent.status, TransactionSyncStatus.pending);
      });

      test('sends the deposit request with the correct amount', () async {
        await repository.deposit(amount: 150.50);

        expect(httpAdapter.requests.length, 1);
        final req = httpAdapter.lastRequest;
        expect(req.path, '/accounts/deposit');
        expect(req.data, {'amount': 150.50});
      });

      test('includes an idempotency key header', () async {
        await repository.deposit(amount: 100.0);

        final headers = httpAdapter.lastRequest.headers;
        expect(headers['Idempotency-Key'], isNotNull);
        expect(headers['Idempotency-Key'], isNotEmpty);
      });

      test('marks the intent as confirmed on success', () async {
        await repository.deposit(amount: 100.0);

        final intent = cache.intents.values.first;
        expect(intent.status, TransactionSyncStatus.confirmed);
      });

      test('marks the intent as failed on non-timeout error', () async {
        httpAdapter.errorToThrow = DioException(
          requestOptions: RequestOptions(path: '/accounts/deposit'),
          response: Response(
            requestOptions: RequestOptions(path: '/'),
            statusCode: 400,
            data: {'message': 'Insufficient funds'},
          ),
        );

        try {
          await repository.deposit(amount: 100.0);
        } catch (_) {}

        final intent = cache.intents.values.first;
        expect(intent.status, TransactionSyncStatus.failed);
      });

      test('leaves intent as pending on connection timeout', () async {
        httpAdapter.errorToThrow = DioException(
          requestOptions: RequestOptions(path: '/accounts/deposit'),
          type: DioExceptionType.connectionTimeout,
        );

        try {
          await repository.deposit(amount: 100.0);
        } catch (_) {}

        final intent = cache.intents.values.first;
        expect(intent.status, TransactionSyncStatus.pending);
      });

      test('leaves intent as pending on receive timeout', () async {
        httpAdapter.errorToThrow = DioException(
          requestOptions: RequestOptions(path: '/accounts/deposit'),
          type: DioExceptionType.receiveTimeout,
        );

        try {
          await repository.deposit(amount: 100.0);
        } catch (_) {}

        final intent = cache.intents.values.first;
        expect(intent.status, TransactionSyncStatus.pending);
      });

      test('throws the error message from the manager', () async {
        httpAdapter.errorToThrow = DioException(
          requestOptions: RequestOptions(path: '/accounts/deposit'),
          response: Response(
            requestOptions: RequestOptions(path: '/'),
            statusCode: 400,
            data: {'message': 'Insufficient funds'},
          ),
        );

        expect(
          () => repository.deposit(amount: 100.0),
          throwsA(
            isA<ApiException>()
                .having((e) => e.message, 'message', 'Insufficient funds'),
          ),
        );
      });
    });

    group('transfer', () {
      test('saves the intent with recipient phone', () async {
        httpAdapter.errorToThrow = DioException(
          requestOptions: RequestOptions(path: '/accounts/transfer'),
          type: DioExceptionType.connectionTimeout,
        );

        try {
          await repository.transfer(phoneNumber: '08012345678', amount: 50.0);
        } catch (_) {}

        final intent = cache.intents.values.first;
        expect(intent.action, TransactionAction.transfer);
        expect(intent.amount, 5000);
        expect(intent.recipientPhone, '08012345678');
        expect(intent.status, TransactionSyncStatus.pending);
      });

      test('sends the transfer request with phone and amount', () async {
        await repository.transfer(phoneNumber: '08012345678', amount: 75.0);

        final req = httpAdapter.lastRequest;
        expect(req.path, '/accounts/transfer');
        expect(req.data, {'phoneNumber': '08012345678', 'amount': 75.0});
      });

      test('marks the intent as confirmed on success', () async {
        await repository.transfer(phoneNumber: '08012345678', amount: 50.0);

        final intent = cache.intents.values.first;
        expect(intent.status, TransactionSyncStatus.confirmed);
      });

      test('leaves intent as pending on timeout', () async {
        httpAdapter.errorToThrow = DioException(
          requestOptions: RequestOptions(path: '/accounts/transfer'),
          type: DioExceptionType.receiveTimeout,
        );

        try {
          await repository.transfer(phoneNumber: '08012345678', amount: 50.0);
        } catch (_) {}

        final intent = cache.intents.values.first;
        expect(intent.status, TransactionSyncStatus.pending);
      });
    });

    group('fetchTransactions', () {
      test('requests transactions with limit and offset', () async {
        httpAdapter.responseBody = {
          'data': [],
          'meta': {'limit': 50, 'offset': 0, 'total': 0},
        };

        await repository.fetchTransactions(limit: 50, offset: 0);

        final req = httpAdapter.lastRequest;
        expect(req.path, '/transactions');
        expect(req.queryParameters, {'limit': 50, 'offset': 0});
      });

      test('throws the error message on failure', () async {
        httpAdapter.errorToThrow = DioException(
          requestOptions: RequestOptions(path: '/transactions'),
          response: Response(
            requestOptions: RequestOptions(path: '/'),
            statusCode: 500,
            data: {'message': 'Server error'},
          ),
        );

        expect(
          () => repository.fetchTransactions(limit: 50, offset: 0),
          throwsA(
            isA<ApiException>()
                .having((e) => e.message, 'message', 'Server error'),
          ),
        );
      });
    });
  });
}
