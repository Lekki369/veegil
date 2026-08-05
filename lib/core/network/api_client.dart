import 'dart:io';
import 'package:crypto/crypto.dart';
import 'package:dio/dio.dart';
import 'package:dio/io.dart';
import '../storage/secure_token_storage.dart';
import 'interceptors/auth_interceptor.dart';
import 'interceptors/idempotency_interceptor.dart';

class ApiClient {
  late final Dio dio;
  // TODO(SECURITY): Replace with the actual SHA-256 fingerprint of the server's leaf certificate.
  // Run: openssl s_client -connect bankapi.veegil.com:443 | openssl x509 -noout -fingerprint -sha256
  // Without the real hash, cert pinning is NON-FUNCTIONAL and all TLS connections will be rejected.
  static const String _pinnedHash = 'YOUR_SHA256_FINGERPRINT_HERE';

  ApiClient({
    required SecureTokenStorage tokenStorage,
    required void Function() onSessionExpired,
  }) {
    dio = Dio(
      BaseOptions(
        baseUrl: 'https://bankapi.veegil.com/api/v1',
        connectTimeout: const Duration(seconds: 15),
        receiveTimeout: const Duration(seconds: 15),
      ),
    );

    dio.httpClientAdapter = IOHttpClientAdapter(
      createHttpClient: () {
        final client = HttpClient(context: SecurityContext(withTrustedRoots: false));
        client.badCertificateCallback = (X509Certificate cert, String host, int port) {
          if (host != 'bankapi.veegil.com') return false;
          return sha256.convert(cert.der).toString() == _pinnedHash;
        };
        return client;
      },
    );

    dio.interceptors.addAll([
      AuthInterceptor(tokenStorage: tokenStorage, onSessionExpired: onSessionExpired),
      IdempotencyInterceptor(),
      // Application-Level Encryption (ALE) interceptor placeholder: 
      // AES-GCM encryption with server's RSA public key for in-transit data payload protection.
    ]);
  }
}
