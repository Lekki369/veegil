import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:veegil/core/storage/local_transaction_cache.dart';
import 'package:veegil/core/storage/pending_transaction.dart';
import 'package:veegil/features/transactions/models/transaction_action.dart';
import 'package:veegil/features/transactions/models/transaction_sync_status.dart';
import 'package:veegil/features/transactions/repositories/transaction_repository.dart';

import '../../../support/fake_http_client_adapter.dart';
import '../../../support/fake_local_transaction_cache.dart';

void main() {
  group('TransactionRepository idempotency key stability', () {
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

    void armTimeout(String path) {
      httpAdapter.errorToThrow = DioException(
        requestOptions: RequestOptions(path: path),
        type: DioExceptionType.connectionTimeout,
      );
    }

    Future<void> ignoringFailure(Future<void> Function() call) async {
      try {
        await call();
      } catch (_) {}
    }

    String keyOf(RequestOptions request) {
      final value = request.headers['Idempotency-Key'];
      expect(
        value,
        isA<String>().having((k) => k.isNotEmpty, 'is not empty', isTrue),
        reason: 'every money-moving POST must carry an Idempotency-Key',
      );
      return value as String;
    }

    test(
      'the same intent retried after a timeout reuses the same key',
      () async {
        armTimeout('/accounts/deposit');
        await ignoringFailure(() => repository.deposit(amount: 100.0));

        expect(cache.intents, hasLength(1));
        final intent = cache.intents.values.single;
        expect(intent.status, TransactionSyncStatus.pending);
        expect(intent.action, TransactionAction.deposit);
        expect(intent.amount, 10000);
        final k = intent.idempotencyKey;
        expect(keyOf(httpAdapter.lastRequest), k);

        httpAdapter.errorToThrow = null;
        await repository.deposit(amount: 100.0);

        expect(httpAdapter.requests, hasLength(2));
        expect(keyOf(httpAdapter.lastRequest), k);

        expect(cache.intents, hasLength(1));
        expect(cache.intents.values.single.idempotencyKey, k);
        expect(
          cache.intents.values.single.status,
          TransactionSyncStatus.confirmed,
        );
      },
    );

    test('a deposit of a different amount gets a new key', () async {
      armTimeout('/accounts/deposit');
      await ignoringFailure(() => repository.deposit(amount: 100.0));

      final k = cache.intents.values.single.idempotencyKey;

      httpAdapter.errorToThrow = null;
      await repository.deposit(amount: 50.0);

      expect(httpAdapter.requests, hasLength(2));
      expect(keyOf(httpAdapter.lastRequest), isNot(k));

      expect(cache.intents, hasLength(2));
      expect(cache.intents[k]!.status, TransactionSyncStatus.pending);

      final second = cache.intents[keyOf(httpAdapter.lastRequest)]!;
      expect(second.amount, 5000);
      expect(second.status, TransactionSyncStatus.confirmed);
    });

    test('a transfer after a deposit timeout gets a new key', () async {
      armTimeout('/accounts/deposit');
      await ignoringFailure(() => repository.deposit(amount: 100.0));

      final k = cache.intents.values.single.idempotencyKey;

      httpAdapter.errorToThrow = null;
      await repository.transfer(phoneNumber: '08012345678', amount: 100.0);

      expect(httpAdapter.requests, hasLength(2));
      expect(httpAdapter.lastRequest.path, '/accounts/transfer');
      expect(keyOf(httpAdapter.lastRequest), isNot(k));

      expect(cache.intents, hasLength(2));
      expect(cache.intents[k]!.status, TransactionSyncStatus.pending);

      final second = cache.intents[keyOf(httpAdapter.lastRequest)]!;
      expect(second.action, TransactionAction.transfer);
      expect(second.amount, 10000);
      expect(second.recipientPhone, '08012345678');
    });

    test('the same transfer retried after a timeout reuses the same key', () async {
      armTimeout('/accounts/transfer');
      await ignoringFailure(
        () => repository.transfer(phoneNumber: '08012345678', amount: 75.0),
      );

      expect(cache.intents, hasLength(1));
      final k = cache.intents.values.single.idempotencyKey;

      httpAdapter.errorToThrow = null;
      await repository.transfer(phoneNumber: '08012345678', amount: 75.0);

      expect(keyOf(httpAdapter.lastRequest), k);
      expect(cache.intents, hasLength(1));
      expect(
        cache.intents.values.single.status,
        TransactionSyncStatus.confirmed,
      );
    });

    test('a transfer to a different recipient gets a new key', () async {
      armTimeout('/accounts/transfer');
      await ignoringFailure(
        () => repository.transfer(phoneNumber: '08012345678', amount: 75.0),
      );

      final k = cache.intents.values.single.idempotencyKey;

      httpAdapter.errorToThrow = null;
      await repository.transfer(phoneNumber: '08099999999', amount: 75.0);

      expect(keyOf(httpAdapter.lastRequest), isNot(k));
      expect(cache.intents, hasLength(2));
      expect(cache.intents[k]!.status, TransactionSyncStatus.pending);
    });

    test('a failed (non-timeout) intent is not replayed under its key', () async {
      httpAdapter.errorToThrow = DioException(
        requestOptions: RequestOptions(path: '/accounts/deposit'),
        response: Response(
          requestOptions: RequestOptions(path: '/accounts/deposit'),
          statusCode: 400,
          data: {'message': 'Insufficient funds'},
        ),
      );
      await ignoringFailure(() => repository.deposit(amount: 100.0));

      final k = cache.intents.values.single.idempotencyKey;
      expect(cache.intents[k]!.status, TransactionSyncStatus.failed);

      httpAdapter.errorToThrow = null;
      await repository.deposit(amount: 100.0);

      expect(keyOf(httpAdapter.lastRequest), isNot(k));
      expect(cache.intents, hasLength(2));
    });

    test('an intent older than the replay window is not reused', () async {
      await cache.saveIntent(
        PendingTransaction(
          idempotencyKey: 'stale-key',
          action: TransactionAction.deposit,
          amount: 10000,
          status: TransactionSyncStatus.pending,
          timestamp: DateTime.now().subtract(
            LocalTransactionCache.replayWindow + const Duration(minutes: 1),
          ),
        ),
      );

      await repository.deposit(amount: 100.0);

      expect(keyOf(httpAdapter.lastRequest), isNot('stale-key'));
      expect(cache.intents, hasLength(2));
      expect(
        cache.intents['stale-key']!.status,
        TransactionSyncStatus.pending,
      );
    });

    test('an intent inside the replay window is reused', () async {
      await cache.saveIntent(
        PendingTransaction(
          idempotencyKey: 'fresh-key',
          action: TransactionAction.deposit,
          amount: 10000,
          status: TransactionSyncStatus.pending,
          timestamp: DateTime.now().subtract(const Duration(seconds: 30)),
        ),
      );

      await repository.deposit(amount: 100.0);

      expect(keyOf(httpAdapter.lastRequest), 'fresh-key');
      expect(cache.intents, hasLength(1));
    });
  });
}
