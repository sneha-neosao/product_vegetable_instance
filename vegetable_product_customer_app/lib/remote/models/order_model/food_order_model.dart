import 'dart:convert';
import '../cart_model/cart_model.dart';
import 'order_model.dart';

class FoodOrderListItemModel {
  final int id;
  final String uuId;
  final double totalAmount;
  final String? couponCode;
  final double couponDiscount;
  final int walletPointsUsed;
  final double walletDiscountAmount;
  final double discountedTotal;
  final double deliveryDistanceKm;
  final double deliveryCharge;
  final double packingCharge;
  final String? deliverySeason;
  final double grandTotal;
  final int totalItems;
  final String paymentMode;
  final String paymentStatus;
  final String orderStatus;
  final String? deliveryDate;
  final String? deliveredAt;
  final String createdAt;
  final String? firstItemImage;
  final FoodOrderVendorModel? vendor;
  final double rating;
  final bool isRated;
  final String? customerNote;

  FoodOrderListItemModel({
    required this.id,
    required this.uuId,
    required this.totalAmount,
    this.couponCode,
    required this.couponDiscount,
    required this.walletPointsUsed,
    required this.walletDiscountAmount,
    required this.discountedTotal,
    required this.deliveryDistanceKm,
    required this.deliveryCharge,
    required this.packingCharge,
    this.deliverySeason,
    required this.grandTotal,
    required this.totalItems,
    required this.paymentMode,
    required this.paymentStatus,
    required this.orderStatus,
    this.deliveryDate,
    this.deliveredAt,
    required this.createdAt,
    this.firstItemImage,
    this.vendor,
    required this.rating,
    required this.isRated,
    this.customerNote,
  });

  factory FoodOrderListItemModel.fromJson(Map<String, dynamic> json) {
    final parsedRating = _parseOrderRating(json);
    final parsedIsRated = _parseIsRated(json, parsedRating);

    return FoodOrderListItemModel(
      id: json['id'] ?? 0,
      uuId: json['uu_id'] ?? '',
      totalAmount: (json['total_amount'] ?? 0.0).toDouble(),
      couponCode: json['coupon_code'],
      couponDiscount: (json['coupon_discount'] ?? 0.0).toDouble(),
      walletPointsUsed: json['wallet_points_used'] ?? 0,
      walletDiscountAmount: (json['wallet_discount_amount'] ?? 0.0).toDouble(),
      discountedTotal: (json['discounted_total'] ?? 0.0).toDouble(),
      deliveryDistanceKm: (json['delivery_distance_km'] ?? 0.0).toDouble(),
      deliveryCharge: (json['delivery_charge'] ?? 0.0).toDouble(),
      packingCharge: (json['packing_charge'] ?? 0.0).toDouble(),
      deliverySeason: json['delivery_season'],
      grandTotal: (json['grand_total'] ?? 0.0).toDouble(),
      totalItems: json['total_items'] ?? 0,
      paymentMode: json['payment_mode'] ?? '',
      paymentStatus: json['payment_status'] ?? '',
      orderStatus: json['order_status'] ?? '',
      deliveryDate: json['delivery_date'],
      deliveredAt: json['delivered_at'],
      createdAt: json['created_at'] ?? '',
      firstItemImage: json['first_item_image'],
      vendor: json['vendor'] != null
          ? FoodOrderVendorModel.fromJson(
              json['vendor'] as Map<String, dynamic>,
            )
          : null,
      rating: parsedRating,
      isRated: parsedIsRated,
      customerNote: json['customer_note'] as String?,
    );
  }
}

double _parseOrderRating(Map<String, dynamic> json) {
  final dynamic val = json['rating'] ??
      json['order_rating'] ??
      json['orderRating'] ??
      json['user_rating'] ??
      json['ratings'];
  if (val != null) {
    if (val is num) return val.toDouble();
    if (val is String && val.isNotEmpty) {
      final p = double.tryParse(val);
      if (p != null) return p;
    }
    if (val is Map) {
      final inner = val['rating'] ?? val['avg_rating'] ?? val['score'];
      if (inner is num) return inner.toDouble();
      if (inner is String) {
        final p = double.tryParse(inner);
        if (p != null) return p;
      }
    }
  }
  return 0.0;
}

bool _parseIsRated(Map<String, dynamic> json, double rating) {
  if (rating > 0) return true;
  final dynamic val = json['is_rated'] ?? json['isRated'] ?? json['has_rated'];
  if (val != null) {
    return val == true ||
        val == 1 ||
        val.toString() == '1' ||
        val.toString() == 'true';
  }
  return json['order_rating'] != null || json['orderRating'] != null;
}

class FoodOrderListResponse {
  final List<FoodOrderListItemModel> orders;
  final int total;
  final int currentPage;
  final int totalPages;

  FoodOrderListResponse({
    required this.orders,
    required this.total,
    required this.currentPage,
    required this.totalPages,
  });

  factory FoodOrderListResponse.fromJson(Map<String, dynamic> json) {
    final pagination = json['pagination'] ?? {};
    return FoodOrderListResponse(
      orders:
          (json['data'] as List<dynamic>?)
              ?.map(
                (e) =>
                    FoodOrderListItemModel.fromJson(e as Map<String, dynamic>),
              )
              .toList() ??
          [],
      total: pagination['total'] ?? 0,
      currentPage: pagination['current_page'] ?? 1,
      totalPages: pagination['total_pages'] ?? 1,
    );
  }
}

class FoodOrderDetailsModel {
  final int id;
  final String uuId;
  final double totalAmount;
  final String? couponCode;
  final double couponDiscount;
  final int walletPointsUsed;
  final double walletDiscountAmount;
  final double discountedTotal;
  final double deliveryDistanceKm;
  final double deliveryCharge;
  final double packingCharge;
  final String? deliverySeason;
  final double grandTotal;
  final int totalItems;
  final String paymentMode;
  final String paymentStatus;
  final double platformCharges;
  final String orderStatus;
  final String createdAt;
  final String? deliveryDate;
  final String? deliveredAt;
  final FoodOrderDeliveryDetailsModel? deliveryDetails;
  final DeliveryBoyModel? deliveryBoy;
  final List<FoodOrderDetailsItemModel> items;
  final List<FoodOrderStatusLogModel> statusLogs;
  final FoodOrderVendorModel? vendor;
  final String? vendorAddress;
  final double? vendorLat;
  final double? vendorLng;
  final double? vendorRating;
  final double? deliveryRating;
  final String? customerNote;

  FoodOrderDetailsModel({
    required this.id,
    required this.uuId,
    required this.totalAmount,
    this.couponCode,
    required this.couponDiscount,
    required this.walletPointsUsed,
    required this.walletDiscountAmount,
    required this.discountedTotal,
    required this.deliveryDistanceKm,
    required this.deliveryCharge,
    required this.packingCharge,
    this.deliverySeason,
    required this.grandTotal,
    required this.totalItems,
    required this.paymentMode,
    required this.paymentStatus,
    required this.platformCharges,
    required this.orderStatus,
    required this.createdAt,
    this.deliveryDate,
    this.deliveredAt,
    this.deliveryDetails,
    this.deliveryBoy,
    required this.items,
    required this.statusLogs,
    this.vendor,
    this.vendorAddress,
    this.vendorLat,
    this.vendorLng,
    this.vendorRating,
    this.deliveryRating,
    this.customerNote,
  });

  factory FoodOrderDetailsModel.fromJson(Map<String, dynamic> json) {
    final data = json['data'] is Map<String, dynamic> ? json['data'] : json;
    return FoodOrderDetailsModel(
      id: data['id'] ?? 0,
      uuId: data['uu_id'] ?? '',
      totalAmount: (data['total_amount'] as num?)?.toDouble() ?? 0.0,
      couponCode: data['coupon_code'] as String?,
      couponDiscount: (data['coupon_discount'] as num?)?.toDouble() ?? 0.0,
      walletPointsUsed: (data['wallet_points_used'] as num?)?.toInt() ?? 0,
      walletDiscountAmount:
          (data['wallet_discount_amount'] as num?)?.toDouble() ?? 0.0,
      discountedTotal: (data['discounted_total'] as num?)?.toDouble() ?? 0.0,
      deliveryDistanceKm:
          (data['delivery_distance_km'] as num?)?.toDouble() ?? 0.0,
      deliveryCharge: (data['delivery_charge'] as num?)?.toDouble() ?? 0.0,
      packingCharge: (data['packing_charge'] as num?)?.toDouble() ?? 0.0,
      deliverySeason: data['delivery_season'] as String?,
      platformCharges: (data['platform_charges'] as num?)?.toDouble() ?? 0.0,
      grandTotal: (data['grand_total'] as num?)?.toDouble() ?? 0.0,
      totalItems: data['total_items'] ?? 0,
      paymentMode: data['payment_mode'] ?? '',
      paymentStatus: data['payment_status'] ?? '',
      orderStatus: data['order_status'] ?? '',
      createdAt: data['created_at'] ?? '',
      deliveryDate: data['delivery_date'] as String?,
      deliveredAt: data['delivered_at'] as String?,
      deliveryDetails: data['delivery_details'] != null
          ? FoodOrderDeliveryDetailsModel.fromJson(
              data['delivery_details'] as Map<String, dynamic>,
            )
          : (data['delivery_name'] != null
                ? FoodOrderDeliveryDetailsModel(
                    name: data['delivery_name'] ?? '',
                    phone: data['delivery_phone'] ?? '',
                    address: data['delivery_address'] ?? '',
                    pincode: data['delivery_pincode'] ?? '',
                  )
                : null),
      deliveryBoy: data['delivery_boy'] != null &&
              data['delivery_boy'] is Map &&
              (data['delivery_boy'] as Map).isNotEmpty
          ? DeliveryBoyModel.fromJson(
              data['delivery_boy'] as Map<String, dynamic>,
            )
          : null,
      items: (data['items'] as List<dynamic>?)
              ?.map(
                (e) => FoodOrderDetailsItemModel.fromJson(
                  e as Map<String, dynamic>,
                ),
              )
              .toList() ??
          [],
      statusLogs: (data['status_logs'] as List<dynamic>?)
              ?.map(
                (e) =>
                    FoodOrderStatusLogModel.fromJson(e as Map<String, dynamic>),
              )
              .toList() ??
          [],
      vendor: data['vendor'] != null
          ? FoodOrderVendorModel.fromJson(
              data['vendor'] as Map<String, dynamic>,
            )
          : null,
      vendorAddress: data['vendor_address'] as String? ??
          (data['vendor'] is Map ? data['vendor']['address'] as String? : null),
      vendorLat: (data['vendor_lat'] as num?)?.toDouble() ??
          (data['vendor'] is Map ? (data['vendor']['lat'] as num?)?.toDouble() : null),
      vendorLng: (data['vendor_lng'] as num?)?.toDouble() ??
          (data['vendor'] is Map ? (data['vendor']['lng'] as num?)?.toDouble() : null),
      vendorRating: _parseNullableRating(data['vendor_rating']),
      deliveryRating: _parseNullableRating(data['delivery_rating']),
      customerNote: data['customer_note'] as String?,
    );
  }

  static double? _parseNullableRating(dynamic val) {
    if (val == null) return null;
    if (val is num) return val.toDouble();
    if (val is String && val.isNotEmpty) return double.tryParse(val);
    if (val is Map) {
      final inner = val['rating'] ?? val['avg_rating'] ?? val['score'];
      if (inner is num) return inner.toDouble();
      if (inner is String) return double.tryParse(inner);
    }
    return null;
  }
}

class FoodOrderVendorModel {
  final int id;
  final String uuId;
  final String entityName;
  final String? entityImage;
  final String? address;
  final double? lat;
  final double? lng;

  FoodOrderVendorModel({
    required this.id,
    required this.uuId,
    required this.entityName,
    this.entityImage,
    this.address,
    this.lat,
    this.lng,
  });

  factory FoodOrderVendorModel.fromJson(Map<String, dynamic> json) {
    return FoodOrderVendorModel(
      id: json['id'] ?? 0,
      uuId: json['uu_id'] ?? json['vendor_uu_id'] ?? '',
      entityName: json['entity_name'] ?? '',
      entityImage: json['entity_image'] as String?,
      address: json['address'] as String?,
      lat: (json['lat'] as num?)?.toDouble(),
      lng: (json['lng'] as num?)?.toDouble(),
    );
  }
}

class FoodOrderDeliveryDetailsModel {
  final String name;
  final String phone;
  final String address;
  final String pincode;
  final double? lat;
  final double? lng;

  FoodOrderDeliveryDetailsModel({
    required this.name,
    required this.phone,
    required this.address,
    required this.pincode,
    this.lat,
    this.lng,
  });

  factory FoodOrderDeliveryDetailsModel.fromJson(Map<String, dynamic> json) {
    return FoodOrderDeliveryDetailsModel(
      name: json['name']?.toString() ?? '',
      phone: json['phone']?.toString() ?? '',
      address: json['address']?.toString() ?? '',
      pincode: json['pincode']?.toString() ?? '',
      lat: (json['lat'] as num?)?.toDouble(),
      lng: (json['lng'] as num?)?.toDouble(),
    );
  }
}

class FoodItemTagModel {
  final int id;
  final String uuId;
  final String tagName;
  final String? colorCode;

  FoodItemTagModel({
    required this.id,
    required this.uuId,
    required this.tagName,
    this.colorCode,
  });

  factory FoodItemTagModel.fromJson(Map<String, dynamic> json) {
    return FoodItemTagModel(
      id: json['id'] ?? 0,
      uuId: json['uu_id'] ?? '',
      tagName: json['tag_name'] ?? '',
      colorCode: json['color_code'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'uu_id': uuId,
      'tag_name': tagName,
      'color_code': colorCode,
    };
  }
}

class FoodOrderDetailsItemModel {
  final int itemId;
  final String vendorItemName;
  final String variantName;
  final int quantity;
  final double price;
  final double totalPrice;
  final dynamic addonId;
  final dynamic addonData;
  final List<String> images;
  final List<FoodItemTagModel> tags;
  final double? rating;
  final String? review;

  FoodOrderDetailsItemModel({
    required this.itemId,
    required this.vendorItemName,
    required this.variantName,
    required this.quantity,
    required this.price,
    required this.totalPrice,
    this.addonId,
    this.addonData,
    required this.images,
    this.tags = const [],
    this.rating,
    this.review,
  });

  factory FoodOrderDetailsItemModel.fromJson(Map<String, dynamic> json) {
    return FoodOrderDetailsItemModel(
      itemId: json['item_id'] ?? json['id'] ?? 0,
      vendorItemName: json['vendor_item_name'] ?? '',
      variantName: json['variant_name'] ?? '',
      quantity: json['quantity'] ?? 0,
      price: (json['price'] as num?)?.toDouble() ?? 0.0,
      totalPrice: (json['total_price'] as num?)?.toDouble() ?? 0.0,
      addonId: json['addon_id'],
      addonData: json['addon_data'],
      images: (json['images'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          [],
      tags: (json['tags'] as List<dynamic>?)
              ?.map(
                (e) => FoodItemTagModel.fromJson(e as Map<String, dynamic>),
              )
              .toList() ??
          [],
      rating: (json['rating'] as num?)?.toDouble(),
      review: json['review'] as String?,
    );
  }

  List<CartAddonData> get parsedAddonData {
    if (addonData == null) return [];
    dynamic raw = addonData;
    if (raw is String && raw.trim().isNotEmpty) {
      try {
        raw = jsonDecode(raw);
      } catch (_) {}
    }
    if (raw is List) {
      return raw.map((e) {
        if (e is Map<String, dynamic>) return CartAddonData.fromJson(e);
        if (e is Map) return CartAddonData.fromJson(Map<String, dynamic>.from(e));
        return null;
      }).whereType<CartAddonData>().toList();
    }
    return [];
  }
}

class FoodOrderStatusLogModel {
  final String? fromStatus;
  final String toStatus;
  final String changedBy;
  final String note;
  final String createdAt;

  FoodOrderStatusLogModel({
    this.fromStatus,
    required this.toStatus,
    required this.changedBy,
    required this.note,
    required this.createdAt,
  });

  factory FoodOrderStatusLogModel.fromJson(Map<String, dynamic> json) {
    return FoodOrderStatusLogModel(
      fromStatus: json['from_status'] as String?,
      toStatus: json['to_status'] ?? '',
      changedBy: json['changed_by'] ?? '',
      note: json['note'] ?? '',
      createdAt: json['created_at'] ?? '',
    );
  }
}

class FoodCancelOrderResponseModel {
  final int orderId;
  final String uuId;
  final String fromStatus;
  final String toStatus;
  final String orderStatus;
  final String paymentStatus;

  FoodCancelOrderResponseModel({
    required this.orderId,
    required this.uuId,
    required this.fromStatus,
    required this.toStatus,
    required this.orderStatus,
    required this.paymentStatus,
  });

  factory FoodCancelOrderResponseModel.fromJson(Map<String, dynamic> json) {
    final data = json['data'] ?? {};
    return FoodCancelOrderResponseModel(
      orderId: data['order_id'] ?? 0,
      uuId: data['uu_id'] ?? '',
      fromStatus: data['from_status'] ?? '',
      toStatus: data['to_status'] ?? '',
      orderStatus: data['order_status'] ?? '',
      paymentStatus: data['payment_status'] ?? '',
    );
  }
}
