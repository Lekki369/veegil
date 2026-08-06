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
