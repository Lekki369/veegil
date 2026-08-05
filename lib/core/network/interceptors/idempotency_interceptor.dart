import 'package:dio/dio.dart';
import 'package:uuid/uuid.dart';

class IdempotencyInterceptor extends Interceptor {
  final Uuid _uuid = const Uuid();

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    // Only auto-inject if no Idempotency-Key was already set (e.g. by the repository)
    if (options.method.toUpperCase() == 'POST' &&
        options.path.contains('/accounts/') &&
        !options.headers.containsKey('Idempotency-Key')) {
      options.headers['Idempotency-Key'] = _uuid.v4();
    }
    return handler.next(options);
  }
}

