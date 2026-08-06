import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/pagination/paginated_response.dart';
import '../models/pagination/paginated_state.dart';

abstract class PaginationNotifier<T, R>
    extends AsyncNotifier<PaginatedState<T>> {
  int _currentPage = 1;

  @override
  Future<PaginatedState<T>> build() async {
    _currentPage = 1;
    final page = await fetchPage(_currentPage);
    return PaginatedState<T>(
      items: page.records.map(mapItem).toList(),
      hasMore: page.hasNextPage,
    );
  }

  Future<PaginatedResponse<R>> fetchPage(int page);

  T mapItem(R item);

  Future<void> fetchNextPage() async {
    final current = state.value;
    if (current == null || !current.hasMore || current.isFetchingMore) return;

    state = AsyncData(current.copyWith(isFetchingMore: true));

    try {
      _currentPage++;
      final page = await fetchPage(_currentPage);

      state = AsyncData(
        PaginatedState<T>(
          items: [...current.items, ...page.records.map(mapItem)],
          hasMore: page.hasNextPage,
        ),
      );
    } catch (e, st) {
      _currentPage--;
      state = AsyncError<PaginatedState<T>>(e, st);
    }
  }
}
