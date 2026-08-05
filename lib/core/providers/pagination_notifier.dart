import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/pagination/paginated_response.dart';

/// Abstract base class for paginated list notifiers.
///
/// [T] is the domain model type exposed to the UI.
/// [R] is the raw record type returned by the API (often the same as [T]).
abstract class PaginationNotifier<T, R> extends AutoDisposeAsyncNotifier<List<T>> {
  int _currentPage = 1;
  bool _hasMore = true;
  bool _isFetchingMore = false;

  @override
  Future<List<T>> build() async {
    _currentPage = 1;
    _hasMore = true;
    final page = await fetchPage(_currentPage);
    _hasMore = page.hasNextPage;
    return page.records.map(mapItem).toList();
  }

  /// Subclasses implement this to fetch a specific page from their API.
  Future<PaginatedResponse<R>> fetchPage(int page);

  /// Maps a raw record [R] into the domain model [T].
  T mapItem(R item);

  /// Call from the UI when the user scrolls to the bottom.
  Future<void> fetchNextPage() async {
    if (!_hasMore || _isFetchingMore) return;
    _isFetchingMore = true;

    try {
      _currentPage++;
      final page = await fetchPage(_currentPage);
      _hasMore = page.hasNextPage;

      final currentItems = state.valueOrNull ?? [];
      final newItems = page.records.map(mapItem).toList();
      state = AsyncData([...currentItems, ...newItems]);
    } catch (e, st) {
      _currentPage--; // rollback so the user can retry
      state = AsyncError(e, st);
    } finally {
      _isFetchingMore = false;
    }
  }

  bool get hasMore => _hasMore;
  bool get isFetchingMore => _isFetchingMore;
}
