import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:veegil/core/network/exceptions/api_exception.dart';
import 'package:veegil/features/accounts/repositories/accounts_repository.dart';

import '../../../support/fake_http_client_adapter.dart';

void main() {
  late FakeHttpClientAdapter adapter;
  late AccountsRepository repository;

  setUp(() {
    adapter = FakeHttpClientAdapter();
    final dio = Dio(BaseOptions(baseUrl: 'https://example.test/api/v1'))
      ..httpClientAdapter = adapter;
    repository = AccountsRepository(dio);
  });

  group('AccountsRepository.fetchDirectory', () {
    test('parses the directory list', () async {
      adapter.responseBody = {
        'data': [
          {'phoneNumber': '08011111111', 'created': '2026-01-01T00:00:00.000Z'},
          {'phoneNumber': '08022222222', 'created': '2026-02-01T00:00:00.000Z'},
        ],
      };

      final users = await repository.fetchDirectory();

      expect(users.length, 2);
      expect(users.first.phoneNumber, '08011111111');
      expect(users.last.phoneNumber, '08022222222');
    });

    test('requests the default page window', () async {
      adapter.responseBody = {'data': []};

      await repository.fetchDirectory();

      expect(adapter.lastRequest.path, '/accounts/list');
      expect(adapter.lastRequest.queryParameters, {'limit': 50, 'offset': 0});
    });

    test('forwards an explicit limit and offset', () async {
      adapter.responseBody = {'data': []};

      await repository.fetchDirectory(limit: 10, offset: 20);

      expect(adapter.lastRequest.queryParameters, {'limit': 10, 'offset': 20});
    });

    test('returns an empty list when the directory is empty', () async {
      adapter.responseBody = {'data': []};

      expect(await repository.fetchDirectory(), isEmpty);
    });

    test('throws the mapped message as an ApiException on failure', () async {
      adapter.statusCode = 503;
      adapter.responseBody = {'message': 'Directory unavailable'};

      await expectLater(
        repository.fetchDirectory(),
        throwsA(
          isA<ApiException>()
              .having((e) => e.message, 'message', 'Directory unavailable'),
        ),
      );
    });
  });
}
