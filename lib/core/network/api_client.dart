import 'dart:io';
import 'package:crypto/crypto.dart';
import 'package:dio/dio.dart';
import 'package:dio/io.dart';
import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:pretty_dio_logger/pretty_dio_logger.dart';
import '../config/security_config.dart';
import '../storage/secure_token_storage.dart';
import 'interceptors/auth_interceptor.dart';
import 'interceptors/idempotency_interceptor.dart';

class ApiClient {
  late final Dio dio;

  static const String _host = 'bankapi.veegil.com';

  ApiClient({
    required SecureTokenStorage tokenStorage,
    required void Function() onSessionExpired,
  }) {
    dio = Dio(
      BaseOptions(
        baseUrl: 'https://$_host/api/v1',
        connectTimeout: const Duration(seconds: 15),
        receiveTimeout: const Duration(seconds: 15),
      ),
    );

    if (SecurityConfig.isPinningEnabled) {
      dio.httpClientAdapter = IOHttpClientAdapter(
        createHttpClient: () {
          final client = HttpClient(
            context: SecurityContext(withTrustedRoots: false),
          );
          client.badCertificateCallback =
              (X509Certificate cert, String host, int port) {
                if (host != _host) return false;
                return sha256.convert(cert.der).toString() ==
                    SecurityConfig.certPinSha256;
              };
          return client;
        },
      );
    }

    dio.interceptors.addAll([
      AuthInterceptor(
        tokenStorage: tokenStorage,
        onSessionExpired: onSessionExpired,
      ),
      IdempotencyInterceptor(),

      if (kDebugMode) PrettyDioLogger(maxWidth: 200),

    ]);
  }
}
