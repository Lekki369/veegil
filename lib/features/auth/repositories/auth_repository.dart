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
      throw DioExceptionManager.getErrorMessage(e);
    }
  }

  Future<UserModel> fetchCurrentUser() async {
    try {
      final response = await _dio.get('/auth/me');
      return UserModel.fromJson(response.data['data'] as Map<String, dynamic>);
    } on DioException catch (e) {
      throw DioExceptionManager.getErrorMessage(e);
    }
  }

  Future<void> logout() async {
    await _tokenStorage.clearToken();
  }
}
