import 'dart:convert';

abstract class CartEvent {}

class AddToCartEvent extends CartEvent {
  final int productVariantId;
  final int quantity;
  final double lat;
  final double lng;
  final List<int>? addonIds;
  final List<Map<String, dynamic>>? addonData;

  AddToCartEvent({
    required this.productVariantId,
    required this.quantity,
    required this.lat,
    required this.lng,
    this.addonIds,
    this.addonData,
  });
}

class GetCartListEvent extends CartEvent {
  final double lat;
  final double lng;

  GetCartListEvent({required this.lat, required this.lng});
}

class UpdateCartEvent extends CartEvent {
  final int cartItemId;
  final int quantity;
  final double lat;
  final double lng;
  final dynamic addonId;
  final dynamic addonData;
  final int? vendorItemId;
  final int? productVariantId;
  final List<int>? addonIds;
  final List<Map<String, dynamic>>? addonDataList;

  UpdateCartEvent({
    required this.cartItemId,
    required this.quantity,
    required this.lat,
    required this.lng,
    dynamic addonId,
    dynamic addonData,
    this.vendorItemId,
    this.productVariantId,
    this.addonIds,
    this.addonDataList,
  })  : addonId = addonId ??
            (addonIds != null && addonIds.isNotEmpty ? addonIds : null),
        addonData = addonData ??
            (addonDataList != null && addonDataList.isNotEmpty
                ? addonDataList
                : null);
}

class ClearCartEvent extends CartEvent {
  final bool isSilent;
  ClearCartEvent({this.isSilent = false});
}

class ClearCartAndRetryAddEvent extends CartEvent {
  final AddToCartEvent pendingEvent;
  ClearCartAndRetryAddEvent(this.pendingEvent);
}

class RestoreExistingCartEvent extends CartEvent {}

class ValidateAddressEvent extends CartEvent {
  final String addressUuid;
  ValidateAddressEvent(this.addressUuid);
}

class RemoveCartItemEvent extends CartEvent {
  final int cartItemId;
  RemoveCartItemEvent(this.cartItemId);
}

class EditCartItemCustomizationEvent extends CartEvent {
  final int oldCartItemId;
  final int productVariantId;
  final int quantity;
  final double lat;
  final double lng;
  final List<int>? addonIds;
  final List<Map<String, dynamic>>? addonData;

  EditCartItemCustomizationEvent({
    required this.oldCartItemId,
    required this.productVariantId,
    required this.quantity,
    required this.lat,
    required this.lng,
    this.addonIds,
    this.addonData,
  });
}

class LoadCartFromLocal extends CartEvent {}

// --- Coupon Events ---

class FetchAvailableCouponsEvent extends CartEvent {}

class ApplyCouponEvent extends CartEvent {
  final String couponCode;
  ApplyCouponEvent(this.couponCode);
}

class RemoveCouponEvent extends CartEvent {}

class ValidateCouponEvent extends CartEvent {
  final String couponCode;
  ValidateCouponEvent(this.couponCode);
}

class CalculateFoodOrderTotalsEvent extends CartEvent {
  final int vendorId;
  final String customerUuid;
  final String? couponCode;
  final List<Map<String, dynamic>> items;
  final String? addressUuid;
  final bool useWallet;
  final int applyWalletPoints;

  CalculateFoodOrderTotalsEvent({
    required this.vendorId,
    required this.customerUuid,
    this.couponCode,
    required this.items,
    this.addressUuid,
    this.useWallet = false,
    this.applyWalletPoints = 0,
  });
}
