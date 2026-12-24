class PaginatedResponse<T> {
  final List<T> items;
  final int currentPage;
  final int lastPage;
  final int total;
  final int perPage;

  PaginatedResponse({
    required this.items,
    required this.currentPage,
    required this.lastPage,
    required this.total,
    required this.perPage,
  });

  bool get hasMore => currentPage < lastPage;

  factory PaginatedResponse.fromJson(
    Map<String, dynamic> root,
    T Function(Map<String, dynamic>) fromItem,
  ) {
    final data = root['data'];
    List<dynamic> rawList = [];
    int currentPage = 1;
    int lastPage = 1;
    int total = 0;
    int perPage = 20;

    if (data is List) {
      rawList = data;
      total = data.length;
    } else if (data is Map<String, dynamic>) {
      if (data['data'] is List) {
        rawList = data['data'] as List;
      } else if (data['items'] is List) {
        rawList = data['items'] as List;
      }
      final meta = data['meta'] is Map<String, dynamic>
          ? data['meta'] as Map<String, dynamic>
          : data;
      currentPage = _toInt(meta['current_page'], 1);
      lastPage = _toInt(meta['last_page'], 1);
      total = _toInt(meta['total'], rawList.length);
      perPage = _toInt(meta['per_page'], 20);
    }

    final items = rawList
        .whereType<Map>()
        .map((e) => fromItem(Map<String, dynamic>.from(e)))
        .toList();

    return PaginatedResponse(
      items: items,
      currentPage: currentPage,
      lastPage: lastPage,
      total: total,
      perPage: perPage,
    );
  }

  static int _toInt(dynamic value, int fallback) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    if (value is String) return int.tryParse(value) ?? fallback;
    return fallback;
  }
}
