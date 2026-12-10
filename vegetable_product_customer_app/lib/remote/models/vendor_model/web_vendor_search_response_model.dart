class WebVendorSearchResponse {
  final int? status;
  final String? message;
  final List<WebVendorData>? data;
  final WebVendorPagination? pagination;

  WebVendorSearchResponse({
    this.status,
    this.message,
    this.data,
    this.pagination,
  });

  factory WebVendorSearchResponse.fromJson(Map<String, dynamic> json) {
    return WebVendorSearchResponse(
      status: json['status'] is int
          ? json['status'] as int
          : (json['status'] != null ? int.tryParse(json['status'].toString()) : null),
      message: json['message'] as String?,
      data: json['data'] != null && json['data'] is List
          ? (json['data'] as List)
              .map((e) => WebVendorData.fromJson(e as Map<String, dynamic>))
              .toList()
          : [],
      pagination: json['pagination'] != null && json['pagination'] is Map
          ? WebVendorPagination.fromJson(json['pagination'] as Map<String, dynamic>)
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'status': status,
      'message': message,
      'data': data?.map((e) => e.toJson()).toList(),
      'pagination': pagination?.toJson(),
    };
  }
}

class WebVendorData {
  final int? id;
  final String? uuId;
  final String? entityName;
  final String? entityImage;
  final String? entityContact;
  final String? city;
  final String? area;
  final String? address;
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
  final List<WebVendorMenuCategory>? menuCategories;

  final double? rating;
  final int? totalRatingsCount;
  final int? totalProductsCount;
  final dynamic tags;
  final String? deliveryTime;
  final bool? isServiceableFlag;
  final List<WebVendorItem>? productList;

  WebVendorData({
    this.id,
    this.uuId,
    this.entityName,
    this.entityImage,
    this.entityContact,
    this.city,
    this.area,
    this.address,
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
    this.menuCategories,
    this.rating,
    this.totalRatingsCount,
    this.totalProductsCount,
    this.tags,
    this.deliveryTime,
    this.isServiceableFlag,
    this.productList,
  });

  bool get isServiceable => isServiceableFlag ?? adminIsServiceable ?? false;

  factory WebVendorData.fromJson(Map<String, dynamic> json) {
    return WebVendorData(
      id: json['id'] is int
          ? json['id'] as int
          : (json['id'] != null ? int.tryParse(json['id'].toString()) : null),
      uuId: json['uu_id'] as String?,
      entityName: json['entity_name'] as String?,
      entityImage: json['entity_image'] as String?,
      entityContact: json['entity_contact'] as String?,
      city: json['city'] as String?,
      area: json['area'] as String?,
      address: json['address'] as String?,
      adminIsServiceable: json['admin_is_serviceable'] as bool?,
      autoIsServiceable: json['auto_is_serviceable'] as bool?,
      isPopular: json['is_popular'] as bool?,
      foodType: json['food_type'] as String?,
      isDeliverable: json['is_deliverable'] as bool?,
      distanceKm: (json['distance_km'] as num?)?.toDouble(),
      lat: (json['lat'] as num?)?.toDouble(),
      lng: (json['lng'] as num?)?.toDouble(),
      avgRating: _parseRating(json['avg_rating'] ?? json['rating'], json),
      totalReviews: _parseTotalReviews(json['total_reviews'] ?? json['total_ratings_count'], json),
      menuCategories: json['menu_categories'] != null && json['menu_categories'] is List
          ? (json['menu_categories'] as List)
              .map((e) => WebVendorMenuCategory.fromJson(e as Map<String, dynamic>))
              .toList()
          : [],
      rating: (json['rating'] as num?)?.toDouble(),
      totalRatingsCount: json['total_ratings_count'] is int
          ? json['total_ratings_count'] as int
          : (json['total_ratings_count'] != null
              ? int.tryParse(json['total_ratings_count'].toString())
              : null),
      totalProductsCount: json['total_products_count'] is int
          ? json['total_products_count'] as int
          : (json['total_products_count'] != null
              ? int.tryParse(json['total_products_count'].toString())
              : null),
      tags: json['tags'],
      deliveryTime: json['delivery_time'] as String?,
      isServiceableFlag: json['is_serviceable'] as bool?,
      productList: json['product_list'] != null && json['product_list'] is List
          ? (json['product_list'] as List)
              .map((e) => WebVendorItem.fromJson(e as Map<String, dynamic>))
              .toList()
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'uu_id': uuId,
      'entity_name': entityName,
      'entity_image': entityImage,
      'entity_contact': entityContact,
      'city': city,
      'area': area,
      'address': address,
      'admin_is_serviceable': adminIsServiceable,
      'auto_is_serviceable': autoIsServiceable,
      'is_popular': isPopular,
      'food_type': foodType,
      'is_deliverable': isDeliverable,
      'distance_km': distanceKm,
      'lat': lat,
      'lng': lng,
      'avg_rating': avgRating,
      'total_reviews': totalReviews,
      'menu_categories': menuCategories?.map((e) => e.toJson()).toList(),
      'rating': rating,
      'total_ratings_count': totalRatingsCount,
      'total_products_count': totalProductsCount,
      'tags': tags,
      'delivery_time': deliveryTime,
      'is_serviceable': isServiceableFlag,
      'product_list': productList?.map((e) => e.toJson()).toList(),
    };
  }
}

class WebVendorMenuCategory {
  final int? id;
  final String? uuId;
  final String? menuCategoryName;
  final bool? isAvailable;
  final int? priority;
  final List<WebVendorItem>? vendorItems;

  WebVendorMenuCategory({
    this.id,
    this.uuId,
    this.menuCategoryName,
    this.isAvailable,
    this.priority,
    this.vendorItems,
  });

  factory WebVendorMenuCategory.fromJson(Map<String, dynamic> json) {
    return WebVendorMenuCategory(
      id: json['id'] is int
          ? json['id'] as int
          : (json['id'] != null ? int.tryParse(json['id'].toString()) : null),
      uuId: json['uu_id'] as String?,
      menuCategoryName: json['menu_category_name'] as String?,
      isAvailable: json['is_available'] as bool?,
      priority: json['priority'] is int
          ? json['priority'] as int
          : (json['priority'] != null ? int.tryParse(json['priority'].toString()) : null),
      vendorItems: json['vendor_items'] != null && json['vendor_items'] is List
          ? (json['vendor_items'] as List)
              .map((e) => WebVendorItem.fromJson(e as Map<String, dynamic>))
              .toList()
          : [],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'uu_id': uuId,
      'menu_category_name': menuCategoryName,
      'is_available': isAvailable,
      'priority': priority,
      'vendor_items': vendorItems?.map((e) => e.toJson()).toList(),
    };
  }
}

class WebVendorItem {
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
  final String? primaryImage;
  final bool? isActive;
  final bool? itemStatus;
  final double? avgRating;
  final int? totalReviews;
  final int? cartQuantity;
  final bool? isCustomize;
  final List<WebVendorCustomizedCategory>? customizedCategories;

  WebVendorItem({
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
    this.primaryImage,
    this.isActive,
    this.itemStatus,
    this.avgRating,
    this.totalReviews,
    this.cartQuantity,
    this.isCustomize,
    this.customizedCategories,
  });

  factory WebVendorItem.fromJson(Map<String, dynamic> json) {
    final rawId = json['id'] ??
        json['product_variant_id'] ??
        json['vendor_item_id'] ??
        json['item_id'];
    return WebVendorItem(
      id: rawId is int
          ? rawId
          : (rawId != null ? int.tryParse(rawId.toString()) : null),
      uuId: json['uu_id'] as String?,
      code: json['code'] as String?,
      itemName: json['item_name'] as String?,
      salePrice: (json['sale_price'] as num?)?.toDouble(),
      packingCharges: (json['packing_charges'] as num?)?.toDouble(),
      maxOrderQuantity: json['max_order_quantity'] is int
          ? json['max_order_quantity'] as int
          : (json['max_order_quantity'] != null
              ? int.tryParse(json['max_order_quantity'].toString())
              : null),
      cuisineType: json['cuisine_type'] as String?,
      description: json['description'] as String?,
      preparationTime: json['preparation_time'] is int
          ? json['preparation_time'] as int
          : (json['preparation_time'] is num
              ? (json['preparation_time'] as num).toInt()
              : (json['preparation_time'] != null
                  ? int.tryParse(json['preparation_time'].toString())
                  : null)),
      defaultDeliveryMinutes: json['default_delivery_minutes'] is int
          ? json['default_delivery_minutes'] as int
          : (json['default_delivery_minutes'] != null
              ? int.tryParse(json['default_delivery_minutes'].toString())
              : null),
      totalDeliveryTime: json['total_delivery_time'] is int
          ? json['total_delivery_time'] as int
          : (json['total_delivery_time'] != null
              ? int.tryParse(json['total_delivery_time'].toString())
              : null),
      primaryImage: json['primary_image'] as String?,
      isActive: json['is_active'] as bool?,
      itemStatus: json['item_status'] as bool?,
      avgRating: _parseRating(json['avg_rating'] ?? json['rating'], json),
      totalReviews: _parseTotalReviews(json['total_reviews'] ?? json['total_ratings_count'], json),
      cartQuantity: json['cart_quantity'] is int
          ? json['cart_quantity'] as int
          : (json['cart_quantity'] != null ? int.tryParse(json['cart_quantity'].toString()) : null),
      isCustomize: json['is_customize'] == true ||
          json['is_customizable'] == true ||
          json['is_customize']?.toString().toLowerCase() == 'true' ||
          json['is_customizable']?.toString().toLowerCase() == 'true',
      customizedCategories: json['customized_categories'] != null &&
              json['customized_categories'] is List
          ? (json['customized_categories'] as List)
              .map((e) => WebVendorCustomizedCategory.fromJson(e as Map<String, dynamic>))
              .toList()
          : [],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'uu_id': uuId,
      'code': code,
      'item_name': itemName,
      'sale_price': salePrice,
      'packing_charges': packingCharges,
      'max_order_quantity': maxOrderQuantity,
      'cuisine_type': cuisineType,
      'description': description,
      'preparation_time': preparationTime,
      'default_delivery_minutes': defaultDeliveryMinutes,
      'total_delivery_time': totalDeliveryTime,
      'primary_image': primaryImage,
      'is_active': isActive,
      'item_status': itemStatus,
      'avg_rating': avgRating,
      'total_reviews': totalReviews,
      'cart_quantity': cartQuantity,
      'is_customize': isCustomize,
      'customized_categories': customizedCategories?.map((e) => e.toJson()).toList(),
    };
  }
}

class WebVendorCustomizedCategory {
  final int? id;
  final String? uuId;
  final String? categoryTitle;
  final String? categoryType;
  final bool? isEnabled;
  final bool? isSelected;
  final bool? selected;
  final List<WebVendorLineEntry>? lineEntries;

  WebVendorCustomizedCategory({
    this.id,
    this.uuId,
    this.categoryTitle,
    this.categoryType,
    this.isEnabled,
    this.isSelected,
    this.selected,
    this.lineEntries,
  });

  factory WebVendorCustomizedCategory.fromJson(Map<String, dynamic> json) {
    final bool isSel = json['is_selected'] == true || json['isSelected'] == true;
    final bool sel = json['selected'] == true || isSel;
    return WebVendorCustomizedCategory(
      id: json['id'] is int
          ? json['id'] as int
          : (json['id'] != null ? int.tryParse(json['id'].toString()) : null),
      uuId: json['uu_id'] as String?,
      categoryTitle: json['category_title'] as String?,
      categoryType: json['category_type'] as String?,
      isEnabled: json['is_enabled'] as bool?,
      isSelected: isSel,
      selected: sel,
      lineEntries: json['line_entries'] != null && json['line_entries'] is List
          ? (json['line_entries'] as List)
              .map((e) => WebVendorLineEntry.fromJson(e as Map<String, dynamic>))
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

class WebVendorLineEntry {
  final int? id;
  final String? uuId;
  final String? subCategoryTitle;
  final double? price;
  final bool? isEnabled;
  final bool? isSelected;
  final bool? selected;

  WebVendorLineEntry({
    this.id,
    this.uuId,
    this.subCategoryTitle,
    this.price,
    this.isEnabled,
    this.isSelected,
    this.selected,
  });

  factory WebVendorLineEntry.fromJson(Map<String, dynamic> json) {
    final bool isSel = json['is_selected'] == true || json['isSelected'] == true;
    final bool sel = json['selected'] == true || isSel;
    return WebVendorLineEntry(
      id: json['id'] is int
          ? json['id'] as int
          : (json['id'] != null ? int.tryParse(json['id'].toString()) : null),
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

class WebVendorPagination {
  final int? total;
  final int? perPage;
  final int? currentPage;
  final int? totalPages;

  WebVendorPagination({
    this.total,
    this.perPage,
    this.currentPage,
    this.totalPages,
  });

  factory WebVendorPagination.fromJson(Map<String, dynamic> json) {
    return WebVendorPagination(
      total: json['total'] is int
          ? json['total'] as int
          : (json['total'] != null ? int.tryParse(json['total'].toString()) : null),
      perPage: json['per_page'] is int
          ? json['per_page'] as int
          : (json['per_page'] != null ? int.tryParse(json['per_page'].toString()) : null),
      currentPage: json['current_page'] is int
          ? json['current_page'] as int
          : (json['current_page'] != null ? int.tryParse(json['current_page'].toString()) : null),
      totalPages: json['total_pages'] is int
          ? json['total_pages'] as int
          : (json['total_pages'] != null ? int.tryParse(json['total_pages'].toString()) : null),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'total': total,
      'per_page': perPage,
      'current_page': currentPage,
      'total_pages': totalPages,
    };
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
