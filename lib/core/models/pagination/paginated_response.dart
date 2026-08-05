/// A generic paginated response that wraps a page of records
/// with metadata about the total result set.
class PaginatedResponse<T> {
  final List<T> records;
  final int total;
  final int pageSize;
  final int currentPage;
  final int totalPages;
  final bool hasNextPage;

  const PaginatedResponse({
    required this.records,
    required this.total,
    required this.pageSize,
    required this.currentPage,
    required this.totalPages,
    required this.hasNextPage,
  });

  /// Creates an empty response with no records.
  factory PaginatedResponse.empty() {
    return PaginatedResponse<T>(
      records: const [],
      total: 0,
      pageSize: 50,
      currentPage: 1,
      totalPages: 0,
      hasNextPage: false,
    );
  }

  /// Parses the Veegil API paginated response format.
  factory PaginatedResponse.fromVeegil(
    Map<String, dynamic>? json,
    T Function(Map<String, dynamic>) fromJsonT,
  ) {
    if (json == null) return PaginatedResponse<T>.empty();

    final data = json['data'] as List<dynamic>? ?? const [];
    final meta = json['meta'] as Map<String, dynamic>? ?? {};

    final limit = (meta['limit'] as num?)?.toInt() ?? 50;
    final offset = (meta['offset'] as num?)?.toInt() ?? 0;
    final total = (meta['total'] as num?)?.toInt() ?? 0;

    return PaginatedResponse<T>(
      records: data.whereType<Map<String, dynamic>>().map(fromJsonT).toList(),
      total: total,
      pageSize: limit,
      currentPage: (offset / limit).floor() + 1,
      totalPages: (total / limit).ceil(),
      hasNextPage: meta['hasMore'] as bool? ?? false,
    );
  }
}
