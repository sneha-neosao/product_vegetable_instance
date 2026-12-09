import 'dart:convert';

class OrderDetailsResponse {
  final int status;
  final String message;
  final OrderDetails? data;

  OrderDetailsResponse({
    required this.status,
    required this.message,
    this.data,
  });

  factory OrderDetailsResponse.fromRawJson(String str) =>
      OrderDetailsResponse.fromJson(json.decode(str));

  String toRawJson() => json.encode(toJson());

  factory OrderDetailsResponse.fromJson(Map<String, dynamic> json) {
    return OrderDetailsResponse(
      status: json["status"] ?? 0,
      message: json["message"] ?? "",
      data: json["data"] != null ? OrderDetails.fromJson(json["data"]) : null,
    );
  }

  Map<String, dynamic> toJson() => {
    "status": status,
    "message": message,
    "data": data?.toJson(),
  };
}

class OrderDetails {
  final int id;
  final String uuId;
  final int? vendorId;
  final num totalAmount;
  final num grandTotal;
  final num platformCharges;
  final num deliveryCharge;
  final num packingCharge;
  final String? couponCode;
  final num couponDiscount;
  final num walletPointsUsed;
  final num walletDiscountAmount;
  final num discountedTotal;
  final double? deliveryDistanceKm;
  final num deliveryBoyCommission;
  final String? deliverySeason;
  final String? platform;
  final String? paymentGateway;
  final String? txnid;
  final String? txndate;
  final String? deliveredAt;
  final int totalItems;
  final String note;
  final String paymentMode;
  final String paymentStatus;
  final String orderStatus;
  final String createdAt;
  final String customerName;
  final String? customerEmail;
  final String customerContact;
  final String slotStartTime;
  final String slotEndTime;
  final String deliveryDate;
  final String? storeName;
  final String? storeAddress;
  final double? storeLatitude;
  final double? storeLongitude;
  final String? restaurantName;
  final String? restaurantAddress;
  final double? restaurantLatitude;
  final double? restaurantLongitude;
  final String? restaurantPhone;
  final PickupDetails? pickupDetails;
  final DeliveryDetails? deliveryDetails;
  final List<Item> items;
  final List<StatusLog> statusLogs;

  OrderDetails({
    required this.id,
    required this.uuId,
    this.vendorId,
    required this.totalAmount,
    required this.grandTotal,
    required this.platformCharges,
    this.deliveryCharge = 0,
    this.packingCharge = 0,
    this.couponCode,
    this.couponDiscount = 0,
    this.walletPointsUsed = 0,
    this.walletDiscountAmount = 0,
    this.discountedTotal = 0,
    this.deliveryDistanceKm,
    this.deliveryBoyCommission = 0,
    this.deliverySeason,
    this.platform,
    this.paymentGateway,
    this.txnid,
    this.txndate,
    this.deliveredAt,
    required this.totalItems,
    required this.note,
    required this.paymentMode,
    required this.paymentStatus,
    required this.orderStatus,
    required this.createdAt,
    required this.customerName,
    this.customerEmail,
    required this.customerContact,
    required this.slotStartTime,
    required this.slotEndTime,
    required this.deliveryDate,
    this.storeName,
    this.storeAddress,
    this.storeLatitude,
    this.storeLongitude,
    this.restaurantName,
    this.restaurantAddress,
    this.restaurantLatitude,
    this.restaurantLongitude,
    this.restaurantPhone,
    this.pickupDetails,
    this.deliveryDetails,
    required this.items,
    required this.statusLogs,
  });

  factory OrderDetails.fromJson(Map<String, dynamic> json) => OrderDetails(
    id: json["id"] ?? 0,
    uuId: json["uu_id"] ?? "",
    vendorId: json["vendor_id"],
    totalAmount: json["total_amount"] ?? 0,
    grandTotal: json["grand_total"] ?? 0,
    platformCharges: json["platform_charges"] ?? 0,
    deliveryCharge: json["delivery_charge"] ?? 0,
    packingCharge: json["packing_charge"] ?? json["packing_charges"] ?? 0,
    couponCode: json["coupon_code"]?.toString(),
    couponDiscount: json["coupon_discount"] ?? 0,
    walletPointsUsed: json["wallet_points_used"] ?? 0,
    walletDiscountAmount: json["wallet_discount_amount"] ?? 0,
    discountedTotal: json["discounted_total"] ?? 0,
    deliveryDistanceKm: (json["delivery_distance_km"] as num?)?.toDouble(),
    deliveryBoyCommission: json["delivery_boy_commission"] ?? 0,
    deliverySeason: json["delivery_season"]?.toString(),
    platform: json["platform"]?.toString(),
    paymentGateway: json["payment_gateway"]?.toString(),
    txnid: json["txnid"]?.toString(),
    txndate: json["txndate"]?.toString(),
    deliveredAt: json["delivered_at"]?.toString(),
    totalItems: json["total_items"] ?? 0,
    note: json["note"] ?? "",
    paymentMode: json["payment_mode"] ?? "",
    paymentStatus: json["payment_status"] ?? "",
    orderStatus: json["order_status"] ?? "",
    createdAt: json["created_at"] ?? "",
    customerName: json["customer_name"] ?? "",
    customerEmail: json["customer_email"],
    customerContact: json["customer_contact"] ?? "",
    slotStartTime: json["slot_start_time"]?.toString() ?? "",
    slotEndTime: json["slot_end_time"]?.toString() ?? "",
    deliveryDate: json["delivery_date"] ?? "",
    storeName: json["store_name"]?.toString(),
    storeAddress: json["store_address"]?.toString(),
    storeLatitude: (json["store_latitude"] as num?)?.toDouble(),
    storeLongitude: (json["store_longitude"] as num?)?.toDouble(),
    restaurantName: json["restaurant_name"]?.toString(),
    restaurantAddress: json["restaurant_address"]?.toString(),
    restaurantLatitude: (json["restaurant_latitude"] as num?)?.toDouble(),
    restaurantLongitude: (json["restaurant_longitude"] as num?)?.toDouble(),
    restaurantPhone: json["restaurant_phone"]?.toString(),
    pickupDetails: json["pickup_details"] != null
        ? PickupDetails.fromJson(json["pickup_details"])
        : null,
    deliveryDetails: json["delivery_details"] != null
        ? DeliveryDetails.fromJson(json["delivery_details"])
        : null,
    items: (json["items"] as List? ?? [])
        .map((x) => Item.fromJson(x ?? {}))
        .toList(),
    statusLogs: (json["status_logs"] as List? ?? [])
        .map((x) => StatusLog.fromJson(x ?? {}))
        .toList(),
  );

  Map<String, dynamic> toJson() => {
    "id": id,
    "uu_id": uuId,
    "vendor_id": vendorId,
    "total_amount": totalAmount,
    "grand_total": grandTotal,
    "platform_charges": platformCharges,
    "delivery_charge": deliveryCharge,
    "packing_charge": packingCharge,
    "coupon_code": couponCode,
    "coupon_discount": couponDiscount,
    "wallet_points_used": walletPointsUsed,
    "wallet_discount_amount": walletDiscountAmount,
    "discounted_total": discountedTotal,
    "delivery_distance_km": deliveryDistanceKm,
    "delivery_boy_commission": deliveryBoyCommission,
    "delivery_season": deliverySeason,
    "platform": platform,
    "payment_gateway": paymentGateway,
    "txnid": txnid,
    "txndate": txndate,
    "delivered_at": deliveredAt,
    "total_items": totalItems,
    "note": note,
    "payment_mode": paymentMode,
    "payment_status": paymentStatus,
    "order_status": orderStatus,
    "created_at": createdAt,
    "customer_name": customerName,
    "customer_email": customerEmail,
    "customer_contact": customerContact,
    "slot_start_time": slotStartTime,
    "slot_end_time": slotEndTime,
    "delivery_date": deliveryDate,
    "store_name": storeName,
    "store_address": storeAddress,
    "store_latitude": storeLatitude,
    "store_longitude": storeLongitude,
    "restaurant_name": restaurantName,
    "restaurant_address": restaurantAddress,
    "restaurant_latitude": restaurantLatitude,
    "restaurant_longitude": restaurantLongitude,
    "restaurant_phone": restaurantPhone,
    "pickup_details": pickupDetails?.toJson(),
    "delivery_details": deliveryDetails?.toJson(),
    "items": items.map((x) => x.toJson()).toList(),
    "status_logs": statusLogs.map((x) => x.toJson()).toList(),
  };
}

class PickupDetails {
  final String pickupType;
  final String name;
  final String address;
  final String? phone;
  final double? latitude;
  final double? longitude;

  PickupDetails({
    required this.pickupType,
    required this.name,
    required this.address,
    this.phone,
    this.latitude,
    this.longitude,
  });

  factory PickupDetails.fromJson(Map<String, dynamic> json) => PickupDetails(
    pickupType: json["pickup_type"] ?? "",
    name: json["name"] ?? "",
    address: json["address"] ?? "",
    phone: json["phone"]?.toString(),
    latitude: (json["latitude"] as num?)?.toDouble(),
    longitude: (json["longitude"] as num?)?.toDouble(),
  );

  Map<String, dynamic> toJson() => {
    "pickup_type": pickupType,
    "name": name,
    "address": address,
    "phone": phone,
    "latitude": latitude,
    "longitude": longitude,
  };
}

class DeliveryDetails {
  final String name;
  final String phone;
  final String address;
  final String pincode;
  final double deliveryLat;
  final double deliveryLng;

  DeliveryDetails({
    required this.name,
    required this.phone,
    required this.address,
    required this.pincode,
    required this.deliveryLat,
    required this.deliveryLng,
  });

  factory DeliveryDetails.fromJson(Map<String, dynamic> json) => DeliveryDetails(
    name: json["name"] ?? "",
    phone: json["phone"] ?? "",
    address: json["address"] ?? "",
    pincode: json["pincode"] ?? "",
    deliveryLat: (json["delivery_lat"] ?? 0).toDouble(),
    deliveryLng: (json["delivery_lng"] ?? 0).toDouble(),
  );

  Map<String, dynamic> toJson() => {
    "name": name,
    "phone": phone,
    "address": address,
    "pincode": pincode,
    "delivery_lat": deliveryLat,
    "delivery_lng": deliveryLng,
  };
}

class Item {
  final int productId;
  final int productVariantId;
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
  final int? itemId;
  final String? vendorItemName;
  final List<String> images;
  final int quantity;
  final num price;
  final num totalPrice;
  final List<AddonData> addonData;

  Item({
    required this.productId,
    required this.productVariantId,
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
    this.itemId,
    this.vendorItemName,
    required this.images,
    required this.quantity,
    required this.price,
    required this.totalPrice,
    this.addonData = const [],
  });

  factory Item.fromJson(Map<String, dynamic> json) => Item(
    productId: json["product_id"] ?? 0,
    productVariantId: json["product_variant_id"] ?? 0,
    productName: (json["product_name"] ?? json["vendor_item_name"] ?? json["item_name"] ?? json["name"] ?? "").toString(),
    variantName: (json["variant_name"] ?? "").toString(),
    variantQty: json["variant_qty"],
    subUomName: json["sub_uom_name"]?.toString(),
    subUomShortName: json["sub_uom_short_name"]?.toString(),
    conversionFactor: json["conversion_factor"],
    uomName: (json["uom_name"] ?? "").toString(),
    uomShortName: json["uom_short_name"]?.toString(),
    unit: json["unit"]?.toString(),
    weight: json["weight"]?.toString(),
    formattedQuantity: json["formatted_quantity"]?.toString(),
    itemId: json["item_id"],
    vendorItemName: (json["vendor_item_name"] ?? json["product_name"] ?? json["item_name"] ?? json["name"])?.toString(),
    images: (json["images"] as List? ?? []).map((x) => x.toString()).toList(),
    quantity: json["quantity"] ?? 0,
    price: json["price"] ?? 0,
    totalPrice: json["total_price"] ?? 0,
    addonData: (json["addon_data"] as List? ?? [])
        .map((x) => AddonData.fromJson(x ?? {}))
        .toList(),
  );

  String get displayName {
    if (vendorItemName != null && vendorItemName!.isNotEmpty) return vendorItemName!;
    if (productName.isNotEmpty) return productName;
    return '';
  }

  /// Formatted variant quantity and sub UOM string (e.g. "250 Gram" or "260 Gram")
  String get itemVariantDisplay {
    if (variantQty != null && subUomName != null && subUomName!.trim().isNotEmpty) {
      final qtyStr = (variantQty! % 1 == 0) ? variantQty!.toInt().toString() : variantQty!.toString();
      return '$qtyStr ${subUomName!.trim()}';
    } else if (variantQty != null && subUomShortName != null && subUomShortName!.trim().isNotEmpty) {
      final qtyStr = (variantQty! % 1 == 0) ? variantQty!.toInt().toString() : variantQty!.toString();
      return '$qtyStr ${subUomShortName!.trim()}';
    } else if (variantQty != null && uomName.trim().isNotEmpty) {
      final qtyStr = (variantQty! % 1 == 0) ? variantQty!.toInt().toString() : variantQty!.toString();
      return '$qtyStr ${uomName.trim()}';
    } else {
      return [
        if (variantName.isNotEmpty) variantName,
        if (uomName.isNotEmpty) uomName,
      ].join(' • ');
    }
  }

  Map<String, dynamic> toJson() => {
    "product_id": productId,
    "product_variant_id": productVariantId,
    "product_name": productName,
    "variant_name": variantName,
    "variant_qty": variantQty,
    "sub_uom_name": subUomName,
    "sub_uom_short_name": subUomShortName,
    "conversion_factor": conversionFactor,
    "uom_name": uomName,
    "uom_short_name": uomShortName,
    "unit": unit,
    "weight": weight,
    "formatted_quantity": formattedQuantity,
    "item_id": itemId,
    "vendor_item_name": vendorItemName,
    "images": images,
    "quantity": quantity,
    "price": price,
    "total_price": totalPrice,
    "addon_data": addonData.map((x) => x.toJson()).toList(),
  };
}

class AddonData {
  final int id;
  final String uuId;
  final String categoryTitle;
  final String subCategoryTitle;
  final num price;

  AddonData({
    required this.id,
    required this.uuId,
    required this.categoryTitle,
    required this.subCategoryTitle,
    required this.price,
  });

  factory AddonData.fromJson(Map<String, dynamic> json) => AddonData(
    id: json["id"] ?? 0,
    uuId: json["uu_id"] ?? "",
    categoryTitle: json["category_title"] ?? "",
    subCategoryTitle: json["sub_category_title"] ?? "",
    price: json["price"] ?? 0,
  );

  Map<String, dynamic> toJson() => {
    "id": id,
    "uu_id": uuId,
    "category_title": categoryTitle,
    "sub_category_title": subCategoryTitle,
    "price": price,
  };
}

class StatusLog {
  final String? fromStatus;
  final String toStatus;
  final String changedBy;
  final String note;
  final String createdAt;

  StatusLog({
    this.fromStatus,
    required this.toStatus,
    required this.changedBy,
    required this.note,
    required this.createdAt,
  });

  factory StatusLog.fromJson(Map<String, dynamic> json) => StatusLog(
    fromStatus: json["from_status"],
    toStatus: json["to_status"] ?? "",
    changedBy: json["changed_by"] ?? "",
    note: json["note"] ?? "",
    createdAt: json["created_at"] ?? "",
  );

  Map<String, dynamic> toJson() => {
    "from_status": fromStatus,
    "to_status": toStatus,
    "changed_by": changedBy,
    "note": note,
    "created_at": createdAt,
  };
}
