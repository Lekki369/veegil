import 'package:dio/dio.dart';
import 'package:uuid/uuid.dart';
import '../models/transaction_enums.dart';
import '../../../core/storage/local_transaction_cache.dart';
import '../../../core/network/exceptions/dio_exception_manager.dart';

class TransactionRepository {
  final Dio _dio;
  final LocalTransactionCache _cache;
  final Uuid _uuid = const Uuid();

  TransactionRepository(this._dio, this._cache);

  /// Exposes the Dio instance for direct API calls (e.g. pagination).
  Dio get dio => _dio;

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
  
  // Deposit and Withdraw functions would similarly map to TransactionAction.deposit and TransactionAction.withdraw
}
