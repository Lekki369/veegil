import 'package:veegil/core/storage/local_transaction_cache.dart';
import 'package:veegil/core/storage/pending_transaction.dart';
import 'package:veegil/features/transactions/models/transaction_sync_status.dart';

class FakeLocalTransactionCache implements LocalTransactionCache {
  final Map<String, PendingTransaction> intents = {};

  @override
  Future<void> init() async {}

  @override
  Future<void> saveIntent(PendingTransaction intent) async {
    intents[intent.idempotencyKey] = intent;
  }

  @override
  PendingTransaction? getIntent(String idempotencyKey) {
    return intents[idempotencyKey];
  }

  @override
  Future<void> updateIntentStatus(
    String idempotencyKey,
    TransactionSyncStatus status,
  ) async {
    final existing = intents[idempotencyKey];
    if (existing == null) return;

    intents[idempotencyKey] = PendingTransaction(
      idempotencyKey: existing.idempotencyKey,
      action: existing.action,
      amount: existing.amount,
      recipientPhone: existing.recipientPhone,
      status: status,
      timestamp: existing.timestamp,
    );
  }

  @override
  Future<void> clearAll() async {
    intents.clear();
  }
}
