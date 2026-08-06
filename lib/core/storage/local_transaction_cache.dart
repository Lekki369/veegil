import 'package:hive/hive.dart';
import '../../features/transactions/models/transaction_action.dart';
import '../../features/transactions/models/transaction_sync_status.dart';
import 'pending_transaction.dart';

class LocalTransactionCache {
  static const String _boxName = 'pending_transactions';
  late final Box<Map<dynamic, dynamic>> _box;

  Future<void> init() async {
    _box = await Hive.openBox<Map<dynamic, dynamic>>(_boxName);
  }

  Future<void> saveIntent(PendingTransaction intent) async {
    await _box.put(intent.idempotencyKey, {
      'action': intent.action.name,
      'amount': intent.amount,
      'recipientPhone': intent.recipientPhone,
      'status': intent.status.name,
      'timestamp': intent.timestamp.toIso8601String(),
    });
  }

  PendingTransaction? getIntent(String idempotencyKey) {
    final record = _box.get(idempotencyKey);

    if (record == null) return null;

    return PendingTransaction(
      idempotencyKey: idempotencyKey,
      action: TransactionAction.fromString(record['action'] as String),
      amount: record['amount'] as int,
      recipientPhone: record['recipientPhone'] as String?,
      status: TransactionSyncStatus.fromString(record['status'] as String),
      timestamp: DateTime.parse(record['timestamp'] as String),
    );
  }

  Future<void> updateIntentStatus(
    String idempotencyKey,
    TransactionSyncStatus status,
  ) async {
    final record = _box.get(idempotencyKey);
    if (record != null) {
      record['status'] = status.name;
      await _box.put(idempotencyKey, record);
    }
  }

  Future<void> clearAll() async {
    await _box.clear();
  }
}
