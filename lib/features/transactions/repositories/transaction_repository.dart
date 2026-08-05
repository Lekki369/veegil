import 'package:dio/dio.dart';
import 'package:uuid/uuid.dart';
import '../models/transaction_enums.dart';
import '../../../core/storage/local_transaction_cache.dart';
import '../../../core/network/exceptions/dio_exception_manager.dart';
import '../../../core/models/pagination/paginated_response.dart';
import '../models/transaction_model.dart';

class TransactionRepository {
  final Dio _dio;
  final LocalTransactionCache _cache;
  final Uuid _uuid = const Uuid();

  TransactionRepository(this._dio, this._cache);

  /// Fetches a paginated list of transactions.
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

  /// Deposits funds into the authenticated user's account.
  Future<void> deposit({required double amount}) async {
    final idempotencyKey = _uuid.v4();

    await _cache.saveIntent(
      PendingTransaction(
        idempotencyKey: idempotencyKey,
        action: TransactionAction.deposit,
        amount: (amount * 100).round(),
        status: TransactionSyncStatus.pending,
        timestamp: DateTime.now(),
      ),
    );

    try {
      await _dio.post(
        '/accounts/deposit',
        data: {'amount': amount},
        options: Options(headers: {'Idempotency-Key': idempotencyKey}),
      );

      await _cache.updateIntentStatus(idempotencyKey, TransactionSyncStatus.confirmed);
    } on DioException catch (e) {
      if (e.type != DioExceptionType.connectionTimeout && e.type != DioExceptionType.receiveTimeout) {
        await _cache.updateIntentStatus(idempotencyKey, TransactionSyncStatus.failed);
      }
      throw DioExceptionManager.getErrorMessage(e);
    }
  }

  /// Transfers funds to another user by phone number.
  Future<void> transfer({required String phoneNumber, required double amount}) async {
    final idempotencyKey = _uuid.v4();
    
    await _cache.saveIntent(
      PendingTransaction(
        idempotencyKey: idempotencyKey,
        action: TransactionAction.transfer,
        amount: (amount * 100).round(),
        recipientPhone: phoneNumber,
        status: TransactionSyncStatus.pending,
        timestamp: DateTime.now(),
      ),
    );

    try {
      await _dio.post(
        '/accounts/transfer',
        data: {'phoneNumber': phoneNumber, 'amount': amount},
        options: Options(headers: {'Idempotency-Key': idempotencyKey}),
      );

      await _cache.updateIntentStatus(idempotencyKey, TransactionSyncStatus.confirmed);
    } on DioException catch (e) {
      if (e.type != DioExceptionType.connectionTimeout && e.type != DioExceptionType.receiveTimeout) {
        await _cache.updateIntentStatus(idempotencyKey, TransactionSyncStatus.failed);
      }
      throw DioExceptionManager.getErrorMessage(e);
    }
  }
  
  // Withdraw function would similarly map to TransactionAction.withdraw
}

