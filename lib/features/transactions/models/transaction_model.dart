import 'package:equatable/equatable.dart';
import '../../../core/models/money.dart';
import 'transaction_enums.dart';

class TransactionModel extends Equatable {
  final String id;
  final TransactionType type;
  final Money amount;
  final String phoneNumber;
  final String? counterparty;
  final Money balance;
  final String? note;
  final DateTime created;

  const TransactionModel({
    required this.id,
    required this.type,
    required this.amount,
    required this.phoneNumber,
    this.counterparty,
    required this.balance,
    this.note,
    required this.created,
  });

  factory TransactionModel.fromJson(Map<String, dynamic> json) {
    return TransactionModel(
      id: json['id'] as String,
      type: TransactionType.fromString(json['type'] as String),
      amount: Money.fromDouble((json['amount'] as num).toDouble()),
      phoneNumber: json['phoneNumber'] as String,
      counterparty: json['counterparty'] as String?,
      balance: Money.fromDouble((json['balance'] as num).toDouble()),
      note: json['note'] as String?,
      created: DateTime.parse(json['created'] as String),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'type': type.name,
      'amount': amount.asDouble,
      'phoneNumber': phoneNumber,
      'counterparty': counterparty,
      'balance': balance.asDouble,
      'note': note,
      'created': created.toIso8601String(),
    };
  }

  @override
  List<Object?> get props => [id, type, amount, phoneNumber, counterparty, balance, note, created];
}
