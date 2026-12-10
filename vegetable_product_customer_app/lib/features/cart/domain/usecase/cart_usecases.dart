import 'package:equatable/equatable.dart';
import 'package:fpdart/fpdart.dart';
import '../../../../core/errors/failures.dart';
import '../../../../core/usecase/usecase.dart';
import '../../../../remote/repositories/repository_impl.dart';
import 'package:vegetable_product_app/remote/models/cart_model/cart_model.dart';
import 'package:vegetable_product_app/remote/models/cart_model/coupon_model.dart';
import 'package:vegetable_product_app/remote/models/checkout_model/checkout_model.dart';

class AddToCartUseCase {
  final Repository repository;

  AddToCartUseCase(this.repository);

  Future<CartResponse> execute(AddToCartParams params) async {
    return await repository.addToCart(params);
  }
}

class AddToCartParams extends Equatable {
  final int productVariantId;
  final int quantity;
  final double lat;
  final double lng;
  final bool isFood;
  final List<int>? addonIds;
  final List<Map<String, dynamic>>? addonData;

  const AddToCartParams({
    required this.productVariantId,
    required this.quantity,
    required this.lat,
    required this.lng,
    this.isFood = false,
    this.addonIds,
    this.addonData,
  });

  @override
  List<Object?> get props => [
        productVariantId,
        quantity,
        lat,
        lng,
        isFood,
        addonIds,
        addonData,
      ];
}

class GetCartListUseCase {
  final Repository repository;

  GetCartListUseCase(this.repository);

  Future<CartResponse> execute(GetCartListParams params) async {
    return await repository.getCartList(params);
  }
}

class GetCartListParams extends Equatable {
  final double lat;
  final double lng;
  final bool isFood;

  const GetCartListParams({
    required this.lat,
    required this.lng,
    required this.isFood,
  });

  @override
  List<Object?> get props => [lat, lng, isFood];
}

class UpdateCartUseCase {
  final Repository repository;

  UpdateCartUseCase(this.repository);

  Future<CartResponse> execute(UpdateCartParams params) async {
    return await repository.updateCart(params);
  }
}

class UpdateCartParams extends Equatable {
  final int cartItemId;
  final int quantity;
  final double lat;
  final double lng;
  final bool isFood;
  final dynamic addonId;
  final dynamic addonData;
  final int? vendorItemId;
  final int? productVariantId;

  const UpdateCartParams({
    required this.cartItemId,
    required this.quantity,
    required this.lat,
    required this.lng,
    required this.isFood,
    this.addonId,
    this.addonData,
    this.vendorItemId,
    this.productVariantId,
  });

  @override
  List<Object?> get props => [
        cartItemId,
        quantity,
        lat,
        lng,
        isFood,
        addonId,
        addonData,
        vendorItemId,
        productVariantId,
      ];
}

class ClearCartUseCase {
  final Repository repository;

  ClearCartUseCase(this.repository);

  Future<CartResponse> execute(ClearCartParams params) async {
    return await repository.clearCart(params);
  }
}

class ClearCartParams extends Equatable {
  final bool isFood;

  const ClearCartParams({required this.isFood});

  @override
  List<Object?> get props => [isFood];
}

class ValidateAddressUseCase {
  final Repository repository;

  ValidateAddressUseCase(this.repository);

  Future<CartResponse> execute(ValidateAddressParams params) async {
    return await repository.validateAddress(params);
  }
}

class ValidateAddressParams extends Equatable {
  final String addressUuid;

  const ValidateAddressParams({required this.addressUuid});

  @override
  List<Object?> get props => [addressUuid];
}

class RemoveCartItemUseCase {
  final Repository repository;

  RemoveCartItemUseCase(this.repository);

  Future<CartResponse> execute(RemoveCartItemParams params) async {
    return await repository.removeCartItem(params);
  }
}

class RemoveCartItemParams extends Equatable {
  final int cartItemId;
  final bool isFood;

  const RemoveCartItemParams({required this.cartItemId, required this.isFood});

  @override
  List<Object?> get props => [cartItemId, isFood];
}

class GetAvailableCouponsUseCase {
  final Repository repository;

  GetAvailableCouponsUseCase(this.repository);

  Future<CouponListResponse> execute(GetAvailableCouponsParams params) async {
    return await repository.getAvailableCoupons(params);
  }
}

class GetAvailableCouponsParams extends Equatable {
  final bool isFood;

  const GetAvailableCouponsParams({this.isFood = false});

  @override
  List<Object?> get props => [isFood];
}

class ApplyCouponUseCase {
  final Repository repository;

  ApplyCouponUseCase(this.repository);

  Future<ApplyCouponResponse> execute(ApplyCouponParams params) async {
    return await repository.applyCoupon(params);
  }
}

class ApplyCouponParams extends Equatable {
  final String couponCode;
  final bool isFood;

  const ApplyCouponParams({required this.couponCode, this.isFood = false});

  @override
  List<Object?> get props => [couponCode, isFood];
}

class RemoveCouponUseCase {
  final Repository repository;

  RemoveCouponUseCase(this.repository);

  Future<ApplyCouponResponse> execute(RemoveCouponParams params) async {
    return await repository.removeCoupon(params);
  }
}

class RemoveCouponParams extends Equatable {
  final bool isFood;

  const RemoveCouponParams({this.isFood = false});

  @override
  List<Object?> get props => [isFood];
}

class ValidateCouponUseCase {
  final Repository repository;

  ValidateCouponUseCase(this.repository);

  Future<ValidateCouponResponse> execute(ValidateCouponParams params) async {
    return await repository.validateCoupon(params);
  }
}

class ValidateCouponParams extends Equatable {
  final String code;
  final bool isFood;

  const ValidateCouponParams({required this.code, this.isFood = false});

  @override
  List<Object?> get props => [code, isFood];
}

class CalculateFoodOrderTotalsParams extends Equatable {
  final int vendorId;
  final String customerUuid;
  final String? couponCode;
  final List<Map<String, dynamic>> items;
  final String? addressUuid;
  final bool useWallet;
  final int applyWalletPoints;

  const CalculateFoodOrderTotalsParams({
    required this.vendorId,
    required this.customerUuid,
    this.couponCode,
    required this.items,
    this.addressUuid,
    this.useWallet = false,
    this.applyWalletPoints = 0,
  });

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> body = {
      "vendor_id": vendorId,
      "customer_uu_id": customerUuid,
      "coupon_code": couponCode ?? "",
      "items": items,
      "use_wallet": useWallet,
      "apply_wallet_points": applyWalletPoints,
    };
    if (addressUuid != null && addressUuid!.isNotEmpty) {
      body["address_uu_id"] = addressUuid;
    }
    return body;
  }

  @override
  List<Object?> get props => [
        vendorId,
        customerUuid,
        couponCode,
        items,
        addressUuid,
        useWallet,
        applyWalletPoints,
      ];
}

class CalculateFoodOrderTotalsUseCase
    implements UseCase<FoodCalculateTotalsResponseModel, CalculateFoodOrderTotalsParams> {
  final Repository repository;

  CalculateFoodOrderTotalsUseCase(this.repository);

  @override
  Future<Either<Failure, FoodCalculateTotalsResponseModel>> call(
      CalculateFoodOrderTotalsParams params) async {
    return await repository.calculateFoodOrderTotals(params);
  }
}
