import 'package:veegil/features/auth/models/user_model.dart';
import 'package:veegil/features/auth/providers/auth_providers.dart';

class FakeAuthNotifier extends AuthNotifier {
  FakeAuthNotifier(this._user, {this.passwordMatches = true, this.verifyError});

  final UserModel? _user;
  final bool passwordMatches;
  final Object? verifyError;

  final List<String> verifiedPasswords = [];

  @override
  Future<UserModel?> build() async => _user;

  @override
  Future<bool> verifyPassword(String password) async {
    verifiedPasswords.add(password);

    final error = verifyError;
    if (error != null) throw error;

    return passwordMatches;
  }
}
