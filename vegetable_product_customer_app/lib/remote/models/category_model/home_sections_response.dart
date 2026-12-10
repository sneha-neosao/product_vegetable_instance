import 'homePage_model.dart';
import 'mainCategory_model.dart';

class HomeSectionsResponse {
  final int status;
  final String message;
  final List<HomeSectionModel> data;
  final Pagination? pagination;

  HomeSectionsResponse({
    required this.status,
    required this.message,
    required this.data,
    this.pagination,
  });

  factory HomeSectionsResponse.fromJson(Map<String, dynamic> json) {
    return HomeSectionsResponse(
      status: json['status'] ?? 0,
      message: json['message'] ?? '',
      data: json['data'] != null
          ? (json['data'] as List)
              .map((v) => HomeSectionModel.fromJson(v as Map<String, dynamic>))
              .where((s) => s.isActive ?? true)
              .toList()
          : [],
      pagination: json['pagination'] != null
          ? Pagination.fromJson(json['pagination'] as Map<String, dynamic>)
          : null,
    );
  }
}
