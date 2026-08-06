import 'package:veegil/core/storage/secure_token_storage.dart';

class FakeTokenStorage implements SecureTokenStorage {
  String? savedToken;
  int? savedExpiresIn;
  bool wasCleared = false;

  @override
  Future<void> saveToken(String token, {int? expiresIn}) async {
    savedToken = token;
    savedExpiresIn = expiresIn;
  }

  @override
  Future<String?> getToken() async => savedToken;

  @override
  Future<void> clearToken() async {
    savedToken = null;
    savedExpiresIn = null;
    wasCleared = true;
  }
}
