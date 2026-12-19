import 'dart:convert';

import '../checkout_model/checkout_model.dart';

double? _toDouble(dynamic val) {
  if (val == null) return null;
  if (val is num) return val.toDouble();
  if (val is String && val.isNotEmpty) return double.tryParse(val);
  return null;
}

int? _toInt(dynamic val) {
  if (val == null) return null;
  if (val is int) return val;
  if (val is num) return val.toInt();
  if (val is String && val.isNotEmpty) {
    return int.tryParse(val) ?? double.tryParse(val)?.toInt();
  }
  return null;
}

class CartResponse {
  final int status;
  final String message;
  final CartData? data;

  CartResponse({required this.status, required this.message, this.data});

  factory CartResponse.fromJson(Map<String, dynamic> json) {
    CartData? cartData;
    if (json["data"] != null) {
      if (json["data"] is Map<String, dynamic>) {
        cartData = CartData.fromJson(json["data"] as Map<String, dynamic>);
      } else if (json["data"] is Map) {
        cartData = CartData.fromJson(
          Map<String, dynamic>.from(json["data"] as Map),
        );
      } else if (json["data"] is List) {
        cartData = CartData.fromJson({"items": json["data"]});
      }
    }
    return CartResponse(
      status: json["status"] is int
          ? json["status"]
          : (int.tryParse(json["status"]?.toString() ?? '0') ?? 0),
      message: json["message"]?.toString() ?? "",
      data: cartData,
    );
  }

  Map<String, dynamic> toJson() => {
    "status": status,
    "message": message,
    "data": data?.toJson(),
  };
}

class CartData {
  final int? cartId;
  final int? productVariantId;
  final int? cartItemId;
  final int? quantity;
  final double? price;
  final double? totalPrice;
  final double? totalAmount;
  final double? productsTotal;
  final double? grandTotal;
  final int? totalItems;
  final DeliveryInfo? deliveryInfo;
  final CartItem? item;
  final List<CartItem>? items;

  final String? couponCode;
  final String? couponType;
  final double? discountAmount;
  final double? discountedTotal;
  final int? walletPointsUsed;
  final double? walletDiscountAmount;
  final int? appliedWalletPoints;

  final double? mrpTotal;
  final double? productDiscount;
  final double? taxAmount;
  final double? packingCharge;
  final double? platformCharges;

  final String? autoAssignMode;
  final WalletSettings? walletSettings;

  CartData({
    this.cartId,
    this.productVariantId,
    this.cartItemId,
    this.quantity,
    this.price,
    this.totalPrice,
    this.totalAmount,
    this.productsTotal,
    this.grandTotal,
    this.totalItems,
    this.deliveryInfo,
    this.item,
    this.items,
    this.couponCode,
    this.couponType,
    this.discountAmount,
    this.discountedTotal,
    this.walletPointsUsed,
    this.walletDiscountAmount,
    this.appliedWalletPoints,
    this.mrpTotal,
    this.productDiscount,
    this.taxAmount,
    this.packingCharge,
    this.platformCharges,
    this.autoAssignMode,
    this.walletSettings,
  });

  factory CartData.fromJson(Map<String, dynamic> json) {
    var itemsList =
        json["items"] ??
        json["cart_items"] ??
        json["products"] ??
        json["vendor_items"] ??
        json["food_items"] ??
        json["cart"] ??
        json["cart_list"];

    List<CartItem>? parsedItems;
    if (itemsList != null && itemsList is List) {
      parsedItems = [];
      for (final x in itemsList) {
        if (x is Map<String, dynamic>) {
          parsedItems.add(CartItem.fromJson(x));
        } else if (x is Map) {
          parsedItems.add(CartItem.fromJson(Map<String, dynamic>.from(x)));
        }
      }
    }

    if (parsedItems == null || parsedItems.isEmpty) {
      final single = json["item"] ?? json["vendor_item"] ?? json["cart_item"];
      if (single != null && single is Map<String, dynamic>) {
        parsedItems = [CartItem.fromJson(single)];
      } else if (single != null && single is Map) {
        parsedItems = [CartItem.fromJson(Map<String, dynamic>.from(single))];
      }
    }

    final parsedTotalItems =
        _toInt(json["total_items"]) ??
        (parsedItems != null && parsedItems.isNotEmpty
            ? parsedItems.fold<int>(0, (sum, it) => sum + it.quantity)
            : null);

    final parsedGrandTotal =
        _toDouble(
          json["grand_total"] ??
              json["total_amount"] ??
              json["total_price"] ??
              json["products_total"],
        ) ??
        (parsedItems != null && parsedItems.isNotEmpty
            ? parsedItems.fold<double>(0.0, (sum, it) => sum + it.totalPrice)
            : null);

    return CartData(
      cartId: _toInt(json["cart_id"]),
      productVariantId: _toInt(
        json["product_variant_id"] ?? json["vendor_item_id"],
      ),
      cartItemId: _toInt(json["cart_item_id"] ?? json["id"]),
      quantity: _toInt(
        json["quantity"] ?? json["qty"] ?? json["cart_quantity"],
      ),
      price: _toDouble(json["price"] ?? json["sale_price"]),
      totalPrice: _toDouble(json["total_price"]),
      totalAmount: _toDouble(json["total_amount"]),
      productsTotal: _toDouble(json["products_total"]),
      grandTotal: parsedGrandTotal,
      totalItems: parsedTotalItems,
      deliveryInfo:
          json["delivery_info"] != null && json["delivery_info"] is Map
          ? DeliveryInfo.fromJson(
              Map<String, dynamic>.from(json["delivery_info"] as Map),
            )
          : null,
      item: json["item"] != null && json["item"] is Map
          ? CartItem.fromJson(Map<String, dynamic>.from(json["item"] as Map))
          : null,
      items: parsedItems,
      couponCode:
          json["coupon_code"]?.toString() ??
          json["applied_coupon"]?["coupon_code"]?.toString() ??
          json["coupon"]?["coupon_code"]?.toString() ??
          json["applied_coupon_code"]?.toString(),
      couponType:
          json["coupon_type"]?.toString() ??
          json["applied_coupon"]?["coupon_type"]?.toString() ??
          json["coupon"]?["coupon_type"]?.toString(),
      discountAmount: _toDouble(
        json["discount_amount"] ??
            json["coupon_discount"] ??
            json["applied_coupon"]?["discount_amount"],
      ),
      discountedTotal: _toDouble(
        json["discounted_total"] ?? json["applied_coupon"]?["discounted_total"],
      ),
      walletPointsUsed: _toInt(
        json["wallet_points_used"] ??
            json["applied_wallet_points"] ??
            json["wallet_points"] ??
            json["points_used"],
      ),
      walletDiscountAmount: _toDouble(
        json["wallet_discount_amount"] ?? json["wallet_discount"],
      ),
      appliedWalletPoints: _toInt(json["applied_wallet_points"]),
      mrpTotal: _toDouble(json["mrp_total"] ?? json["total_mrp"]),
      productDiscount: _toDouble(
        json["product_discount"] ??
            json["total_product_discount"] ??
            json["savings"],
      ),
      taxAmount: _toDouble(json["tax_amount"] ?? json["total_tax"]),
      packingCharge: _toDouble(json["packing_charge"]),
      platformCharges: _toDouble(
        json["platform_charges"] ?? json["platform_charge"],
      ),
      autoAssignMode:
          json["mode"]?.toString() ??
          json["auto_assign_mode"]?.toString() ??
          json["auto_assign"]?.toString() ??
          json["autoAssignMode"]?.toString(),
      walletSettings:
          json["wallet_settings"] != null && json["wallet_settings"] is Map
          ? WalletSettings.fromJson(
              Map<String, dynamic>.from(json["wallet_settings"] as Map),
            )
          : null,
    );
  }

  Map<String, dynamic> toJson() => {
    "cart_id": cartId,
    "product_variant_id": productVariantId,
    "cart_item_id": cartItemId,
    "quantity": quantity,
    "price": price,
    "total_price": totalPrice,
    "total_amount": totalAmount,
    "products_total": productsTotal,
    "grand_total": grandTotal,
    "total_items": totalItems,
    "delivery_info": deliveryInfo?.toJson(),
    "item": item?.toJson(),
    "items": items?.map((x) => x.toJson()).toList(),
    "coupon_code": couponCode,
    "coupon_type": couponType,
    "discount_amount": discountAmount,
    "discounted_total": discountedTotal,
    "wallet_points_used": walletPointsUsed,
    "wallet_discount_amount": walletDiscountAmount,
    "applied_wallet_points": appliedWalletPoints,
    "tax_amount": taxAmount,
    "packing_charge": packingCharge,
    "platform_charges": platformCharges,
    "auto_assign_mode": autoAssignMode,
    "wallet_settings": walletSettings?.toJson(),
  };

  CartData copyWithTotals({
    required FoodCalculateTotalsDataModel totals,
    String? couponCode,
    int? appliedWalletPoints,
  }) {
    return CartData(
      cartId: cartId,
      productVariantId: productVariantId,
      cartItemId: cartItemId,
      quantity: quantity,
      price: price,
      totalPrice: totalPrice,
      totalAmount: totals.subtotal,
      productsTotal: totals.subtotal,
      grandTotal: totals.grandTotal,
      totalItems: totalItems,
      deliveryInfo: DeliveryInfo(
        distanceKm: deliveryInfo?.distanceKm ?? 0.0,
        freeKm: deliveryInfo?.freeKm ?? 0.0,
        perKmCharge: deliveryInfo?.perKmCharge ?? 0.0,
        deliveryCharge: totals.deliveryCharge,
        isFree: totals.deliveryCharge == 0.0,
        seasonName: deliveryInfo?.seasonName,
        baseDistanceKm: deliveryInfo?.baseDistanceKm,
        baseCharge: deliveryInfo?.baseCharge,
        minOrderAmountForFreeDelivery:
            deliveryInfo?.minOrderAmountForFreeDelivery,
      ),
      item: item,
      items: items,
      couponCode: (couponCode != null && couponCode.trim().isNotEmpty)
          ? couponCode.trim()
          : null,
      couponType: (couponCode != null && couponCode.trim().isNotEmpty)
          ? couponType
          : null,
      discountAmount: totals.couponDiscount,
      discountedTotal: totals.discountedTotal,
      walletPointsUsed: totals.walletPointsUsed,
      walletDiscountAmount: totals.walletDiscountAmount,
      appliedWalletPoints: appliedWalletPoints ?? this.appliedWalletPoints,
      mrpTotal: mrpTotal,
      productDiscount: productDiscount,
      taxAmount: totals.tax,
      packingCharge: totals.packingCharge,
      platformCharges: totals.platformCharges,
      autoAssignMode: autoAssignMode,
      walletSettings: walletSettings,
    );
  }
}

class WalletSettings {
  final bool isEnabled;
  final double perPointAmount;
  final double maxUsagePercent;

  const WalletSettings({
    required this.isEnabled,
    required this.perPointAmount,
    required this.maxUsagePercent,
  });

  factory WalletSettings.fromJson(Map<String, dynamic> json) => WalletSettings(
    isEnabled: json["is_enabled"] is bool
        ? json["is_enabled"]
        : (json["is_enabled"]?.toString() == 'true' || json["is_enabled"] == 1),
    perPointAmount: _toDouble(json["per_point_amount"]) ?? 1.0,
    maxUsagePercent: _toDouble(json["max_usage_percent"]) ?? 100.0,
  );

  Map<String, dynamic> toJson() => {
    "is_enabled": isEnabled,
    "per_point_amount": perPointAmount,
    "max_usage_percent": maxUsagePercent,
  };
}

class DeliveryInfo {
  final double distanceKm;
  final double freeKm;
  final double perKmCharge;
  final double deliveryCharge;
  final bool isFree;
  final String? seasonName;
  final double? baseDistanceKm;
  final double? baseCharge;
  final double? minOrderAmountForFreeDelivery;

  DeliveryInfo({
    required this.distanceKm,
    required this.freeKm,
    required this.perKmCharge,
    required this.deliveryCharge,
    required this.isFree,
    this.seasonName,
    this.baseDistanceKm,
    this.baseCharge,
    this.minOrderAmountForFreeDelivery,
  });

  factory DeliveryInfo.fromJson(Map<String, dynamic> json) => DeliveryInfo(
    distanceKm: _toDouble(json["distance_km"]) ?? 0.0,
    freeKm: _toDouble(json["free_km"]) ?? 0.0,
    perKmCharge: _toDouble(json["per_km_charge"]) ?? 0.0,
    deliveryCharge: _toDouble(json["delivery_charge"]) ?? 0.0,
    isFree: json["is_free"] is bool
        ? json["is_free"]
        : (json["is_free"]?.toString() == 'true' || json["is_free"] == 1),
    seasonName: json["season_name"]?.toString(),
    baseDistanceKm: _toDouble(json["base_distance_km"]),
    baseCharge: _toDouble(json["base_charge"]),
    minOrderAmountForFreeDelivery: _toDouble(
      json["min_order_amount_for_free_delivery"],
    ),
  );

  Map<String, dynamic> toJson() => {
    "distance_km": distanceKm,
    "free_km": freeKm,
    "per_km_charge": perKmCharge,
    "delivery_charge": deliveryCharge,
    "is_free": isFree,
    "season_name": seasonName,
    "base_distance_km": baseDistanceKm,
    "base_charge": baseCharge,
    "min_order_amount_for_free_delivery": minOrderAmountForFreeDelivery,
  };
}

class CartAddonLineEntry {
  final int id;
  final String uuId;
  final String subCategoryTitle;
  final double price;
  final bool isEnabled;
  final bool selected;
  final bool isSelected;

  const CartAddonLineEntry({
    required this.id,
    required this.uuId,
    required this.subCategoryTitle,
    required this.price,
    required this.isEnabled,
    required this.selected,
    required this.isSelected,
  });

  factory CartAddonLineEntry.fromJson(Map<String, dynamic> json) =>
      CartAddonLineEntry(
        id: _toInt(json['id']) ?? 0,
        uuId: json['uu_id']?.toString() ?? '',
        subCategoryTitle: json['sub_category_title']?.toString() ?? '',
        price: _toDouble(json['price']) ?? 0.0,
        isEnabled: json['is_enabled'] == true,
        selected: json['selected'] == true,
        isSelected: json['is_selected'] == true,
      );

  Map<String, dynamic> toJson() => {
    'id': id,
    'uu_id': uuId,
    'sub_category_title': subCategoryTitle,
    'price': price,
    'is_enabled': isEnabled,
    'selected': selected,
    'is_selected': isSelected,
  };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is CartAddonLineEntry &&
          runtimeType == other.runtimeType &&
          (id != 0 && other.id != 0
              ? id == other.id
              : uuId.isNotEmpty && uuId == other.uuId);

  @override
  int get hashCode => id != 0 ? id.hashCode : uuId.hashCode;
}

class CartAddonCategory {
  final int id;
  final String uuId;
  final String categoryTitle;
  final String categoryType;
  final bool isEnabled;
  final bool selected;
  final bool isSelected;
  final List<CartAddonLineEntry> lineEntries;

  const CartAddonCategory({
    required this.id,
    required this.uuId,
    required this.categoryTitle,
    required this.categoryType,
    required this.isEnabled,
    required this.selected,
    required this.isSelected,
    required this.lineEntries,
  });

  factory CartAddonCategory.fromJson(Map<String, dynamic> json) {
    final rawEntries = json['line_entries'];
    final List<CartAddonLineEntry> entries = [];
    if (rawEntries is List) {
      for (final e in rawEntries) {
        if (e is Map<String, dynamic>) {
          entries.add(CartAddonLineEntry.fromJson(e));
        } else if (e is Map) {
          entries.add(
            CartAddonLineEntry.fromJson(Map<String, dynamic>.from(e)),
          );
        }
      }
    }
    return CartAddonCategory(
      id: _toInt(json['id']) ?? 0,
      uuId: json['uu_id']?.toString() ?? '',
      categoryTitle: json['category_title']?.toString() ?? '',
      categoryType: json['category_type']?.toString() ?? '',
      isEnabled: json['is_enabled'] == true,
      selected: json['selected'] == true,
      isSelected: json['is_selected'] == true,
      lineEntries: entries,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'uu_id': uuId,
    'category_title': categoryTitle,
    'category_type': categoryType,
    'is_enabled': isEnabled,
    'selected': selected,
    'is_selected': isSelected,
    'line_entries': lineEntries.map((e) => e.toJson()).toList(),
  };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is CartAddonCategory &&
          runtimeType == other.runtimeType &&
          (id != 0 && other.id != 0
              ? id == other.id
              : uuId.isNotEmpty && uuId == other.uuId);

  @override
  int get hashCode => id != 0 ? id.hashCode : uuId.hashCode;

  List<CartAddonLineEntry> get selectedEntries =>
      lineEntries.where((e) => e.isSelected || e.selected).toList();
}

class CartAddonData {
  final int id;
  final String uuId;
  final String categoryTitle;
  final String subCategoryTitle;
  final double price;

  const CartAddonData({
    required this.id,
    required this.uuId,
    required this.categoryTitle,
    required this.subCategoryTitle,
    required this.price,
  });

  factory CartAddonData.fromJson(Map<String, dynamic> json) => CartAddonData(
    id: _toInt(json['id']) ?? _toInt(json['addon_id']) ?? 0,
    uuId: json['uu_id']?.toString() ?? '',
    categoryTitle:
        json['category_title']?.toString() ??
        json['category_name']?.toString() ??
        '',
    subCategoryTitle:
        json['sub_category_title']?.toString() ??
        json['name']?.toString() ??
        json['title']?.toString() ??
        json['addon_name']?.toString() ??
        '',
    price: _toDouble(json['price'] ?? json['addon_price']) ?? 0.0,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'uu_id': uuId,
    'category_title': categoryTitle,
    'sub_category_title': subCategoryTitle,
    'price': price,
  };
}

class CartVendorItem {
  final int id;
  final String uuId;
  final String itemName;
  final double salePrice;
  final double packingCharges;
  final String cuisineType;
  final String? description;
  final String itemImage;
  final List<CartProductImage> images;
  final bool isCustomizable;
  final List<CartAddonCategory> customizedCategories;
  final List<CartAddonCategory> addons;
  final int? vendorId;
  final String? vendorUuId;
  final String? entityName;
  final String? entityImage;
  final int? maxOrderQuantity;

  const CartVendorItem({
    required this.id,
    required this.uuId,
    required this.itemName,
    required this.salePrice,
    required this.packingCharges,
    required this.cuisineType,
    this.description,
    required this.itemImage,
    required this.images,
    required this.isCustomizable,
    required this.customizedCategories,
    required this.addons,
    this.vendorId,
    this.vendorUuId,
    this.entityName,
    this.entityImage,
    this.maxOrderQuantity,
  });

  factory CartVendorItem.fromJson(Map<String, dynamic> json) {
    List<CartProductImage> parsedImages = [];
    if (json['images'] is List) {
      for (final img in json['images'] as List) {
        if (img is Map<String, dynamic>) {
          parsedImages.add(CartProductImage.fromJson(img));
        } else if (img is Map) {
          parsedImages.add(
            CartProductImage.fromJson(Map<String, dynamic>.from(img)),
          );
        }
      }
    }

    List<CartAddonCategory> parseCategories(dynamic raw) {
      final result = <CartAddonCategory>[];
      if (raw is List) {
        for (final e in raw) {
          if (e is Map<String, dynamic>) {
            result.add(CartAddonCategory.fromJson(e));
          } else if (e is Map) {
            result.add(
              CartAddonCategory.fromJson(Map<String, dynamic>.from(e)),
            );
          }
        }
      }
      return result;
    }

    final vendor = json['vendor'];
    return CartVendorItem(
      id: _toInt(json['id']) ?? 0,
      uuId: json['uu_id']?.toString() ?? '',
      itemName: json['item_name']?.toString() ?? '',
      salePrice: _toDouble(json['sale_price']) ?? 0.0,
      packingCharges: _toDouble(json['packing_charges']) ?? 0.0,
      cuisineType: json['cuisine_type']?.toString() ?? '',
      description: json['description']?.toString(),
      itemImage: json['item_image']?.toString() ?? '',
      images: parsedImages,
      isCustomizable: json['is_customizable'] == true,
      customizedCategories: parseCategories(json['customized_categories']),
      addons: parseCategories(json['addons']),
      vendorId:
          (vendor is Map ? _toInt(vendor['id']) : null) ??
          _toInt(json['vendor_id']) ??
          _toInt(json['vendorId']) ??
          _toInt(json['entity_id']),
      vendorUuId:
          (vendor is Map ? vendor['uu_id']?.toString() : null) ??
          json['vendor_uu_id']?.toString() ??
          json['vendorUuid']?.toString(),
      entityName: vendor is Map ? vendor['entity_name']?.toString() : null,
      entityImage: vendor is Map ? vendor['entity_image']?.toString() : null,
      maxOrderQuantity: _toInt(json['max_order_quantity']),
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'uu_id': uuId,
    'item_name': itemName,
    'sale_price': salePrice,
    'packing_charges': packingCharges,
    'cuisine_type': cuisineType,
    'description': description,
    'item_image': itemImage,
    'images': images.map((e) => e.toJson()).toList(),
    'is_customizable': isCustomizable,
    'customized_categories': customizedCategories
        .map((e) => e.toJson())
        .toList(),
    'addons': addons.map((e) => e.toJson()).toList(),
    'vendor_id': vendorId,
    'max_order_quantity': maxOrderQuantity,
    'vendor': {
      'id': vendorId,
      'uu_id': vendorUuId,
      'entity_name': entityName,
      'entity_image': entityImage,
    },
  };

  String get displayImage => itemImage.isNotEmpty
      ? itemImage
      : (images.isNotEmpty ? images.first.productImage : '');
}

class CartItem {
  final int id;
  final int productVariantId;
  final int quantity;
  final double price;
  final double totalPrice;
  final String variantUuId;
  final double sellingPrice;
  final double actualPrice;
  final String subUomName;
  final String subUomShortName;
  final double conversionFactor;
  final String uomName;
  final String uomShortName;
  final CartProduct? product;
  final String? vendorItemId;
  final CartVendorItem? vendorItem;
  final double? variantQty;
  final List<int> addonId;
  final List<CartAddonData> addonData;
  final String? cuisineType;
  final String? description;
  final String? foodType;
  final String? categoryName;
  final bool? isCustomize;
  final bool isCustomizable;
  final List<CartAddonCategory> customizedCategories;
  final int? maxOrderQuantity;

  CartItem({
    required this.id,
    required this.productVariantId,
    required this.quantity,
    required this.price,
    required this.totalPrice,
    required this.variantUuId,
    required this.sellingPrice,
    required this.actualPrice,
    required this.subUomName,
    required this.subUomShortName,
    required this.conversionFactor,
    required this.uomName,
    required this.uomShortName,
    this.product,
    this.vendorItemId,
    this.vendorItem,
    this.variantQty,
    this.addonId = const [],
    this.addonData = const [],
    this.cuisineType,
    this.description,
    this.foodType,
    this.categoryName,
    this.isCustomize,
    this.isCustomizable = false,
    this.customizedCategories = const [],
    this.maxOrderQuantity,
  });

  String get title {
    if (product != null && product!.productName.trim().isNotEmpty) {
      return product!.productName.trim();
    }
    if (vendorItem != null && vendorItem!.itemName.trim().isNotEmpty) {
      return vendorItem!.itemName.trim();
    }
    return '';
  }

  String get imageUrl {
    if (product != null &&
        product!.images.isNotEmpty &&
        product!.images.first.productImage.trim().isNotEmpty) {
      return product!.images.first.productImage.trim();
    }
    if (product != null && product!.productImage.trim().isNotEmpty) {
      return product!.productImage.trim();
    }
    if (vendorItem != null) {
      return vendorItem!.displayImage;
    }
    return '';
  }

  String get addonSummary {
    if (addonData.isEmpty) return '';
    return addonData
        .map((e) => e.subCategoryTitle)
        .where((s) => s.isNotEmpty)
        .join(', ');
  }

  String get displayInformation {
    if (variantLabel.isNotEmpty) {
      return variantLabel;
    }
    if (subUomName.isNotEmpty) {
      return subUomName;
    }
    if (uomName.isNotEmpty) {
      return uomName;
    }
    final details = <String>[];
    if (cuisineType != null && cuisineType!.isNotEmpty) {
      details.add(cuisineType!);
    }
    if (categoryName != null && categoryName!.isNotEmpty) {
      details.add(categoryName!);
    }
    if (details.isNotEmpty) {
      return details.join(' • ');
    }
    if (addonSummary.isNotEmpty) {
      return addonSummary;
    }
    if (description != null && description!.isNotEmpty) {
      return description!;
    }
    return '';
  }

  bool get hasCustomization {
    if (isCustomizable) return true;
    if (isCustomize == true) return true;
    if (customizedCategories.isNotEmpty) return true;
    if (addonData.isNotEmpty) return true;
    if (addonId.isNotEmpty) return true;
    if (vendorItem != null && vendorItem!.isCustomizable) return true;
    if (vendorItem != null && vendorItem!.customizedCategories.isNotEmpty)
      return true;
    return false;
  }

  List<int> get currentAddonIds {
    if (addonId.isNotEmpty) return addonId;
    if (addonData.isNotEmpty) {
      return addonData.map((e) => e.id).where((id) => id > 0).toList();
    }
    return [];
  }

  factory CartItem.fromJson(Map<String, dynamic> json) {
    final idVal =
        _toInt(json["id"] ?? json["cart_item_id"] ?? json["item_id"]) ?? 0;
    final pvIdVal =
        _toInt(
          json["product_variant_id"] ??
              json["vendor_item_id"] ??
              json["item_id"] ??
              (json["vendor_item"] is Map ? json["vendor_item"]["id"] : null),
        ) ??
        0;
    final rawVendorItemId =
        json["vendor_item_id"]?.toString() ??
        (json["vendor_item"] is Map
            ? json["vendor_item"]["id"]?.toString()
            : null);
    final rawProductVariantId = json["product_variant_id"]?.toString();

    // An item is a food item if it has vendor_item, cuisine, food type, addons, or vendor_item_id without product_variant_id
    final bool isFoodItem =
        json["vendor_item"] != null ||
        json["cuisine_type"] != null ||
        json["food_type"] != null ||
        (json["addon_data"] != null &&
            json["addon_data"] != '[]' &&
            json["addon_data"] != []) ||
        (rawVendorItemId != null && rawProductVariantId == null);

    final vItemId = isFoodItem ? rawVendorItemId : null;

    int parsedQuantity =
        _toInt(
          json["quantity"] ??
              json["qty"] ??
              json["cart_quantity"] ??
              json["count"] ??
              (json["vendor_item"] is Map
                  ? (json["vendor_item"]["cart_quantity"] ??
                        json["vendor_item"]["quantity"])
                  : null),
        ) ??
        0;
    if (parsedQuantity <= 0) {
      parsedQuantity = 1;
    }

    final hasSalePrice =
        json["sale_price"] != null ||
        (json["vendor_item"] is Map &&
            json["vendor_item"]["sale_price"] != null);

    final rawSellingPrice =
        _toDouble(
          json["selling_price"] ??
              json["sale_price"] ??
              json["price"] ??
              (json["vendor_item"] is Map
                  ? (json["vendor_item"]["sale_price"] ??
                        json["vendor_item"]["selling_price"] ??
                        json["vendor_item"]["price"])
                  : null),
        ) ??
        0.0;
    final rawActualPrice =
        _toDouble(
          json["actual_price"] ??
              json["mrp"] ??
              json["regular_price"] ??
              (hasSalePrice
                  ? (json["price"] ??
                        (json["vendor_item"] is Map
                            ? json["vendor_item"]["price"]
                            : null))
                  : null) ??
              (json["vendor_item"] is Map
                  ? (json["vendor_item"]["actual_price"] ??
                        json["vendor_item"]["mrp"] ??
                        json["vendor_item"]["regular_price"])
                  : null),
        ) ??
        0.0;
    final rawPrice =
        _toDouble(
          json["price"] ??
              json["sale_price"] ??
              (json["vendor_item"] is Map
                  ? (json["vendor_item"]["price"] ??
                        json["vendor_item"]["sale_price"])
                  : null),
        ) ??
        0.0;

    double sPrice = rawSellingPrice > 0.0 ? rawSellingPrice : rawPrice;
    double pPrice = rawPrice > 0.0 ? rawPrice : sPrice;
    double aPrice = rawActualPrice > 0.0
        ? rawActualPrice
        : (sPrice > 0.0 ? sPrice : pPrice);

    double parsedTotalPrice =
        _toDouble(
          json["total_price"] ??
              json["total_amount"] ??
              json["item_total"] ??
              json["subtotal"],
        ) ??
        0.0;
    if (parsedTotalPrice <= 0.0) {
      parsedTotalPrice = (sPrice > 0.0 ? sPrice : pPrice) * parsedQuantity;
    }

    CartProduct? parsedProduct;
    if (json["product"] != null && json["product"] is Map) {
      parsedProduct = CartProduct.fromJson(
        Map<String, dynamic>.from(json["product"] as Map),
      );
    } else if (json["vendor_item"] != null && json["vendor_item"] is Map) {
      parsedProduct = CartProduct.fromJson(
        Map<String, dynamic>.from(json["vendor_item"] as Map),
      );
    } else {
      final candidate = CartProduct.fromJson(json);
      if (candidate.productName.isNotEmpty ||
          candidate.productImage.isNotEmpty) {
        parsedProduct = candidate;
      }
    }

    if (parsedProduct != null) {
      String pName = parsedProduct.productName;
      String pImage = parsedProduct.productImage;
      List<CartProductImage> pImages = List.from(parsedProduct.images);

      if (pName.isEmpty) {
        if (json["vendor_item"] is Map) {
          final vi = json["vendor_item"] as Map;
          pName =
              (vi["item_name"] ??
                      vi["vendor_item_name"] ??
                      vi["name"] ??
                      vi["title"])
                  ?.toString() ??
              "";
        }
        if (pName.isEmpty) {
          pName =
              (json["item_name"] ??
                      json["vendor_item_name"] ??
                      json["name"] ??
                      json["title"])
                  ?.toString() ??
              "";
        }
      }

      if (pImage.isEmpty) {
        if (json["vendor_item"] is Map) {
          final vi = json["vendor_item"] as Map;
          pImage =
              (vi["primary_image"] ??
                      vi["item_image"] ??
                      vi["image"] ??
                      vi["product_image"])
                  ?.toString() ??
              "";
        }
        if (pImage.isEmpty) {
          pImage =
              (json["primary_image"] ??
                      json["item_image"] ??
                      json["image"] ??
                      json["product_image"])
                  ?.toString() ??
              "";
        }
      }

      if (pImages.isEmpty && pImage.isNotEmpty) {
        pImages.add(
          CartProductImage(
            id: 0,
            productImage: pImage,
            isPrimary: true,
            publicId: "",
          ),
        );
      }

      if (pName != parsedProduct.productName ||
          pImage != parsedProduct.productImage ||
          pImages.length != parsedProduct.images.length) {
        parsedProduct = CartProduct(
          id: parsedProduct.id,
          uuId: parsedProduct.uuId,
          productName: pName,
          slug: parsedProduct.slug,
          productImage: pImage,
          images: pImages,
        );
      }
    }

    String? cuisine;
    String? desc;
    String? fType;
    String? catName;
    if (json["vendor_item"] is Map) {
      final vi = json["vendor_item"] as Map;
      cuisine = vi["cuisine_type"]?.toString();
      desc = vi["description"]?.toString();
      fType = vi["food_type"]?.toString();
      catName = vi["menu_category"] is Map
          ? vi["menu_category"]["menu_category_name"]?.toString()
          : vi["category_name"]?.toString();
    }
    cuisine ??= json["cuisine_type"]?.toString();
    desc ??= json["description"]?.toString();
    fType ??= json["food_type"]?.toString();
    catName ??= json["category_name"]?.toString();

    return CartItem(
      id: idVal,
      productVariantId: pvIdVal,
      quantity: parsedQuantity,
      price: pPrice,
      totalPrice: parsedTotalPrice,
      variantUuId: json["variant_uu_id"]?.toString() ?? "",
      sellingPrice: sPrice,
      actualPrice: aPrice,
      subUomName:
          json["sub_uom_name"]?.toString() ??
          (json["product_variant"] is Map
              ? json["product_variant"]["sub_uom_name"]?.toString()
              : (json["variant"] is Map
                    ? json["variant"]["sub_uom_name"]?.toString()
                    : null)) ??
          "",
      subUomShortName:
          json["sub_uom_short_name"]?.toString() ??
          (json["product_variant"] is Map
              ? json["product_variant"]["sub_uom_short_name"]?.toString()
              : (json["variant"] is Map
                    ? json["variant"]["sub_uom_short_name"]?.toString()
                    : null)) ??
          "",
      conversionFactor: _toDouble(json["conversion_factor"]) ?? 0.0,
      uomName:
          json["uom_name"]?.toString() ??
          (json["product_variant"] is Map
              ? json["product_variant"]["uom_name"]?.toString()
              : (json["variant"] is Map
                    ? json["variant"]["uom_name"]?.toString()
                    : null)) ??
          "",
      uomShortName:
          json["uom_short_name"]?.toString() ??
          (json["product_variant"] is Map
              ? json["product_variant"]["uom_short_name"]?.toString()
              : (json["variant"] is Map
                    ? json["variant"]["uom_short_name"]?.toString()
                    : null)) ??
          "",
      product: parsedProduct,
      vendorItemId: vItemId,
      vendorItem: json["vendor_item"] is Map<String, dynamic>
          ? CartVendorItem.fromJson(json["vendor_item"] as Map<String, dynamic>)
          : (json["vendor_item"] is Map
                ? CartVendorItem.fromJson(
                    Map<String, dynamic>.from(json["vendor_item"] as Map),
                  )
                : null),
      variantQty: _toDouble(
        json["variant_qty"] ??
            json["variant_quantity"] ??
            (json["product_variant"] is Map
                ? json["product_variant"]["quantity"]
                : null) ??
            (json["variant"] is Map ? json["variant"]["quantity"] : null),
      ),
      addonId: () {
        final raw = json["addon_id"];
        if (raw is List) {
          return raw.map((e) => _toInt(e) ?? 0).where((id) => id > 0).toList();
        } else if (raw is String && raw.trim().isNotEmpty) {
          try {
            final decoded = jsonDecode(raw);
            if (decoded is List) {
              return decoded
                  .map((e) => _toInt(e) ?? 0)
                  .where((id) => id > 0)
                  .toList();
            }
          } catch (_) {}
          return raw
              .split(',')
              .map((e) => int.tryParse(e.trim()) ?? 0)
              .where((id) => id > 0)
              .toList();
        } else if (raw is int) {
          return [raw];
        }
        return <int>[];
      }(),
      addonData: () {
        dynamic raw = json["addon_data"];
        if (raw is String && raw.trim().isNotEmpty) {
          try {
            raw = jsonDecode(raw);
          } catch (_) {}
        }
        if (raw is List) {
          return raw
              .map((e) {
                if (e is Map<String, dynamic>) return CartAddonData.fromJson(e);
                if (e is Map)
                  return CartAddonData.fromJson(Map<String, dynamic>.from(e));
                return null;
              })
              .whereType<CartAddonData>()
              .toList();
        }
        return <CartAddonData>[];
      }(),
      cuisineType: cuisine,
      description: desc,
      foodType: fType,
      categoryName: catName,
      isCustomize:
          (json["is_customize"] as bool?) ??
          (json["vendor_item"] is Map
              ? json["vendor_item"]["is_customize"] as bool?
              : null),
      isCustomizable:
          json["is_customizable"] == true ||
          (json["vendor_item"] is Map &&
              json["vendor_item"]["is_customizable"] == true),
      customizedCategories: () {
        final raw =
            json["customized_categories"] ??
            (json["vendor_item"] is Map
                ? json["vendor_item"]["customized_categories"]
                : null);
        if (raw is List) {
          return raw
              .map((e) {
                if (e is Map<String, dynamic>)
                  return CartAddonCategory.fromJson(e);
                if (e is Map)
                  return CartAddonCategory.fromJson(
                    Map<String, dynamic>.from(e),
                  );
                return null;
              })
              .whereType<CartAddonCategory>()
              .toList();
        }
        return <CartAddonCategory>[];
      }(),
      maxOrderQuantity: _toInt(
        json["max_order_quantity"] ??
            (json["vendor_item"] is Map
                ? json["vendor_item"]["max_order_quantity"]
                : null),
      ),
    );
  }

  String get variantLabel {
    String qtyStr = '';
    if (variantQty != null && variantQty! > 0) {
      qtyStr = variantQty! % 1 == 0
          ? variantQty!.toInt().toString()
          : variantQty!.toString();
    } else if (conversionFactor > 0) {
      qtyStr = conversionFactor % 1 == 0
          ? conversionFactor.toInt().toString()
          : conversionFactor.toString();
    }

    final subUom = subUomShortName.isNotEmpty
        ? subUomShortName
        : (subUomName.isNotEmpty
              ? subUomName
              : (uomShortName.isNotEmpty ? uomShortName : uomName));

    final label = '$qtyStr $subUom'.trim();
    return label.isNotEmpty ? label : (subUom.isNotEmpty ? subUom : '');
  }

  Map<String, dynamic> toJson() => {
    "id": id,
    "product_variant_id": productVariantId,
    "quantity": quantity,
    "price": price,
    "total_price": totalPrice,
    "variant_uu_id": variantUuId,
    "selling_price": sellingPrice,
    "actual_price": actualPrice,
    "sub_uom_name": subUomName,
    "sub_uom_short_name": subUomShortName,
    "conversion_factor": conversionFactor,
    "uom_name": uomName,
    "uom_short_name": uomShortName,
    "product": product?.toJson(),
    "vendor_item_id": vendorItemId,
    "vendor_item": vendorItem?.toJson(),
    "variant_qty": variantQty,
    "addon_id": addonId,
    "addon_data": addonData.map((e) => e.toJson()).toList(),
    "cuisine_type": cuisineType,
    "description": description,
    "food_type": foodType,
    "category_name": categoryName,
    "is_customize": isCustomize,
    "is_customizable": isCustomizable,
    "customized_categories": customizedCategories
        .map((e) => e.toJson())
        .toList(),
    "max_order_quantity": maxOrderQuantity,
    "item_name": title,
    "primary_image": imageUrl,
  };
}

class CartProduct {
  final int id;
  final String uuId;
  final String productName;
  final String slug;
  final String productImage;
  final List<CartProductImage> images;

  CartProduct({
    required this.id,
    required this.uuId,
    required this.productName,
    required this.slug,
    required this.productImage,
    required this.images,
  });

  factory CartProduct.fromJson(Map<String, dynamic> json) {
    final pName =
        json["product_name"] ??
        json["item_name"] ??
        json["vendor_item_name"] ??
        json["name"] ??
        json["title"] ??
        "";

    String mainImage =
        json["product_image"] ??
        json["primary_image"] ??
        json["item_image"] ??
        json["image"] ??
        "";

    List<CartProductImage> parsedImages = [];
    if (json["images"] != null && json["images"] is List) {
      for (var img in json["images"]) {
        if (img is String && img.isNotEmpty) {
          parsedImages.add(
            CartProductImage(
              id: 0,
              productImage: img,
              isPrimary: parsedImages.isEmpty,
              publicId: "",
            ),
          );
        } else if (img is Map<String, dynamic>) {
          parsedImages.add(CartProductImage.fromJson(img));
        } else if (img is Map) {
          parsedImages.add(
            CartProductImage.fromJson(Map<String, dynamic>.from(img)),
          );
        }
      }
    }

    if (mainImage.isNotEmpty && parsedImages.isEmpty) {
      parsedImages.add(
        CartProductImage(
          id: 0,
          productImage: mainImage,
          isPrimary: true,
          publicId: "",
        ),
      );
    } else if (mainImage.isEmpty && parsedImages.isNotEmpty) {
      mainImage = parsedImages.first.productImage;
    }

    return CartProduct(
      id:
          _toInt(json["id"] ?? json["vendor_item_id"] ?? json["product_id"]) ??
          0,
      uuId: json["uu_id"]?.toString() ?? "",
      productName: pName.toString(),
      slug: json["slug"]?.toString() ?? "",
      productImage: mainImage.toString(),
      images: parsedImages,
    );
  }

  Map<String, dynamic> toJson() => {
    "id": id,
    "uu_id": uuId,
    "product_name": productName,
    "item_name": productName,
    "slug": slug,
    "product_image": productImage,
    "primary_image": productImage,
    "images": images.map((x) => x.toJson()).toList(),
  };
}

class CartProductImage {
  final int id;
  final String productImage;
  final bool isPrimary;
  final String publicId;

  CartProductImage({
    required this.id,
    required this.productImage,
    required this.isPrimary,
    required this.publicId,
  });

  factory CartProductImage.fromJson(Map<String, dynamic> json) {
    final img =
        json["product_image"] ??
        json["item_image"] ??
        json["primary_image"] ??
        json["image"] ??
        json["url"] ??
        "";

    return CartProductImage(
      id: _toInt(json["id"]) ?? 0,
      productImage: img.toString(),
      isPrimary: json["is_primary"] is bool
          ? json["is_primary"]
          : (json["is_primary"]?.toString() == 'true' ||
                json["is_primary"] == 1),
      publicId: json["public_id"]?.toString() ?? "",
    );
  }

  Map<String, dynamic> toJson() => {
    "id": id,
    "product_image": productImage,
    "item_image": productImage,
    "is_primary": isPrimary,
    "public_id": publicId,
  };
}
