enum TransactionType {
  credit,
  debit;

  factory TransactionType.fromString(String value) {
    return TransactionType.values.firstWhere(
      (e) => e.name.toLowerCase() == value.toLowerCase(),
      orElse: () => throw ArgumentError('Invalid TransactionType: $value'),
    );
  }
}

enum TransactionAction {
  deposit,
  transfer,
  withdraw;

  factory TransactionAction.fromString(String value) {
    return TransactionAction.values.firstWhere(
      (e) => e.name.toLowerCase() == value.toLowerCase(),
      orElse: () => throw ArgumentError('Invalid TransactionAction: $value'),
    );
  }
}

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
