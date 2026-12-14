import 'homePage_model.dart';

class HomeTagProductsResponse {
  final int status;
  final String message;
  final HomeTagProductsData? data;

  const HomeTagProductsResponse({
    required this.status,
    required this.message,
    this.data,
  });

  factory HomeTagProductsResponse.fromJson(Map<String, dynamic> json) {
    return HomeTagProductsResponse(
      status: json['status'] is int
          ? json['status'] as int
          : int.tryParse(json['status']?.toString() ?? '0') ?? 0,
      message: json['message']?.toString() ?? '',
      data: json['data'] is Map<String, dynamic>
          ? HomeTagProductsData.fromJson(json['data'] as Map<String, dynamic>)
          : null,
    );
  }
}

class HomeTagProductsData {
  final List<HomeTagSection> tags;

  const HomeTagProductsData({required this.tags});

  factory HomeTagProductsData.fromJson(Map<String, dynamic> json) {
    final tagsJson = json['tags'];
    return HomeTagProductsData(
      tags: tagsJson is List
          ? tagsJson
              .whereType<Map<String, dynamic>>()
              .map(HomeTagSection.fromJson)
              .toList()
          : const [],
    );
  }
}

class HomeTagSection {
  final int? id;
  final String? uuId;
  final String? tagName;
  final String? slug;
  final String? colorCode;
  final int? homeOrder;
  final int totalProducts;
  final bool hasMore;
  final List<ProductModel> products;

  const HomeTagSection({
    this.id,
    this.uuId,
    this.tagName,
    this.slug,
    this.colorCode,
    this.homeOrder,
    required this.totalProducts,
    required this.hasMore,
    required this.products,
  });

  factory HomeTagSection.fromJson(Map<String, dynamic> json) {
    final productsJson = json['products'];
    return HomeTagSection(
      id: json['id'] is int
          ? json['id'] as int
          : int.tryParse(json['id']?.toString() ?? ''),
      uuId: json['uu_id']?.toString(),
      tagName: json['tag_name']?.toString(),
      slug: json['slug']?.toString(),
      colorCode: json['color_code']?.toString(),
      homeOrder: json['home_order'] is int
          ? json['home_order'] as int
          : int.tryParse(json['home_order']?.toString() ?? ''),
      totalProducts: json['total_products'] is int
          ? json['total_products'] as int
          : int.tryParse(json['total_products']?.toString() ?? '0') ?? 0,
      hasMore: json['has_more'] == true,
      products: productsJson is List
          ? productsJson
              .whereType<Map<String, dynamic>>()
              .map(ProductModel.fromJson)
              .toList()
          : const [],
    );
  }
}
