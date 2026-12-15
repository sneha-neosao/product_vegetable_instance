class SliderListResponse {
  final int? status;
  final String? message;
  final List<SliderModel> data;
  final SliderPagination? pagination;

  const SliderListResponse({
    this.status,
    this.message,
    this.data = const [],
    this.pagination,
  });

  factory SliderListResponse.fromJson(Map<String, dynamic> json) {
    final rawData = json['data'];
    return SliderListResponse(
      status: (json['status'] as num?)?.toInt(),
      message: json['message'] as String?,
      data: rawData is List
          ? rawData
                .whereType<Map<String, dynamic>>()
                .map(SliderModel.fromJson)
                .where((slider) => slider.isActive)
                .toList()
          : const [],
      pagination: json['pagination'] is Map<String, dynamic>
          ? SliderPagination.fromJson(
              json['pagination'] as Map<String, dynamic>,
            )
          : null,
    );
  }
}

class SliderModel {
  final int? id;
  final String? mobileImage;
  final String? tabImage;
  final String? webImage;
  final String? caption;
  final bool isActive;
  final String? createdAt;

  const SliderModel({
    this.id,
    this.mobileImage,
    this.tabImage,
    this.webImage,
    this.caption,
    this.isActive = false,
    this.createdAt,
  });

  factory SliderModel.fromJson(Map<String, dynamic> json) {
    return SliderModel(
      id: (json['id'] as num?)?.toInt(),
      mobileImage: json['mobile_image'] as String?,
      tabImage: json['tab_image'] as String?,
      webImage: json['web_image'] as String?,
      caption: json['caption'] as String?,
      isActive: json['is_active'] == true,
      createdAt: json['created_at'] as String?,
    );
  }
}

class SliderPagination {
  final int? total;
  final int? perPage;
  final int? currentPage;
  final int? totalPages;

  const SliderPagination({
    this.total,
    this.perPage,
    this.currentPage,
    this.totalPages,
  });

  factory SliderPagination.fromJson(Map<String, dynamic> json) {
    return SliderPagination(
      total: (json['total'] as num?)?.toInt(),
      perPage: (json['per_page'] as num?)?.toInt(),
      currentPage: (json['current_page'] as num?)?.toInt(),
      totalPages: (json['total_pages'] as num?)?.toInt(),
    );
  }
}
