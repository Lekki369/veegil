import 'package:hive/hive.dart';
import '../../features/transactions/models/transaction_action.dart';
import '../../features/transactions/models/transaction_sync_status.dart';
import 'pending_transaction.dart';

class LocalTransactionCache {
  static const String _boxName = 'pending_transactions';

  static const Duration replayWindow = Duration(minutes: 5);

  late final Box<Map<dynamic, dynamic>> _box;

  Future<void> init({HiveAesCipher? cipher}) async {
    _box = await _openOrRecreateBox(cipher);
  }

  Future<Box<Map<dynamic, dynamic>>> _openOrRecreateBox(
    HiveAesCipher? cipher,
  ) async {
    try {
      return await Hive.openBox<Map<dynamic, dynamic>>(
        _boxName,
        encryptionCipher: cipher,
      );
    } catch (_) {
      await Hive.deleteBoxFromDisk(_boxName);
      return Hive.openBox<Map<dynamic, dynamic>>(
        _boxName,
        encryptionCipher: cipher,
      );
    }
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

    return _decode(idempotencyKey, record);
  }

  PendingTransaction? findReplayableIntent({
    required TransactionAction action,
    required int amount,
    String? recipientPhone,
  }) {
    final oldestReplayable = DateTime.now().subtract(replayWindow);

    for (final key in _box.keys) {
      final record = _box.get(key);
      if (record == null) continue;

      final intent = _decode(key as String, record);
      if (intent.status != TransactionSyncStatus.pending) continue;
      if (intent.action != action) continue;
      if (intent.amount != amount) continue;
      if (intent.recipientPhone != recipientPhone) continue;
      if (intent.timestamp.isBefore(oldestReplayable)) continue;

      return intent;
    }
    return null;
  }

  List<PendingTransaction> pendingIntents() {
    final result = <PendingTransaction>[];
    for (final key in _box.keys) {
      final record = _box.get(key);
      if (record == null) continue;

      final intent = _decode(key as String, record);
      if (intent.status == TransactionSyncStatus.pending) result.add(intent);
    }
    result.sort((a, b) => a.timestamp.compareTo(b.timestamp));
    return result;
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

  PendingTransaction _decode(String key, Map<dynamic, dynamic> record) {
    return PendingTransaction(
      idempotencyKey: key,
      action: TransactionAction.fromString(record['action'] as String),
      amount: record['amount'] as int,
      recipientPhone: record['recipientPhone'] as String?,
      status: TransactionSyncStatus.fromString(record['status'] as String),
      timestamp: DateTime.parse(record['timestamp'] as String),
    );
  }
}
