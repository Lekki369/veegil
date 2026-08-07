import 'package:hive/hive.dart';
import 'package:veegil/core/storage/local_transaction_cache.dart';
import 'package:veegil/core/storage/pending_transaction.dart';
import 'package:veegil/features/transactions/models/transaction_action.dart';
import 'package:veegil/features/transactions/models/transaction_sync_status.dart';

class FakeLocalTransactionCache implements LocalTransactionCache {
  final Map<String, PendingTransaction> intents = {};

  @override
  Future<void> init({HiveAesCipher? cipher}) async {}

  @override
  Future<void> saveIntent(PendingTransaction intent) async {
    intents[intent.idempotencyKey] = intent;
  }

  @override
  PendingTransaction? getIntent(String idempotencyKey) {
    return intents[idempotencyKey];
  }

  @override
  PendingTransaction? findReplayableIntent({
    required TransactionAction action,
    required int amount,
    String? recipientPhone,
  }) {
    final oldestReplayable = DateTime.now().subtract(
      LocalTransactionCache.replayWindow,
    );

    for (final intent in intents.values) {
      if (intent.status != TransactionSyncStatus.pending) continue;
      if (intent.action != action) continue;
      if (intent.amount != amount) continue;
      if (intent.recipientPhone != recipientPhone) continue;
      if (intent.timestamp.isBefore(oldestReplayable)) continue;
      return intent;
    }
    return null;
  }

  @override
  List<PendingTransaction> pendingIntents() {
    final result = intents.values
        .where((intent) => intent.status == TransactionSyncStatus.pending)
        .toList();
    result.sort((a, b) => a.timestamp.compareTo(b.timestamp));
    return result;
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
