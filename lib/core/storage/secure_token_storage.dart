class SecureTokenStorage {
  static final SecureTokenStorage _instance = SecureTokenStorage._();
  factory SecureTokenStorage() => _instance;
  SecureTokenStorage._();

  String? _token;
  DateTime? _expiresAt;

  Future<void> saveToken(String token, {int? expiresIn}) async {
    _token = token;
    _expiresAt = expiresIn != null
        ? DateTime.now().add(Duration(seconds: expiresIn))
        : null;
  }

  Future<String?> getToken() async {
    if (_token == null) return null;
    if (_expiresAt != null && DateTime.now().isAfter(_expiresAt!)) {
      await clearToken();
      return null;
    }
    return _token;
  }

  Future<void> clearToken() async {
    _token = null;
    _expiresAt = null;
  }
}
