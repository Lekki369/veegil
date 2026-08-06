import 'package:dio/dio.dart';
import 'package:uuid/uuid.dart';
import '../models/transaction_action.dart';
import '../models/transaction_sync_status.dart';
import '../../../core/storage/local_transaction_cache.dart';
import '../../../core/storage/pending_transaction.dart';
import '../../../core/network/exceptions/dio_exception_manager.dart';
import '../../../core/models/pagination/paginated_response.dart';
import '../models/transaction_model.dart';

class TransactionRepository {
  final Dio _dio;
  final LocalTransactionCache _cache;
  final Uuid _uuid = const Uuid();

  TransactionRepository(this._dio, this._cache);

  Future<PaginatedResponse<TransactionModel>> fetchTransactions({
    required int limit,
    required int offset,
  }) async {
    try {
      final response = await _dio.get(
        '/transactions',
        queryParameters: {'limit': limit, 'offset': offset},
      );
      return PaginatedResponse.fromVeegil(
        response.data,
        TransactionModel.fromJson,
      );
    } on DioException catch (e) {
      throw DioExceptionManager.getErrorMessage(e);
    }
  }

  Future<void> deposit({required double amount}) {
    return _moveMoney(
      path: '/accounts/deposit',
      action: TransactionAction.deposit,
      amount: amount,
      body: {'amount': amount},
    );
  }

  Future<void> withdraw({required double amount}) {
    return _moveMoney(
      path: '/accounts/withdraw',
      action: TransactionAction.withdraw,
      amount: amount,
      body: {'amount': amount},
    );
  }

  Future<void> transfer({
    required String phoneNumber,
    required double amount,
  }) {
    return _moveMoney(
      path: '/accounts/transfer',
      action: TransactionAction.transfer,
      amount: amount,
      recipientPhone: phoneNumber,
      body: {'phoneNumber': phoneNumber, 'amount': amount},
    );
  }

  Future<void> _moveMoney({
    required String path,
    required TransactionAction action,
    required double amount,
    required Map<String, dynamic> body,
    String? recipientPhone,
  }) async {
    final minorUnits = (amount * 100).round();

    final replayable = _cache.findReplayableIntent(
      action: action,
      amount: minorUnits,
      recipientPhone: recipientPhone,
    );

    final idempotencyKey = replayable?.idempotencyKey ?? _uuid.v4();

    if (replayable == null) {
      await _cache.saveIntent(
        PendingTransaction(
          idempotencyKey: idempotencyKey,
          action: action,
          amount: minorUnits,
          recipientPhone: recipientPhone,
          status: TransactionSyncStatus.pending,
          timestamp: DateTime.now(),
        ),
      );
    }

    try {
      await _dio.post(
        path,
        data: body,
        options: Options(headers: {'Idempotency-Key': idempotencyKey}),
      );

      await _cache.updateIntentStatus(
        idempotencyKey,
        TransactionSyncStatus.confirmed,
      );
    } on DioException catch (e) {
      if (e.type != DioExceptionType.connectionTimeout &&
          e.type != DioExceptionType.receiveTimeout) {
        await _cache.updateIntentStatus(
          idempotencyKey,
          TransactionSyncStatus.failed,
        );
      }
      throw DioExceptionManager.getErrorMessage(e);
    }
  }
}
