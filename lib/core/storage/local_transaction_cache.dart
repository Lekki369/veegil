import 'package:hive/hive.dart';
import '../../features/transactions/models/transaction_enums.dart';

class PendingTransaction {
  final String idempotencyKey;
  final TransactionAction action; 
  final int amount; // stored in minor units
  final String? recipientPhone;
  final TransactionSyncStatus status;
  final DateTime timestamp;

  PendingTransaction({
    required this.idempotencyKey,
    required this.action,
    required this.amount,
    this.recipientPhone,
    required this.status,
    required this.timestamp,
  });
}

class LocalTransactionCache {
  static const String _boxName = 'pending_transactions';

  Future<void> saveIntent(PendingTransaction intent) async {
    final box = await Hive.openBox<Map<dynamic, dynamic>>(_boxName);
    await box.put(intent.idempotencyKey, {
      'action': intent.action.name,
      'amount': intent.amount,
      'recipientPhone': intent.recipientPhone,
      'status': intent.status.name,
      'timestamp': intent.timestamp.toIso8601String(),
    });
  }

  Future<PendingTransaction?> getIntent(String idempotencyKey) async {
    final box = await Hive.openBox<Map<dynamic, dynamic>>(_boxName);
    final record = box.get(idempotencyKey);
    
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

  Future<void> updateIntentStatus(String idempotencyKey, TransactionSyncStatus status) async {
    final box = await Hive.openBox<Map<dynamic, dynamic>>(_boxName);
    final record = box.get(idempotencyKey);
    if (record != null) {
      record['status'] = status.name;
      await box.put(idempotencyKey, record);
    }
  }

  Future<void> clearAll() async {
    final box = await Hive.openBox<Map<dynamic, dynamic>>(_boxName);
    await box.clear();
  }
}
