import 'dart:convert';

FoodSearchResponseModel foodSearchResponseModelFromJson(String str) =>
    FoodSearchResponseModel.fromJson(json.decode(str));

String foodSearchResponseModelToJson(FoodSearchResponseModel data) =>
    json.encode(data.toJson());

class FoodSearchResponseModel {
  final int? status;
  final String? message;
  final List<FoodSearchEntity>? data;
  final FoodSearchPagination? pagination;

  FoodSearchResponseModel({
    this.status,
    this.message,
    this.data,
    this.pagination,
  });

  factory FoodSearchResponseModel.fromJson(Map<String, dynamic> json) {
    return FoodSearchResponseModel(
      status: json["status"] as int?,
      message: json["message"] as String?,
      data: json["data"] != null && json["data"] is List
          ? (json["data"] as List)
              .map((e) => FoodSearchEntity.fromJson(e as Map<String, dynamic>))
              .toList()
          : null,
      pagination: json["pagination"] != null && json["pagination"] is Map<String, dynamic>
          ? FoodSearchPagination.fromJson(json["pagination"] as Map<String, dynamic>)
          : null,
    );
  }

  Map<String, dynamic> toJson() => {
        "status": status,
        "message": message,
        "data": data?.map((e) => e.toJson()).toList(),
        "pagination": pagination?.toJson(),
      };
}

class FoodSearchEntity {
  final int? id;
  final String? uuId;
  final String? entityName;
  final String? entityImage;
  final num? rating;
  final int? totalRatingsCount;
  final int? totalProductsCount;
  final dynamic tags;
  final String? foodType;
  final String? address;
  final String? area;
  final String? city;
  final double? lat;
  final double? lng;
  final double? distanceKm;
  final String? deliveryTime;
  final bool? isPopular;
  final bool? isServiceable;
  final List<FoodSearchProduct>? productList;

  FoodSearchEntity({
    this.id,
    this.uuId,
    this.entityName,
    this.entityImage,
    this.rating,
    this.totalRatingsCount,
    this.totalProductsCount,
    this.tags,
    this.foodType,
    this.address,
    this.area,
    this.city,
    this.lat,
    this.lng,
    this.distanceKm,
    this.deliveryTime,
    this.isPopular,
    this.isServiceable,
    this.productList,
  });

  factory FoodSearchEntity.fromJson(Map<String, dynamic> json) {
    return FoodSearchEntity(
      id: json["id"] as int?,
      uuId: json["uu_id"] as String?,
      entityName: json["entity_name"] as String?,
      entityImage: json["entity_image"] as String?,
      rating: json["rating"] as num?,
      totalRatingsCount: json["total_ratings_count"] as int?,
      totalProductsCount: json["total_products_count"] as int?,
      tags: json["tags"],
      foodType: json["food_type"] as String?,
      address: json["address"] as String?,
      area: json["area"] as String?,
      city: json["city"] as String?,
      lat: (json["lat"] as num?)?.toDouble(),
      lng: (json["lng"] as num?)?.toDouble(),
      distanceKm: (json["distance_km"] as num?)?.toDouble(),
      deliveryTime: json["delivery_time"] as String?,
      isPopular: json["is_popular"] as bool?,
      isServiceable: json["is_serviceable"] as bool?,
      productList: json["product_list"] != null && json["product_list"] is List
          ? (json["product_list"] as List)
              .map((e) => FoodSearchProduct.fromJson(e as Map<String, dynamic>))
              .toList()
          : null,
    );
  }

  Map<String, dynamic> toJson() => {
        "id": id,
        "uu_id": uuId,
        "entity_name": entityName,
        "entity_image": entityImage,
        "rating": rating,
        "total_ratings_count": totalRatingsCount,
        "total_products_count": totalProductsCount,
        "tags": tags,
        "food_type": foodType,
        "address": address,
        "area": area,
        "city": city,
        "lat": lat,
        "lng": lng,
        "distance_km": distanceKm,
        "delivery_time": deliveryTime,
        "is_popular": isPopular,
        "is_serviceable": isServiceable,
        "product_list": productList?.map((e) => e.toJson()).toList(),
      };
}

class FoodSearchProduct {
  final int? id;
  final String? uuId;
  final String? itemName;
  final num? salePrice;
  final num? packingCharges;
  final String? primaryImage;
  final String? description;
  final int? preparationTime;
  final String? cuisineType;
  final String? menuCategoryName;
  final dynamic tags;
  final List<dynamic>? productTags;
  final bool? isInCart;
  final int? cartQuantity;
  final bool? isCustomizable;

  FoodSearchProduct({
    this.id,
    this.uuId,
    this.itemName,
    this.salePrice,
    this.packingCharges,
    this.primaryImage,
    this.description,
    this.preparationTime,
    this.cuisineType,
    this.menuCategoryName,
    this.tags,
    this.productTags,
    this.isInCart,
    this.cartQuantity,
    this.isCustomizable,
  });

  factory FoodSearchProduct.fromJson(Map<String, dynamic> json) {
    return FoodSearchProduct(
      id: json["id"] as int?,
      uuId: json["uu_id"] as String?,
      itemName: json["item_name"] as String?,
      salePrice: json["sale_price"] as num?,
      packingCharges: json["packing_charges"] as num?,
      primaryImage: json["primary_image"] as String?,
      description: json["description"] as String?,
      preparationTime: json["preparation_time"] as int?,
      cuisineType: json["cuisine_type"] as String?,
      menuCategoryName: json["menu_category_name"] as String?,
      tags: json["tags"],
      productTags: json["product_tags"] as List<dynamic>?,
      isInCart: json["is_in_cart"] as bool?,
      cartQuantity: json["cart_quantity"] as int?,
      isCustomizable: json["is_customizable"] == true ||
          json["is_customize"] == true ||
          json["is_customizable"]?.toString().toLowerCase() == 'true' ||
          json["is_customize"]?.toString().toLowerCase() == 'true',
    );
  }

  Map<String, dynamic> toJson() => {
        "id": id,
        "uu_id": uuId,
        "item_name": itemName,
        "sale_price": salePrice,
        "packing_charges": packingCharges,
        "primary_image": primaryImage,
        "description": description,
        "preparation_time": preparationTime,
        "cuisine_type": cuisineType,
        "menu_category_name": menuCategoryName,
        "tags": tags,
        "product_tags": productTags,
        "is_in_cart": isInCart,
        "cart_quantity": cartQuantity,
        "is_customizable": isCustomizable,
      };
}

class FoodSearchPagination {
  final int? total;
  final int? perPage;
  final int? currentPage;
  final int? totalPages;

  FoodSearchPagination({
    this.total,
    this.perPage,
    this.currentPage,
    this.totalPages,
  });

  factory FoodSearchPagination.fromJson(Map<String, dynamic> json) {
    return FoodSearchPagination(
      total: json["total"] as int?,
      perPage: json["per_page"] as int?,
      currentPage: json["current_page"] as int?,
      totalPages: json["total_pages"] as int?,
    );
  }

  Map<String, dynamic> toJson() => {
        "total": total,
        "per_page": perPage,
        "current_page": currentPage,
        "total_pages": totalPages,
      };
}
