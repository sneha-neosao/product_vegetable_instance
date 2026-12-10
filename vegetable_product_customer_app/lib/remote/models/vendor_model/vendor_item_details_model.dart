import 'vendor_list_model.dart' show ProductTagModel;

class VendorItemDetailsResponse {
  final int? status;
  final String? message;
  final VendorItemDetailsData? data;

  VendorItemDetailsResponse({
    this.status,
    this.message,
    this.data,
  });

  factory VendorItemDetailsResponse.fromJson(Map<String, dynamic> json) {
    return VendorItemDetailsResponse(
      status: json['status'] as int?,
      message: json['message'] as String?,
      data: json['data'] != null
          ? VendorItemDetailsData.fromJson(json['data'] as Map<String, dynamic>)
          : null,
    );
  }
}

class VendorItemDetailsData {
  final int? id;
  final String? uuId;
  final String? code;
  final String? itemName;
  final double? salePrice;
  final double? packingCharges;
  final int? maxOrderQuantity;
  final String? cuisineType;
  final String? description;
  final int? preparationTime;
  final int? defaultDeliveryMinutes;
  final int? totalDeliveryTime;
  final bool? itemStatus;
  final bool? isApproved;
  final bool? isActive;
  final String? createdAt;
  final String? primaryImage;
  final VendorBriefModel? vendor;
  final CategoryBriefModel? menuCategory;
  final double? avgRating;
  final int? totalReviews;
  final int? cartQuantity;
  final bool? isCustomize;
  final List<CustomizedCategoryModel>? customizedCategories;
  final List<VendorImageModel>? images;
  final dynamic tags;
  final List<ProductTagModel>? productTags;

  VendorItemDetailsData({
    this.id,
    this.uuId,
    this.code,
    this.itemName,
    this.salePrice,
    this.packingCharges,
    this.maxOrderQuantity,
    this.cuisineType,
    this.description,
    this.preparationTime,
    this.defaultDeliveryMinutes,
    this.totalDeliveryTime,
    this.itemStatus,
    this.isApproved,
    this.isActive,
    this.createdAt,
    this.primaryImage,
    this.vendor,
    this.menuCategory,
    this.avgRating,
    this.totalReviews,
    this.cartQuantity,
    this.isCustomize,
    this.customizedCategories,
    this.images,
    this.tags,
    this.productTags,
  });

  factory VendorItemDetailsData.fromJson(Map<String, dynamic> json) {
    return VendorItemDetailsData(
      id: json['id'] as int?,
      uuId: json['uu_id'] as String?,
      code: json['code'] as String?,
      itemName: json['item_name'] as String?,
      salePrice: (json['sale_price'] as num?)?.toDouble(),
      packingCharges: (json['packing_charges'] as num?)?.toDouble(),
      maxOrderQuantity: json['max_order_quantity'] as int?,
      cuisineType: json['cuisine_type'] as String?,
      description: json['description'] as String?,
      preparationTime: json['preparation_time'] as int?,
      defaultDeliveryMinutes: json['default_delivery_minutes'] as int?,
      totalDeliveryTime: json['total_delivery_time'] as int?,
      itemStatus: json['item_status'] as bool?,
      isApproved: json['is_approved'] as bool?,
      isActive: json['is_active'] as bool?,
      createdAt: json['created_at'] as String?,
      primaryImage: json['primary_image'] as String?,
      avgRating: _parseRating(json['avg_rating'], json),
      totalReviews: _parseTotalReviews(json['total_reviews'], json),
      cartQuantity: json['cart_quantity'] as int?,
      isCustomize: json['is_customize'] == true ||
          json['is_customizable'] == true ||
          json['is_customize']?.toString().toLowerCase() == 'true' ||
          json['is_customizable']?.toString().toLowerCase() == 'true',
      customizedCategories: json['customized_categories'] != null
          ? (json['customized_categories'] as List)
          .map((e) => CustomizedCategoryModel.fromJson(e as Map<String, dynamic>))
          .toList()
          : [],
      vendor: json['vendor'] != null
          ? VendorBriefModel.fromJson(json['vendor'] as Map<String, dynamic>)
          : null,
      menuCategory: json['menu_category'] != null
          ? CategoryBriefModel.fromJson(json['menu_category'] as Map<String, dynamic>)
          : null,
      images: json['images'] != null
          ? (json['images'] as List)
              .map((e) => e is Map<String, dynamic>
                  ? VendorImageModel.fromJson(e)
                  : VendorImageModel(itemImage: e.toString()))
              .toList()
          : (json['item_images'] != null
              ? (json['item_images'] as List)
                  .map((e) => e is Map<String, dynamic>
                      ? VendorImageModel.fromJson(e)
                      : VendorImageModel(itemImage: e.toString()))
                  .toList()
              : []),
      tags: json['tags'],
      productTags: json['product_tags'] != null && json['product_tags'] is List
          ? (json['product_tags'] as List)
              .map((e) => ProductTagModel.fromJson(e as Map<String, dynamic>))
              .toList()
          : [],
    );
  }
}

double? _parseRating(dynamic rawRating, [Map<String, dynamic>? json]) {
  if (rawRating != null) {
    if (rawRating is num) return rawRating.toDouble();
    if (rawRating is String && rawRating.isNotEmpty) {
      final parsed = double.tryParse(rawRating);
      if (parsed != null) return parsed;
    }
    if (rawRating is Map) {
      final nested = rawRating['avg_rating'] ?? rawRating['rating'] ?? rawRating['avgRating'];
      if (nested is num) return nested.toDouble();
      if (nested is String) {
        final parsed = double.tryParse(nested);
        if (parsed != null) return parsed;
      }
    }
  }
  if (json != null) {
    final alt = json['rating'] ?? json['avgRating'] ?? json['item_rating'];
    if (alt != null && alt != rawRating) {
      return _parseRating(alt);
    }
  }
  return null;
}

int? _parseTotalReviews(dynamic rawReviews, [Map<String, dynamic>? json]) {
  if (rawReviews != null) {
    if (rawReviews is int) return rawReviews;
    if (rawReviews is num) return rawReviews.toInt();
    if (rawReviews is String && rawReviews.isNotEmpty) {
      final parsed = int.tryParse(rawReviews);
      if (parsed != null) return parsed;
      final d = double.tryParse(rawReviews);
      if (d != null) return d.toInt();
    }
  }
  if (json != null) {
    final alt = json['totalReviews'] ??
        json['total_reviews'] ??
        json['total_ratings_count'] ??
        json['rating_count'] ??
        json['reviews_count'];
    if (alt != null && alt != rawReviews) {
      return _parseTotalReviews(alt);
    }
    if (json['rating'] is Map) {
      final m = json['rating'] as Map;
      return _parseTotalReviews(m['total_reviews'] ?? m['total_ratings_count'] ?? m['count']);
    }
  }
  return null;
}

class VendorBriefModel {
  final int? id;
  final String? uuId;
  final String? entityName;
  final String? entityImage;
  final bool? adminIsServiceable;
  final bool? autoIsServiceable;
  final bool? isPopular;
  final String? foodType;
  final bool? isDeliverable;
  final double? distanceKm;
  final double? lat;
  final double? lng;
  final double? avgRating;
  final int? totalReviews;

  VendorBriefModel({
    this.id,
    this.uuId,
    this.entityName,
    this.entityImage,
    this.adminIsServiceable,
    this.autoIsServiceable,
    this.isPopular,
    this.foodType,
    this.isDeliverable,
    this.distanceKm,
    this.lat,
    this.lng,
    this.avgRating,
    this.totalReviews,
  });

  bool get isServiceable => adminIsServiceable == true;

  factory VendorBriefModel.fromJson(Map<String, dynamic> json) {
    return VendorBriefModel(
      id: json['id'] as int?,
      uuId: json['uu_id'] as String?,
      entityName: json['entity_name'] as String?,
      entityImage: json['entity_image'] as String?,
      adminIsServiceable: json['admin_is_serviceable'] as bool?,
      autoIsServiceable: json['auto_is_serviceable'] as bool?,
      isPopular: json['is_popular'] as bool?,
      foodType: json['food_type'] as String?,
      isDeliverable: json['is_deliverable'] as bool?,
      distanceKm: (json['distance_km'] as num?)?.toDouble(),
      lat: (json['lat'] as num?)?.toDouble(),
      lng: (json['lng'] as num?)?.toDouble(),
      avgRating: _parseRating(json['avg_rating'], json),
      totalReviews: _parseTotalReviews(json['total_reviews'], json),
    );
  }
}

class CategoryBriefModel {
  final int? id;
  final String? menuCategoryName;
  final bool? isAvailable;
  final int? priority;

  CategoryBriefModel({
    this.id,
    this.menuCategoryName,
    this.isAvailable,
    this.priority,
  });

  factory CategoryBriefModel.fromJson(Map<String, dynamic> json) {
    return CategoryBriefModel(
      id: json['id'] as int?,
      menuCategoryName: json['menu_category_name'] as String?,
      isAvailable: json['is_available'] as bool?,
      priority: json['priority'] as int?,
    );
  }
}

class VendorImageModel {
  final int? id;
  final String? itemImage;
  final bool? isPrimary;
  final bool? isActive;

  VendorImageModel({
    this.id,
    this.itemImage,
    this.isPrimary,
    this.isActive,
  });

  factory VendorImageModel.fromJson(Map<String, dynamic> json) {
    return VendorImageModel(
      id: json['id'] as int?,
      itemImage: (json['item_image'] ?? json['image'] ?? json['itemImage'] ?? json['url']) as String?,
      isPrimary: json['is_primary'] as bool?,
      isActive: json['is_active'] as bool?,
    );
  }
}

class CustomizedCategoryModel {
  final int? id;
  final String? uuId;
  final String? categoryTitle;
  final String? categoryType;
  final bool? isEnabled;
  final bool? isSelected;
  final bool? selected;
  final List<LineEntryModel>? lineEntries;

  CustomizedCategoryModel({
    this.id,
    this.uuId,
    this.categoryTitle,
    this.categoryType,
    this.isEnabled,
    this.isSelected,
    this.selected,
    this.lineEntries,
  });

  factory CustomizedCategoryModel.fromJson(Map<String, dynamic> json) {
    final bool isSel = json['is_selected'] == true || json['isSelected'] == true;
    final bool sel = json['selected'] == true || isSel;
    return CustomizedCategoryModel(
      id: json['id'] as int?,
      uuId: json['uu_id'] as String?,
      categoryTitle: json['category_title'] as String?,
      categoryType: json['category_type'] as String?,
      isEnabled: json['is_enabled'] as bool?,
      isSelected: isSel,
      selected: sel,
      lineEntries: json['line_entries'] != null
          ? (json['line_entries'] as List)
          .map((e) => LineEntryModel.fromJson(e as Map<String, dynamic>))
          .toList()
          : [],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'uu_id': uuId,
      'category_title': categoryTitle,
      'category_type': categoryType,
      'is_enabled': isEnabled,
      'is_selected': isSelected,
      'selected': selected,
      'line_entries': lineEntries?.map((e) => e.toJson()).toList(),
    };
  }
}

class LineEntryModel {
  final int? id;
  final String? uuId;
  final String? subCategoryTitle;
  final double? price;
  final bool? isEnabled;
  final bool? isSelected;
  final bool? selected;

  LineEntryModel({
    this.id,
    this.uuId,
    this.subCategoryTitle,
    this.price,
    this.isEnabled,
    this.isSelected,
    this.selected,
  });

  factory LineEntryModel.fromJson(Map<String, dynamic> json) {
    final bool isSel = json['is_selected'] == true || json['isSelected'] == true;
    final bool sel = json['selected'] == true || isSel;
    return LineEntryModel(
      id: json['id'] as int?,
      uuId: json['uu_id'] as String?,
      subCategoryTitle: json['sub_category_title'] as String?,
      price: (json['price'] as num?)?.toDouble(),
      isEnabled: json['is_enabled'] as bool?,
      isSelected: isSel,
      selected: sel,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'uu_id': uuId,
      'sub_category_title': subCategoryTitle,
      'price': price,
      'is_enabled': isEnabled,
      'is_selected': isSelected,
      'selected': selected,
    };
  }
}
