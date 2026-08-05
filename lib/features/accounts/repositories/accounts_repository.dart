import 'package:dio/dio.dart';
import '../models/directory_user_model.dart';
import '../../../core/network/exceptions/dio_exception_manager.dart';

class AccountsRepository {
  final Dio _dio;

  AccountsRepository(this._dio);

  Future<List<DirectoryUser>> fetchDirectory({int limit = 50, int offset = 0}) async {
    try {
      final response = await _dio.get(
        '/accounts/list',
        queryParameters: {'limit': limit, 'offset': offset},
      );
      
      final data = response.data['data'] as List;
      return data.map((e) => DirectoryUser.fromJson(e as Map<String, dynamic>)).toList();
    } on DioException catch (e) {
      throw DioExceptionManager.getErrorMessage(e);
    }
  }
}
