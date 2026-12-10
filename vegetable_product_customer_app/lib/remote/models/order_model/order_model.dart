class OrderListItemModel {
  final int id;
  final String uuId;
  final double totalAmount;
  final String? couponCode;
  final double couponDiscount;
  final double discountedTotal;
  final double deliveryDistanceKm;
  final double deliveryCharge;
  final double grandTotal;
  final int totalItems;
  final String paymentMode;
  final String paymentStatus;
  final String orderStatus;
  final String? slotStartTime;
  final String? slotEndTime;
  final String? deliveryDate;
  final String createdAt;
  final String mainCategorySlug;
  final List<OrderDetailsItemModel> items;
  final double rating;
  final bool isRated;
  final String? customerNote;

  OrderListItemModel({
    required this.id,
    required this.uuId,
    required this.totalAmount,
    this.couponCode,
    required this.couponDiscount,
    required this.discountedTotal,
    required this.deliveryDistanceKm,
    required this.deliveryCharge,
    required this.grandTotal,
    required this.totalItems,
    required this.paymentMode,
    required this.paymentStatus,
    required this.orderStatus,
    this.slotStartTime,
    this.slotEndTime,
    this.deliveryDate,
    required this.createdAt,
    required this.mainCategorySlug,
    required this.items,
    required this.rating,
    required this.isRated,
    this.customerNote,
  });

  factory OrderListItemModel.fromJson(Map<String, dynamic> json) {
    final parsedRating = _parseOrderRating(json);
    final parsedIsRated = _parseIsRated(json, parsedRating);

    return OrderListItemModel(
      id: json['id'] ?? 0,
      uuId: json['uu_id'] ?? '',
      totalAmount: (json['total_amount'] ?? 0.0).toDouble(),
      couponCode: json['coupon_code'],
      couponDiscount: (json['coupon_discount'] ?? 0.0).toDouble(),
      discountedTotal: (json['discounted_total'] ?? 0.0).toDouble(),
      deliveryDistanceKm: (json['delivery_distance_km'] ?? 0.0).toDouble(),
      deliveryCharge: (json['delivery_charge'] ?? 0.0).toDouble(),
      grandTotal: (json['grand_total'] ?? 0.0).toDouble(),
      totalItems: json['total_items'] ?? 0,
      paymentMode: json['payment_mode'] ?? '',
      paymentStatus: json['payment_status'] ?? '',
      orderStatus: json['order_status'] ?? '',
      slotStartTime: json['slot_start_time'],
      slotEndTime: json['slot_end_time'],
      deliveryDate: json['delivery_date'],
      createdAt: json['created_at'] ?? '',
      mainCategorySlug: json['main_category_slug'] ?? '',
      items:
          (json['items'] as List<dynamic>?)
              ?.map(
                (e) =>
                    OrderDetailsItemModel.fromJson(e as Map<String, dynamic>),
              )
              .toList() ??
          [],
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

class OrderListResponse {
  final List<OrderListItemModel> orders;

  OrderListResponse({required this.orders});

  factory OrderListResponse.fromJson(Map<String, dynamic> json) {
    return OrderListResponse(
      orders:
          (json['data'] as List<dynamic>?)
              ?.map(
                (e) => OrderListItemModel.fromJson(e as Map<String, dynamic>),
              )
              .toList() ??
          [],
    );
  }
}

class OrderDetailsModel {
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
  final String? deliverySeason;
  final double grandTotal;
  final int totalItems;
  final String paymentMode;
  final String paymentStatus;
  final String orderStatus;
  final String createdAt;
  final String? slotStartTime;
  final String? slotEndTime;
  final String? deliveryDate;
  final OrderDeliveryDetailsModel deliveryDetails;
  final DeliveryBoyModel? deliveryBoy;
  final List<OrderDetailsItemModel> items;
  final List<OrderStatusLogModel> statusLogs;
  final String? customerNote;
  final double? deliveryRating;
  final double? deliveryLatitude;
  final double? deliveryLongitude;
  final String? storeName;
  final String? storeAddress;
  final double? storeLatitude;
  final double? storeLongitude;

  OrderDetailsModel({
    required this.id,
    required this.uuId,
    required this.totalAmount,
    this.couponCode,
    required this.couponDiscount,
    this.walletPointsUsed = 0,
    this.walletDiscountAmount = 0.0,
    required this.discountedTotal,
    required this.deliveryDistanceKm,
    required this.deliveryCharge,
    this.deliverySeason,
    required this.grandTotal,
    required this.totalItems,
    required this.paymentMode,
    required this.paymentStatus,
    required this.orderStatus,
    required this.createdAt,
    this.slotStartTime,
    this.slotEndTime,
    this.deliveryDate,
    required this.deliveryDetails,
    this.deliveryBoy,
    required this.items,
    required this.statusLogs,
    this.customerNote,
    this.deliveryRating,
    this.deliveryLatitude,
    this.deliveryLongitude,
    this.storeName,
    this.storeAddress,
    this.storeLatitude,
    this.storeLongitude,
  });

  factory OrderDetailsModel.fromJson(Map<String, dynamic> json) {
    final data = json['data'] is Map<String, dynamic> ? json['data'] : json;

    final deliveryDetailsJson =
        data['delivery_details'] as Map<String, dynamic>? ?? {};
    final deliveryLat = (data['delivery_latitude'] as num?)?.toDouble() ??
        (deliveryDetailsJson['lat'] as num?)?.toDouble();
    final deliveryLng = (data['delivery_longitude'] as num?)?.toDouble() ??
        (deliveryDetailsJson['lng'] as num?)?.toDouble();

    return OrderDetailsModel(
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
      deliverySeason: data['delivery_season'] as String?,
      grandTotal: (data['grand_total'] as num?)?.toDouble() ?? 0.0,
      totalItems: data['total_items'] ?? 0,
      paymentMode: data['payment_mode'] ?? '',
      paymentStatus: data['payment_status'] ?? '',
      orderStatus: data['order_status'] ?? '',
      createdAt: data['created_at'] ?? '',
      slotStartTime: data['slot_start_time'] as String?,
      slotEndTime: data['slot_end_time'] as String?,
      deliveryDate: data['delivery_date'] as String?,
      deliveryDetails: OrderDeliveryDetailsModel.fromJson(
        deliveryDetailsJson,
        fallbackLat: deliveryLat,
        fallbackLng: deliveryLng,
      ),
      deliveryBoy: data['delivery_boy'] != null &&
              data['delivery_boy'] is Map &&
              (data['delivery_boy'] as Map).isNotEmpty
          ? DeliveryBoyModel.fromJson(
              data['delivery_boy'] as Map<String, dynamic>,
            )
          : null,
      items: (data['items'] as List<dynamic>?)
              ?.map(
                (e) =>
                    OrderDetailsItemModel.fromJson(e as Map<String, dynamic>),
              )
              .toList() ??
          [],
      statusLogs: (data['status_logs'] as List<dynamic>?)
              ?.map(
                (e) => OrderStatusLogModel.fromJson(e as Map<String, dynamic>),
              )
              .toList() ??
          [],
      customerNote: data['customer_note'] as String?,
      deliveryRating: _parseRatingNumber(data['delivery_rating']),
      deliveryLatitude: deliveryLat,
      deliveryLongitude: deliveryLng,
      storeName: data['store_name'] as String?,
      storeAddress: data['store_address'] as String?,
      storeLatitude: (data['store_latitude'] as num?)?.toDouble(),
      storeLongitude: (data['store_longitude'] as num?)?.toDouble(),
    );
  }

  static double? _parseRatingNumber(dynamic val) {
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

class DeliveryBoyModel {
  final int id;
  final String uuId;
  final String name;
  final String phone;
  final String? profileImage;
  final String? vehicleType;
  final String? vehicleNumber;
  final double? currentLatitude;
  final double? currentLongitude;
  final double? rating;

  DeliveryBoyModel({
    required this.id,
    required this.uuId,
    required this.name,
    required this.phone,
    this.profileImage,
    this.vehicleType,
    this.vehicleNumber,
    this.currentLatitude,
    this.currentLongitude,
    this.rating,
  });

  factory DeliveryBoyModel.fromJson(Map<String, dynamic> json) {
    return DeliveryBoyModel(
      id: json['id'] ?? 0,
      uuId: json['uu_id'] ?? '',
      name: json['name']?.toString() ?? '',
      phone: json['phone']?.toString() ?? '',
      profileImage: json['profile_image'] as String?,
      vehicleType: json['vehicle_type'] as String?,
      vehicleNumber: json['vehicle_number'] as String?,
      currentLatitude: (json['current_latitude'] as num?)?.toDouble(),
      currentLongitude: (json['current_longitude'] as num?)?.toDouble(),
      rating: (json['rating'] as num?)?.toDouble(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'uu_id': uuId,
      'name': name,
      'phone': phone,
      'profile_image': profileImage,
      'vehicle_type': vehicleType,
      'vehicle_number': vehicleNumber,
      'current_latitude': currentLatitude,
      'current_longitude': currentLongitude,
      'rating': rating,
    };
  }
}

class OrderDeliveryDetailsModel {
  final String name;
  final String phone;
  final String address;
  final String pincode;
  final double? lat;
  final double? lng;

  OrderDeliveryDetailsModel({
    required this.name,
    required this.phone,
    required this.address,
    required this.pincode,
    this.lat,
    this.lng,
  });

  factory OrderDeliveryDetailsModel.fromJson(
    Map<String, dynamic> json, {
    double? fallbackLat,
    double? fallbackLng,
  }) {
    return OrderDeliveryDetailsModel(
      name: json['name']?.toString() ?? '',
      phone: json['phone']?.toString() ?? '',
      address: json['address']?.toString() ?? '',
      pincode: json['pincode']?.toString() ?? '',
      lat: (json['lat'] as num?)?.toDouble() ?? fallbackLat,
      lng: (json['lng'] as num?)?.toDouble() ?? fallbackLng,
    );
  }
}

class OrderDetailsItemModel {
  final int id;
  final String productName;
  final String variantName;
  final num? variantQty;
  final String? subUomName;
  final String? subUomShortName;
  final num? conversionFactor;
  final String uomName;
  final String? uomShortName;
  final String? unit;
  final String? weight;
  final String? formattedQuantity;
  final int quantity;
  final double price;
  final double totalPrice;
  final List<String> images;
  final double? rating;
  final String? review;

  OrderDetailsItemModel({
    required this.id,
    required this.productName,
    required this.variantName,
    this.variantQty,
    this.subUomName,
    this.subUomShortName,
    this.conversionFactor,
    required this.uomName,
    this.uomShortName,
    this.unit,
    this.weight,
    this.formattedQuantity,
    required this.quantity,
    required this.price,
    required this.totalPrice,
    required this.images,
    this.rating,
    this.review,
  });

  factory OrderDetailsItemModel.fromJson(Map<String, dynamic> json) {
    return OrderDetailsItemModel(
      id: json['item_id'] ?? json['id'] ?? 0,
      productName: json['product_name'] ?? '',
      variantName: json['variant_name'] ?? '',
      variantQty: json['variant_qty'] as num?,
      subUomName: json['sub_uom_name'] as String?,
      subUomShortName: json['sub_uom_short_name'] as String?,
      conversionFactor: json['conversion_factor'] as num?,
      uomName: json['uom_name'] ?? json['unit'] ?? '',
      uomShortName: json['uom_short_name'] as String?,
      unit: json['unit'] as String?,
      weight: json['weight'] as String?,
      formattedQuantity: json['formatted_quantity'] as String?,
      quantity: json['quantity'] ?? 0,
      price: (json['price'] as num?)?.toDouble() ?? 0.0,
      totalPrice: (json['total_price'] as num?)?.toDouble() ?? 0.0,
      images: (json['images'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          [],
      rating: (json['rating'] as num?)?.toDouble(),
      review: json['review'] as String?,
    );
  }

  String get variantDisplay {
    String qtyStr = '';
    if (variantQty != null && variantQty! > 0) {
      qtyStr = variantQty! % 1 == 0
          ? variantQty!.toInt().toString()
          : variantQty!.toString();
    } else if (conversionFactor != null && conversionFactor! > 0) {
      qtyStr = conversionFactor! % 1 == 0
          ? conversionFactor!.toInt().toString()
          : conversionFactor!.toString();
    }

    String unitStr = '';
    if (subUomName != null && subUomName!.trim().isNotEmpty) {
      unitStr = subUomName!.trim();
    } else if (subUomShortName != null && subUomShortName!.trim().isNotEmpty) {
      unitStr = subUomShortName!.trim();
    } else if (variantName.trim().isNotEmpty &&
        variantName.toLowerCase().trim() != 'default') {
      unitStr = variantName.trim();
    } else if (uomShortName != null && uomShortName!.trim().isNotEmpty) {
      unitStr = uomShortName!.trim();
    } else if (uomName.trim().isNotEmpty) {
      unitStr = uomName.trim();
    }

    if (unitStr.toLowerCase() == 'gram') {
      final numVal = double.tryParse(qtyStr) ?? 0;
      unitStr = numVal > 1 ? 'grams' : 'gram';
    } else if (unitStr.toLowerCase() == 'kilogram') {
      unitStr = 'kg';
    }

    if (qtyStr.isNotEmpty && unitStr.isNotEmpty) {
      return '$qtyStr $unitStr';
    } else if (qtyStr.isNotEmpty) {
      return qtyStr;
    } else {
      return unitStr;
    }
  }

  String get displayQuantity {
    final v = variantDisplay;
    if (v.isNotEmpty) {
      if (quantity > 1) {
        return '$quantity x $v';
      }
      return v;
    }

    if (formattedQuantity != null && formattedQuantity!.isNotEmpty) {
      return formattedQuantity!;
    }

    if (quantity > 1) {
      return '$quantity x $uomName'.trim();
    }
    return uomName.isNotEmpty ? uomName : variantName;
  }
}

class OrderStatusLogModel {
  final String? fromStatus;
  final String toStatus;
  final String changedBy;
  final String? note;
  final String createdAt;

  OrderStatusLogModel({
    this.fromStatus,
    required this.toStatus,
    required this.changedBy,
    this.note,
    required this.createdAt,
  });

  factory OrderStatusLogModel.fromJson(Map<String, dynamic> json) {
    return OrderStatusLogModel(
      fromStatus: json['from_status'] as String?,
      toStatus: json['to_status'] ?? '',
      changedBy: json['changed_by'] ?? '',
      note: json['note'] as String?,
      createdAt: json['created_at'] ?? '',
    );
  }
}

class CancelOrderResponseModel {
  final int orderId;
  final String uuId;
  final String fromStatus;
  final String toStatus;
  final String orderStatus;
  final String paymentStatus;

  CancelOrderResponseModel({
    required this.orderId,
    required this.uuId,
    required this.fromStatus,
    required this.toStatus,
    required this.orderStatus,
    required this.paymentStatus,
  });

  factory CancelOrderResponseModel.fromJson(Map<String, dynamic> json) {
    final data = json['data'] ?? {};
    return CancelOrderResponseModel(
      orderId: data['order_id'] ?? 0,
      uuId: data['uu_id'] ?? '',
      fromStatus: data['from_status'] ?? '',
      toStatus: data['to_status'] ?? '',
      orderStatus: data['order_status'] ?? '',
      paymentStatus: data['payment_status'] ?? '',
    );
  }
}
