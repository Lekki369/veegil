import '../../features/transactions/models/transaction_action.dart';
import '../../features/transactions/models/transaction_sync_status.dart';

class PendingTransaction {
  final String idempotencyKey;
  final TransactionAction action;
  final int amount;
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
