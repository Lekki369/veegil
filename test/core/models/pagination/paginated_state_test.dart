import 'package:flutter_test/flutter_test.dart';
import 'package:veegil/core/models/pagination/paginated_state.dart';

void main() {
  group('PaginatedState', () {
    test('defaults hasMore and isFetchingMore to false', () {
      const state = PaginatedState<int>(items: [1, 2]);

      expect(state.items, [1, 2]);
      expect(state.hasMore, false);
      expect(state.isFetchingMore, false);
    });

    test('copyWith replaces only the named field', () {
      const state = PaginatedState<int>(items: [1], hasMore: true);

      final updated = state.copyWith(isFetchingMore: true);

      expect(updated.items, [1]);
      expect(updated.hasMore, true);
      expect(updated.isFetchingMore, true);
    });

    test('copyWith can clear a flag', () {
      const state = PaginatedState<int>(items: [], hasMore: true);

      expect(state.copyWith(hasMore: false).hasMore, false);
    });

    test('copyWith without arguments preserves every field', () {
      const state = PaginatedState<int>(
        items: [1, 2],
        hasMore: true,
        isFetchingMore: true,
      );

      final copy = state.copyWith();

      expect(copy.items, state.items);
      expect(copy.hasMore, state.hasMore);
      expect(copy.isFetchingMore, state.isFetchingMore);
    });

    test('copyWith replaces the item list wholesale', () {
      const state = PaginatedState<int>(items: [1]);

      expect(state.copyWith(items: [2, 3]).items, [2, 3]);
    });
  });
}
