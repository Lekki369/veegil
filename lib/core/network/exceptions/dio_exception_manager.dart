import 'dart:io';
import 'package:dio/dio.dart';

class DioExceptionManager {
  static String getErrorMessage(DioException error) {
    if (error.error is HandshakeException) {
      // Trigger RASP hard-lock protocol here if proxy/root is detected
      return 'Secure connection failed. MITM proxy or untrusted network detected.';
    }

    if (error.type == DioExceptionType.connectionTimeout || 
        error.type == DioExceptionType.receiveTimeout) {
      return 'Connection timed out. Please check your network and try again.';
    }

    if (error.response?.data != null && error.response?.data is Map<String, dynamic>) {
      final message = error.response!.data['message'];
      if (message != null) return message.toString();
    }

    return error.message ?? 'An unexpected network error occurred';
  }
}
