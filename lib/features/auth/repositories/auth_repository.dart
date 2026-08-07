import 'package:dio/dio.dart';
import '../models/user_model.dart';
import '../../../core/storage/secure_token_storage.dart';
import '../../../core/network/exceptions/dio_exception_manager.dart';

class AuthRepository {
  final Dio _dio;
  final SecureTokenStorage _tokenStorage;

  AuthRepository({required this._dio, required this._tokenStorage});

  Future<UserModel> authenticate(String path, String phone, String password) async {
    try {
      final response = await _dio.post(path, data: {'phoneNumber': phone, 'password': password});
      final data = response.data['data'];
      final expiresIn = data['expiresIn'] as int?;
      await _tokenStorage.saveToken(data['token'] as String, expiresIn: expiresIn);
      return UserModel.fromJson(data['user'] as Map<String, dynamic>);
    } on DioException catch (e) {
      throw DioExceptionManager.toApiException(e);
    }
  }

  Future<UserModel> fetchCurrentUser() async {
    try {
      final response = await _dio.get('/auth/me');
      return UserModel.fromJson(response.data['data'] as Map<String, dynamic>);
    } on DioException catch (e) {
      throw DioExceptionManager.toApiException(e);
    }
  }

  Future<bool> verifyPassword(String phone, String password) async {
    try {
      await _dio.post(
        '/auth/login',
        data: {'phoneNumber': phone, 'password': password},
      );
      return true;
    } on DioException catch (e) {
      final failure = DioExceptionManager.toApiException(e);
      if (failure.statusCode == 400 || failure.statusCode == 401) return false;
      throw failure;
    }
  }

  Future<void> logout() async {
    await _tokenStorage.clearToken();
  }
}
