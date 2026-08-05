import 'package:equatable/equatable.dart';

class DirectoryUser extends Equatable {
  final String phoneNumber;
  final DateTime created;

  const DirectoryUser({
    required this.phoneNumber,
    required this.created,
  });

  factory DirectoryUser.fromJson(Map<String, dynamic> json) {
    return DirectoryUser(
      phoneNumber: json['phoneNumber'] as String,
      created: DateTime.parse(json['created'] as String),
    );
  }

  @override
  List<Object?> get props => [phoneNumber, created];
}
