enum TransactionSyncStatus {
  pending,
  confirmed,
  failed;

  factory TransactionSyncStatus.fromString(String value) {
    return TransactionSyncStatus.values.firstWhere(
      (e) => e.name.toLowerCase() == value.toLowerCase(),
      orElse: () => throw ArgumentError('Invalid TransactionSyncStatus: $value'),
    );
  }
}
