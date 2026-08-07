import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:veegil/core/models/money.dart';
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

  group('DioExceptionManager.toApiException', () {
    test('does not double the full stop when the server message ends in one',
        () {
      final error = DioException(
        requestOptions: requestOptions,
        response: Response(
          requestOptions: requestOptions,
          statusCode: 400,
          data: {
            'message': 'Insufficient balance.',
            'data': {'balance': 265813.5},
            'code': 'INSUFFICIENT_FUNDS',
          },
        ),
      );

      expect(
        DioExceptionManager.toApiException(error).message,
        'Insufficient balance. You have ₦265,813.50 available.',
      );
    });

    test('reports a handshake failure without an insufficient funds verdict',
        () {
      final error = DioException(
        requestOptions: requestOptions,
        error: const HandshakeException('bad cert'),
        response: Response(
          requestOptions: requestOptions,
          statusCode: 400,
          data: {
            'message': 'Insufficient balance',
            'data': {'balance': 265813.5},
            'code': 'INSUFFICIENT_FUNDS',
          },
        ),
      );

      final exception = DioExceptionManager.toApiException(error);

      expect(exception.message, contains('MITM proxy'));
      expect(exception.isInsufficientFunds, isFalse);
      expect(exception.code, isNull);
      expect(exception.balance, isNull);
    });

    test('parses the server insufficient balance body into an enriched message',
        () {
      final error = DioException(
        requestOptions: requestOptions,
        response: Response(
          requestOptions: requestOptions,
          statusCode: 400,
          data: {
            'status': 'error',
            'message': 'Insufficient balance',
            'data': {'balance': 265813.5},
            'requestId': 'c4f1a2be-91d0-4a3f-9c7e-1f2b3d4e5a6b',
            'code': 'INSUFFICIENT_FUNDS',
          },
        ),
      );

      final exception = DioExceptionManager.toApiException(error);

      expect(exception.code, 'INSUFFICIENT_FUNDS');
      expect(exception.isInsufficientFunds, isTrue);
      expect(exception.balance, Money.fromDouble(265813.5));
      expect(exception.statusCode, 400);
      expect(
        exception.message,
        'Insufficient balance. You have ₦265,813.50 available.',
      );
      expect(exception.toString(), exception.message);
    });

    test('leaves the message un-enriched when no balance accompanies the code',
        () {
      final error = DioException(
        requestOptions: requestOptions,
        response: Response(
          requestOptions: requestOptions,
          statusCode: 400,
          data: {
            'message': 'Insufficient balance',
            'code': 'INSUFFICIENT_FUNDS',
          },
        ),
      );

      final exception = DioExceptionManager.toApiException(error);

      expect(exception.message, 'Insufficient balance');
      expect(exception.code, 'INSUFFICIENT_FUNDS');
      expect(exception.balance, isNull);
    });

    test('does not enrich the message for a code other than insufficient funds',
        () {
      final error = DioException(
        requestOptions: requestOptions,
        response: Response(
          requestOptions: requestOptions,
          statusCode: 422,
          data: {
            'message': 'Daily limit exceeded',
            'data': {'balance': 265813.5},
            'code': 'LIMIT_EXCEEDED',
          },
        ),
      );

      final exception = DioExceptionManager.toApiException(error);

      expect(exception.message, 'Daily limit exceeded');
      expect(exception.code, 'LIMIT_EXCEEDED');
      expect(exception.isInsufficientFunds, isFalse);
      expect(exception.balance, Money.fromDouble(265813.5));
    });

    test('parses a balance sent as an integer', () {
      final error = DioException(
        requestOptions: requestOptions,
        response: Response(
          requestOptions: requestOptions,
          statusCode: 400,
          data: {
            'message': 'Insufficient balance',
            'data': {'balance': 2000},
            'code': 'INSUFFICIENT_FUNDS',
          },
        ),
      );

      final exception = DioExceptionManager.toApiException(error);

      expect(exception.balance, const Money(200000));
      expect(
        exception.message,
        'Insufficient balance. You have ₦2,000.00 available.',
      );
    });

    test('returns a null balance when data is not a map', () {
      final error = DioException(
        requestOptions: requestOptions,
        response: Response(
          requestOptions: requestOptions,
          statusCode: 400,
          data: {
            'message': 'Insufficient balance',
            'data': 'none',
            'code': 'INSUFFICIENT_FUNDS',
          },
        ),
      );

      final exception = DioExceptionManager.toApiException(error);

      expect(exception.balance, isNull);
      expect(exception.message, 'Insufficient balance');
    });

    test('returns a null balance when the balance key is missing', () {
      final error = DioException(
        requestOptions: requestOptions,
        response: Response(
          requestOptions: requestOptions,
          statusCode: 400,
          data: {
            'message': 'Insufficient balance',
            'data': {'accountId': 'acc_1'},
            'code': 'INSUFFICIENT_FUNDS',
          },
        ),
      );

      final exception = DioExceptionManager.toApiException(error);

      expect(exception.balance, isNull);
    });

    test('returns a null balance when the balance is not numeric', () {
      final error = DioException(
        requestOptions: requestOptions,
        response: Response(
          requestOptions: requestOptions,
          statusCode: 400,
          data: {
            'message': 'Insufficient balance',
            'data': {'balance': '265813.5'},
            'code': 'INSUFFICIENT_FUNDS',
          },
        ),
      );

      final exception = DioExceptionManager.toApiException(error);

      expect(exception.balance, isNull);
      expect(exception.message, 'Insufficient balance');
    });

    test('returns a null balance and code for a non-map body', () {
      final error = DioException(
        requestOptions: requestOptions,
        message: 'Request failed',
        response: Response(
          requestOptions: requestOptions,
          statusCode: 502,
          data: 'Bad Gateway',
        ),
      );

      final exception = DioExceptionManager.toApiException(error);

      expect(exception.message, 'Request failed');
      expect(exception.code, isNull);
      expect(exception.balance, isNull);
      expect(exception.statusCode, 502);
    });

    test('maps a connection timeout to the retry message with no code', () {
      final error = DioException(
        requestOptions: requestOptions,
        type: DioExceptionType.connectionTimeout,
      );

      final exception = DioExceptionManager.toApiException(error);

      expect(
        exception.message,
        'Connection timed out. Please check your network and try again.',
      );
      expect(exception.code, isNull);
      expect(exception.balance, isNull);
      expect(exception.statusCode, isNull);
    });

    test('maps a receive timeout to the retry message with no code', () {
      final error = DioException(
        requestOptions: requestOptions,
        type: DioExceptionType.receiveTimeout,
      );

      final exception = DioExceptionManager.toApiException(error);

      expect(
        exception.message,
        'Connection timed out. Please check your network and try again.',
      );
      expect(exception.code, isNull);
      expect(exception.balance, isNull);
    });

    test('maps a handshake failure to the MITM message with no code', () {
      final error = DioException(
        requestOptions: requestOptions,
        error: const HandshakeException('bad cert'),
      );

      final exception = DioExceptionManager.toApiException(error);

      expect(
        exception.message,
        'Secure connection failed. MITM proxy or untrusted network detected.',
      );
      expect(exception.code, isNull);
      expect(exception.balance, isNull);
      expect(exception.statusCode, isNull);
    });

    test('leaves the status code null when there is no response', () {
      final error = DioException(
        requestOptions: requestOptions,
        message: 'Request failed',
      );

      final exception = DioExceptionManager.toApiException(error);

      expect(exception.statusCode, isNull);
      expect(exception.message, 'Request failed');
    });
  });
}
