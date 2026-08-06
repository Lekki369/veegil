import 'package:flutter_test/flutter_test.dart';
import 'package:veegil/core/models/pagination/paginated_response.dart';

void main() {
  group('PaginatedResponse', () {
    test('creates empty response', () {
      final response = PaginatedResponse<String>.empty();

      expect(response.records, isEmpty);
      expect(response.total, 0);
      expect(response.pageSize, 50);
      expect(response.currentPage, 1);
      expect(response.totalPages, 0);
      expect(response.hasNextPage, false);
    });

    test('parses Veegil API format correctly', () {
      final json = {
        'data': [
          {'id': '1', 'name': 'Item 1'},
          {'id': '2', 'name': 'Item 2'},
        ],
        'meta': {
          'limit': 10,
          'offset': 0,
          'total': 25,
          'hasMore': true,
        },
      };

      final response = PaginatedResponse.fromVeegil(
        json,
        (item) => item['name'] as String,
      );

      expect(response.records, ['Item 1', 'Item 2']);
      expect(response.total, 25);
      expect(response.pageSize, 10);
      expect(response.currentPage, 1);
      expect(response.totalPages, 3);
      expect(response.hasNextPage, true);
    });

    test('calculates current page from offset', () {
      final json = {
        'data': [],
        'meta': {
          'limit': 10,
          'offset': 20,
          'total': 100,
          'hasMore': true,
        },
      };

      final response = PaginatedResponse<String>.fromVeegil(
        json,
        (item) => item['name'] as String,
      );

      expect(response.currentPage, 3);
    });

    test('handles missing meta gracefully', () {
      final json = {
        'data': [
          {'id': '1'},
        ],
      };

      final response = PaginatedResponse<String>.fromVeegil(
        json,
        (item) => item['id'] as String,
      );

      expect(response.records, ['1']);
      expect(response.total, 0);
      expect(response.pageSize, 50);
      expect(response.hasNextPage, false);
    });

    test('handles null input', () {
      final response = PaginatedResponse<String>.fromVeegil(
        null,
        (item) => item['name'] as String,
      );

      expect(response.records, isEmpty);
      expect(response.total, 0);
    });

    test('filters out non-map entries in data array', () {
      final json = {
        'data': [
          {'id': '1', 'name': 'Valid'},
          'invalid',
          42,
          {'id': '2', 'name': 'Also valid'},
        ],
        'meta': {'limit': 10, 'offset': 0, 'total': 2},
      };

      final response = PaginatedResponse.fromVeegil(
        json,
        (item) => item['name'] as String,
      );

      expect(response.records, ['Valid', 'Also valid']);
    });

    test('calculates total pages correctly', () {
      final json = {
        'data': [],
        'meta': {'limit': 10, 'offset': 0, 'total': 25},
      };

      final response = PaginatedResponse<int>.fromVeegil(
        json,
        (item) => 0,
      );

      expect(response.totalPages, 3);
    });

    test('handles last page correctly', () {
      final json = {
        'data': [],
        'meta': {
          'limit': 10,
          'offset': 20,
          'total': 25,
          'hasMore': false,
        },
      };

      final response = PaginatedResponse<int>.fromVeegil(
        json,
        (item) => 0,
      );

      expect(response.currentPage, 3);
      expect(response.hasNextPage, false);
    });
  });
}
