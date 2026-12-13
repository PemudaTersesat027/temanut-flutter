class PagedResult<T> {
  const PagedResult({
    required this.items,
    required this.nextCursor,
    required this.hasMore,
  });

  final List<T> items;
  final String? nextCursor;
  final bool hasMore;

  static PagedResult<T> fromEnvelope<T>(
    dynamic data,
    Map<String, dynamic> meta,
    T Function(Map<String, dynamic> json) mapper,
  ) {
    final items = data is List
        ? data
            .whereType<Map>()
            .map((item) => mapper(Map<String, dynamic>.from(item)))
            .toList()
        : <T>[];

    return PagedResult<T>(
      items: items,
      nextCursor: _string(meta['next_cursor']),
      hasMore: _bool(meta['has_more']),
    );
  }

  static String? _string(dynamic value) {
    if (value is String && value.isNotEmpty) return value;
    return null;
  }

  static bool _bool(dynamic value) {
    if (value is bool) return value;
    if (value is num) return value != 0;
    if (value is String) return value == 'true' || value == '1';
    return false;
  }
}
