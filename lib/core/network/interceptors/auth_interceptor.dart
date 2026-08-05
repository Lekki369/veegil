import 'package:dio/dio.dart';
import '../../storage/secure_token_storage.dart';

class AuthInterceptor extends QueuedInterceptor {
  final SecureTokenStorage _tokenStorage;
  final void Function() _onSessionExpired;

  AuthInterceptor({
    required this._tokenStorage,
    required void Function() onSessionExpired,
  })  : _onSessionExpired = onSessionExpired;

  @override
  Future<void> onRequest(RequestOptions options, RequestInterceptorHandler handler) async {
    final token = await _tokenStorage.getToken();
    if (token != null && token.isNotEmpty) {
      options.headers['Authorization'] = 'Bearer $token';
    }
    options.headers['Content-Type'] = 'application/json';
    return handler.next(options);
  }

  @override
  Future<void> onError(DioException err, ErrorInterceptorHandler handler) async {
    if (err.response?.statusCode == 401) {
      await _tokenStorage.clearToken();
      _onSessionExpired();
    }
    return handler.next(err);
  }
}
