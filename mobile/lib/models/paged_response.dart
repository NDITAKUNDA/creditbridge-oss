class PagedResponse<T> {
  final int page;
  final int pageSize;
  final int totalRecords;
  final int totalPages;
  final List<T> data;

  PagedResponse({
    required this.page,
    required this.pageSize,
    required this.totalRecords,
    required this.totalPages,
    required this.data,
  });

  factory PagedResponse.fromJson(
    Map<String, dynamic> json,
    T Function(Map<String, dynamic>) fromJsonT,
  ) {
    return PagedResponse(
      page: json['Page'] ?? json['page'] ?? 1,
      pageSize: json['PageSize'] ?? json['pageSize'] ?? 10,
      totalRecords: json['TotalRecords'] ?? json['totalRecords'] ?? 0,
      totalPages: json['TotalPages'] ?? json['totalPages'] ?? 0,
      data: (json['Data'] ?? json['data'] ?? [])
          .map<T>((item) => fromJsonT(item as Map<String, dynamic>))
          .toList(),
    );
  }

  bool get hasNextPage => page < totalPages;
}
