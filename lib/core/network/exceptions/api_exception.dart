import '../../models/money.dart';

class ApiException implements Exception {
  const ApiException({
    required this.message,
    this.code,
    this.balance,
    this.statusCode,
  });

  static const String insufficientFundsCode = 'INSUFFICIENT_FUNDS';

  final String message;

  final String? code;

  final Money? balance;

  final int? statusCode;

  bool get isInsufficientFunds => code == insufficientFundsCode;

  @override
  String toString() => message;
}
