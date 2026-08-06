import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:veegil/core/network/exceptions/dio_exception_manager.dart';

void main() {
  final requestOptions = RequestOptions(path: '/transactions');

  group('DioExceptionManager', () {
    test('reports handshake failures as a possible MITM', () {
      final error = DioException(
        requestOptions: requestOptions,
        error: const HandshakeException('bad cert'),
      );

      expect(
        DioExceptionManager.getErrorMessage(error),
        'Secure connection failed. MITM proxy or untrusted network detected.',
      );
    });

    test('handshake check takes priority over response body', () {
      final error = DioException(
        requestOptions: requestOptions,
        error: const HandshakeException('bad cert'),
        response: Response(
          requestOptions: requestOptions,
          data: {'message': 'Insufficient funds'},
        ),
      );

      expect(
        DioExceptionManager.getErrorMessage(error),
        contains('MITM proxy'),
      );
    });

    test('maps connection timeout to a retry message', () {
      final error = DioException(
        requestOptions: requestOptions,
        type: DioExceptionType.connectionTimeout,
      );

      expect(
        DioExceptionManager.getErrorMessage(error),
        'Connection timed out. Please check your network and try again.',
      );
    });

    test('maps receive timeout to a retry message', () {
      final error = DioException(
        requestOptions: requestOptions,
        type: DioExceptionType.receiveTimeout,
      );

      expect(
        DioExceptionManager.getErrorMessage(error),
        'Connection timed out. Please check your network and try again.',
      );
    });

    test('surfaces the server message from the response body', () {
      final error = DioException(
        requestOptions: requestOptions,
        response: Response(
          requestOptions: requestOptions,
          statusCode: 400,
          data: {'message': 'Insufficient funds'},
        ),
      );

      expect(DioExceptionManager.getErrorMessage(error), 'Insufficient funds');
    });

    test('stringifies a non-string server message', () {
      final error = DioException(
        requestOptions: requestOptions,
        response: Response(
          requestOptions: requestOptions,
          statusCode: 400,
          data: {'message': 42},
        ),
      );

      expect(DioExceptionManager.getErrorMessage(error), '42');
    });

    test('falls back to the Dio message when the body has no message key', () {
      final error = DioException(
        requestOptions: requestOptions,
        message: 'Request failed',
        response: Response(
          requestOptions: requestOptions,
          statusCode: 500,
          data: {'error': 'server exploded'},
        ),
      );

      expect(DioExceptionManager.getErrorMessage(error), 'Request failed');
    });

    test('falls back to the Dio message for a non-map body', () {
      final error = DioException(
        requestOptions: requestOptions,
        message: 'Request failed',
        response: Response(
          requestOptions: requestOptions,
          statusCode: 502,
          data: 'Bad Gateway',
        ),
      );

      expect(DioExceptionManager.getErrorMessage(error), 'Request failed');
    });

    test('uses a generic message when nothing else is available', () {
      final error = DioException(requestOptions: requestOptions);

      expect(
        DioExceptionManager.getErrorMessage(error),
        'An unexpected network error occurred',
      );
    });
  });
}
