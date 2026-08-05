import 'package:equatable/equatable.dart';
import '../../../core/models/money.dart';

class UserModel extends Equatable {
  final String phoneNumber;
  final Money balance;
  final DateTime created;

  const UserModel({
    required this.phoneNumber,
    required this.balance,
    required this.created,
  });

  UserModel copyWith({
    String? phoneNumber,
    Money? balance,
    DateTime? created,
  }) {
    return UserModel(
      phoneNumber: phoneNumber ?? this.phoneNumber,
      balance: balance ?? this.balance,
      created: created ?? this.created,
    );
  }

  factory UserModel.fromJson(Map<String, dynamic> json) {
    return UserModel(
      phoneNumber: json['phoneNumber'] as String,
      balance: Money.fromDouble((json['balance'] as num).toDouble()),
      created: DateTime.parse(json['created'] as String),
    );
  }

  @override
  List<Object?> get props => [phoneNumber, balance, created];
}
