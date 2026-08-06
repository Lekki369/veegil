class PaginatedState<T> {
  const PaginatedState({
    required this.items,
    this.hasMore = false,
    this.isFetchingMore = false,
  });

  final List<T> items;
  final bool hasMore;
  final bool isFetchingMore;

  PaginatedState<T> copyWith({
    List<T>? items,
    bool? hasMore,
    bool? isFetchingMore,
  }) {
    return PaginatedState<T>(
      items: items ?? this.items,
      hasMore: hasMore ?? this.hasMore,
      isFetchingMore: isFetchingMore ?? this.isFetchingMore,
    );
  }
}
