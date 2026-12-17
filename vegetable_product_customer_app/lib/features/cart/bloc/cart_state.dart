import 'package:vegetable_product_app/remote/models/cart_model/cart_model.dart';
import 'package:vegetable_product_app/remote/models/cart_model/coupon_model.dart';

import './cart_event.dart';

abstract class CartState {
  CartData? get cartData => null;
}

class CartInitial extends CartState {}

class CartLoading extends CartState {
  @override
  final CartData? cartData;
  CartLoading({this.cartData});
}

class CartLoaded extends CartState {
  @override
  final CartData cartData;
  CartLoaded(this.cartData);
}

class CartActionSuccess extends CartState {
  final String message;
  @override
  final CartData? cartData;
  CartActionSuccess(this.message, {this.cartData});
}

class CartError extends CartState {
  final String message;
  @override
  final CartData? cartData;
  CartError(this.message, {this.cartData});
}

class CartConflictError extends CartState {
  final String message;
  final AddToCartEvent pendingEvent;
  final bool isFood;
  @override
  final CartData? cartData;

  CartConflictError({
    required this.message,
    required this.pendingEvent,
    required this.isFood,
    this.cartData,
  });
}

// --- Coupon States ---

class CouponsLoaded extends CartState {
  final List<CouponModel> coupons;
  CouponsLoaded(this.coupons);
}

class CouponActionSuccess extends CartState {
  final String message;
  final ApplyCouponData? data;
  @override
  final CartData? cartData;
  CouponActionSuccess(this.message, {this.data, this.cartData});
}

class CouponValidationSuccess extends CartState {
  final ApplyCouponData data;
  CouponValidationSuccess(this.data);
}
