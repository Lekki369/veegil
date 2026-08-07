import 'package:veegil/features/auth/models/user_model.dart';
import 'package:veegil/features/auth/providers/auth_providers.dart';

class FakeAuthNotifier extends AuthNotifier {
  FakeAuthNotifier(this._user);

  final UserModel? _user;

  @override
  Future<UserModel?> build() async => _user;
}
