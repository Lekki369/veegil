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
