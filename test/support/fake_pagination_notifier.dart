import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:veegil/core/models/pagination/paginated_response.dart';
import 'package:veegil/core/models/pagination/paginated_state.dart';
import 'package:veegil/core/providers/pagination_notifier.dart';

final fakePagesProvider = Provider<List<PaginatedResponse<int>>>(
  (ref) => const [],
);

final fakePageErrorProvider = Provider<Object?>((ref) => null);

final fakePaginationProvider =
    AsyncNotifierProvider.autoDispose<FakePaginationNotifier, PaginatedState<int>>(
  FakePaginationNotifier.new,
);

class FakePaginationNotifier extends PaginationNotifier<int, int> {
  final List<int> requestedPages = [];

  @override
  Future<PaginatedResponse<int>> fetchPage(int page) async {
    requestedPages.add(page);

    final error = ref.read(fakePageErrorProvider);
    if (error != null && page > 1) throw error;

    final pages = ref.read(fakePagesProvider);
    if (page > pages.length) return PaginatedResponse<int>.empty();

    return pages[page - 1];
  }

  @override
  int mapItem(int item) => item;
}
