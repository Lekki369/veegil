import 'dart:io';
import 'package:dio/dio.dart';

import '../../models/money.dart';
import 'api_exception.dart';

class DioExceptionManager {
  static String getErrorMessage(DioException error) {
    if (error.error is HandshakeException) {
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

  static ApiException toApiException(DioException error) {
    if (error.error is HandshakeException) {
      return ApiException(
        message: getErrorMessage(error),
        statusCode: error.response?.statusCode,
      );
    }

    final body = _body(error);
    final code = body?['code']?.toString();
    final balance = _balance(body);

    return ApiException(
      message: _message(error, code: code, balance: balance),
      code: code,
      balance: balance,
      statusCode: error.response?.statusCode,
    );
  }

  static String _message(
    DioException error, {
    required String? code,
    required Money? balance,
  }) {
    final message = getErrorMessage(error);

    if (code == ApiException.insufficientFundsCode && balance != null) {
      final sentence = message.endsWith('.') ? message : '$message.';
      return '$sentence You have ${balance.formatted()} available.';
    }

    return message;
  }

  static Map<String, dynamic>? _body(DioException error) {
    final data = error.response?.data;
    return data is Map<String, dynamic> ? data : null;
  }

  static Money? _balance(Map<String, dynamic>? body) {
    final data = body?['data'];
    if (data is! Map) return null;

    final balance = data['balance'];
    return balance is num ? Money.fromDouble(balance.toDouble()) : null;
  }
}
