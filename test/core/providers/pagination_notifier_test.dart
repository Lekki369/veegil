import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:veegil/core/models/pagination/paginated_response.dart';

import '../../support/fake_pagination_notifier.dart';

void main() {
  PaginatedResponse<int> page(List<int> records, {required bool hasMore}) {
    return PaginatedResponse<int>(
      records: records,
      total: 100,
      pageSize: records.length,
      currentPage: 1,
      totalPages: 5,
      hasNextPage: hasMore,
    );
  }

  ProviderContainer containerWith({
    required List<PaginatedResponse<int>> pages,
    Object? error,
  }) {
    final container = ProviderContainer(
      overrides: [
        fakePagesProvider.overrideWithValue(pages),
        fakePageErrorProvider.overrideWithValue(error),
      ],
    );
    addTearDown(container.dispose);
    return container;
  }

  group('PaginationNotifier', () {
    test('loads the first page on build', () async {
      final container = containerWith(
        pages: [
          page([1, 2, 3], hasMore: true),
        ],
      );

      final state = await container.read(fakePaginationProvider.future);

      expect(state.items, [1, 2, 3]);
      expect(state.hasMore, true);
      expect(state.isFetchingMore, false);
    });

    test('reports hasMore false when the API says there is no next page', () async {
      final container = containerWith(
        pages: [
          page([1, 2], hasMore: false),
        ],
      );

      final state = await container.read(fakePaginationProvider.future);

      expect(state.hasMore, false);
    });

    test('appends the next page to existing items', () async {
      final container = containerWith(
        pages: [
          page([1, 2], hasMore: true),
          page([3, 4], hasMore: false),
        ],
      );

      await container.read(fakePaginationProvider.future);
      await container.read(fakePaginationProvider.notifier).fetchNextPage();

      final state = container.read(fakePaginationProvider).value!;
      expect(state.items, [1, 2, 3, 4]);
      expect(state.hasMore, false);
    });

    test('clears isFetchingMore once the page arrives', () async {
      final container = containerWith(
        pages: [
          page([1], hasMore: true),
          page([2], hasMore: true),
        ],
      );

      await container.read(fakePaginationProvider.future);
      await container.read(fakePaginationProvider.notifier).fetchNextPage();

      expect(container.read(fakePaginationProvider).value!.isFetchingMore, false);
    });

    test('does not fetch beyond the last page', () async {
      final container = containerWith(
        pages: [
          page([1, 2], hasMore: false),
        ],
      );

      await container.read(fakePaginationProvider.future);
      final notifier = container.read(fakePaginationProvider.notifier);
      await notifier.fetchNextPage();

      expect(notifier.requestedPages, [1]);
      expect(container.read(fakePaginationProvider).value!.items, [1, 2]);
    });

    test('ignores concurrent fetchNextPage calls', () async {
      final container = containerWith(
        pages: [
          page([1], hasMore: true),
          page([2], hasMore: true),
          page([3], hasMore: true),
        ],
      );

      await container.read(fakePaginationProvider.future);
      final notifier = container.read(fakePaginationProvider.notifier);

      await Future.wait([notifier.fetchNextPage(), notifier.fetchNextPage()]);

      expect(notifier.requestedPages, [1, 2]);
      expect(container.read(fakePaginationProvider).value!.items, [1, 2]);
    });

    test('surfaces an error when the next page fails', () async {
      final container = containerWith(
        pages: [
          page([1], hasMore: true),
        ],
        error: 'network down',
      );

      await container.read(fakePaginationProvider.future);
      await container.read(fakePaginationProvider.notifier).fetchNextPage();

      expect(container.read(fakePaginationProvider).hasError, true);
    });

    test('rolls the page counter back so a failed page can be retried', () async {
      final container = containerWith(
        pages: [
          page([1], hasMore: true),
        ],
        error: 'network down',
      );

      await container.read(fakePaginationProvider.future);
      final notifier = container.read(fakePaginationProvider.notifier);
      await notifier.fetchNextPage();

      expect(notifier.requestedPages, [1, 2]);
    });
  });
}
