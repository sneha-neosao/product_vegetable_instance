import 'dart:convert';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:vegetable_product_app/remote/models/cart_model/cart_model.dart';
import '../../../core/utils/logger.dart';
import '../domain/usecase/cart_usecases.dart';
import './cart_event.dart';
import './cart_state.dart';
import '../../../core/storage/secure_storage.dart';
import '../../../core/storage/food_cart_db.dart';
import '../../../core/api/api/api_exception.dart';
import '../../../core/utils/location_service.dart';
import '../../../config/injector_conf.dart';
import '../../wallet/bloc/wallet_bloc.dart';
import '../../wallet/bloc/wallet_event.dart';
import '../../wallet/bloc/wallet_state.dart';

class CartBloc extends Bloc<CartEvent, CartState> {
  final bool isFood;
  final AddToCartUseCase addToCartUseCase;
  final GetCartListUseCase getCartListUseCase;
  final UpdateCartUseCase updateCartUseCase;
  final ClearCartUseCase clearCartUseCase;
  final ValidateAddressUseCase validateAddressUseCase;
  final RemoveCartItemUseCase removeCartItemUseCase;
  
  final GetAvailableCouponsUseCase getAvailableCouponsUseCase;
  final ApplyCouponUseCase applyCouponUseCase;
  final RemoveCouponUseCase removeCouponUseCase;
  final ValidateCouponUseCase validateCouponUseCase;
  final CalculateFoodOrderTotalsUseCase? calculateFoodOrderTotalsUseCase;
  
  CartData? _cachedCart;
  CartData? get cachedCart => _cachedCart;

  void resetCachedCart() {
    _cachedCart = CartData(items: [], totalItems: 0);
  }

  CartBloc({
    this.isFood = false,
    required this.addToCartUseCase,
    required this.getCartListUseCase,
    required this.updateCartUseCase,
    required this.clearCartUseCase,
    required this.validateAddressUseCase,
    required this.removeCartItemUseCase,
    required this.getAvailableCouponsUseCase,
    required this.applyCouponUseCase,
    required this.removeCouponUseCase,
    required this.validateCouponUseCase,
    this.calculateFoodOrderTotalsUseCase,
  }) : super(CartInitial()) {
    on<AddToCartEvent>(_onAddToCart);
    on<GetCartListEvent>(_onGetCartList);
    on<UpdateCartEvent>(_onUpdateCart);
    on<ClearCartEvent>(_onClearCart);
    on<ClearCartAndRetryAddEvent>(_onClearCartAndRetryAdd);
    on<RestoreExistingCartEvent>(_onRestoreExistingCart);
    on<ValidateAddressEvent>(_onValidateAddress);
    on<RemoveCartItemEvent>(_onRemoveCartItem);
    on<EditCartItemCustomizationEvent>(_onEditCartItemCustomization);
    on<LoadCartFromLocal>(_onLoadLocalCart);
    on<FetchAvailableCouponsEvent>(_onFetchAvailableCoupons);
    on<ApplyCouponEvent>(_onApplyCoupon);
    on<RemoveCouponEvent>(_onRemoveCoupon);
    on<ValidateCouponEvent>(_onValidateCoupon);
    on<CalculateFoodOrderTotalsEvent>(onCalculateFoodOrderTotals);

    logger.i('🛒 CartBloc: Initialised — loading cart from local storage');
    add(LoadCartFromLocal());
  }

  Future<void> _onLoadLocalCart(
    LoadCartFromLocal event,
    Emitter<CartState> emit,
  ) async {
    logger.i('📂 CartBloc: Loading local cart data from SecureStorage');
    final localData = await SecureStorage.getCartData(isFood: isFood);
    if (localData != null && localData.isNotEmpty) {
      try {
        final cartResponse = CartResponse.fromJson(jsonDecode(localData));
        if (cartResponse.data != null) {
          final itemCount = cartResponse.data!.items?.length ?? 0;
          logger.i(
            '📂 CartBloc: Local cart loaded — $itemCount item(s), grandTotal=₹${cartResponse.data!.grandTotal}',
          );
          _cachedCart = cartResponse.data!;
          emit(CartLoaded(cartResponse.data!));
        }
      } catch (e) {
        logger.e('📂 CartBloc: Failed to parse local cart — $e');
      }
    }
  }

  CartData? _mergeCartData(CartData? current, CartData? incoming, {int? removedVariantId}) {
    if (incoming == null) return current;
    if (current == null) return incoming;

    final List<CartItem> updatedItems = List<CartItem>.from(current.items ?? []);

    final List<CartItem> incomingItems = incoming.items ?? 
        (incoming.item != null ? [incoming.item!] : []);

    for (final incItem in incomingItems) {
      final index = updatedItems.indexWhere((item) {
        if (item.id > 0 && incItem.id > 0 && item.id == incItem.id) return true;
        if (item.productVariantId > 0 && incItem.productVariantId > 0 && item.productVariantId == incItem.productVariantId) return true;
        if (item.vendorItemId != null && incItem.vendorItemId != null && item.vendorItemId!.isNotEmpty && item.vendorItemId == incItem.vendorItemId) return true;
        return false;
      });
      if (index >= 0) {
        if (incItem.quantity > 0) {
          updatedItems[index] = incItem;
        } else {
          updatedItems.removeAt(index);
        }
      } else if (incItem.quantity > 0) {
        updatedItems.add(incItem);
      }
    }

    if (removedVariantId != null) {
      updatedItems.removeWhere((item) =>
          item.productVariantId == removedVariantId ||
          item.id == removedVariantId ||
          (item.vendorItemId != null && item.vendorItemId == removedVariantId.toString()));
    }

    return CartData(
      cartId: incoming.cartId ?? current.cartId,
      productVariantId: incoming.productVariantId ?? current.productVariantId,
      cartItemId: incoming.cartItemId ?? current.cartItemId,
      quantity: incoming.quantity ?? current.quantity,
      price: incoming.price ?? current.price,
      totalPrice: incoming.totalPrice ?? current.totalPrice,
      totalAmount: incoming.totalAmount ?? current.totalAmount,
      productsTotal: incoming.productsTotal ?? current.productsTotal,
      grandTotal: incoming.grandTotal ?? current.grandTotal,
      totalItems: incoming.totalItems ?? current.totalItems,
      deliveryInfo: incoming.deliveryInfo ?? current.deliveryInfo,
      item: incoming.item ?? current.item,
      items: updatedItems,
      couponCode: incoming.couponCode ?? current.couponCode,
      couponType: incoming.couponType ?? current.couponType,
      discountAmount: incoming.discountAmount ?? current.discountAmount,
      discountedTotal: incoming.discountedTotal ?? current.discountedTotal,
      walletPointsUsed: incoming.walletPointsUsed,
      walletDiscountAmount: incoming.walletDiscountAmount,
      appliedWalletPoints: incoming.appliedWalletPoints,
      mrpTotal: incoming.mrpTotal ?? current.mrpTotal,
      productDiscount: incoming.productDiscount ?? current.productDiscount,
      taxAmount: incoming.taxAmount ?? current.taxAmount,
      packingCharge: incoming.packingCharge ?? current.packingCharge,
      platformCharges: incoming.platformCharges ?? current.platformCharges,
    );
  }

  Future<void> _resetAppliedWallet() async {
    try {
      await SecureStorage.saveAppliedWalletPoints(0);
      if (getIt.isRegistered<WalletBloc>()) {
        final wallet = getIt<WalletBloc>();
        final walletState = wallet.state;
        if (walletState is WalletDataState &&
            (walletState.applyStatus == WalletApplyStatus.applied || walletState.appliedPoints > 0)) {
          wallet.add(RemoveWalletPoints());
        }
      }
    } catch (e) {
      logger.w('⚠️ CartBloc: Could not reset wallet on cart change: $e');
    }
  }

  Future<void> _onAddToCart(
    AddToCartEvent event,
    Emitter<CartState> emit,
  ) async {
    logger.i(
      '🛒 CartBloc: AddToCart — variantId=${event.productVariantId}, qty=${event.quantity}, lat=${event.lat}, lng=${event.lng}',
    );
    if (_cachedCart == null) {
      if (state is CartLoaded) {
        _cachedCart = (state as CartLoaded).cartData;
      } else if (state is CartActionSuccess && (state as CartActionSuccess).cartData != null) {
        _cachedCart = (state as CartActionSuccess).cartData;
      } else {
        final localData = await SecureStorage.getCartData(isFood: isFood);
        if (localData != null && localData.isNotEmpty) {
          try {
            final cartResponse = CartResponse.fromJson(jsonDecode(localData));
            if (cartResponse.data != null) {
              _cachedCart = cartResponse.data!;
            }
          } catch (_) {}
        }
      }
    }
    emit(CartLoading(cartData: _cachedCart));
    try {
      final response = await addToCartUseCase.execute(
        AddToCartParams(
          productVariantId: event.productVariantId,
          quantity: event.quantity,
          lat: event.lat,
          lng: event.lng,
          isFood: isFood,
          addonIds: event.addonIds,
          addonData: event.addonData,
        ),
      );
      if (response.status == 200) {
        logger.i('✅ CartBloc: Item added to cart successfully');
        await _resetAppliedWallet();
        _cachedCart = _mergeCartData(_cachedCart, response.data);
        emit(CartActionSuccess(response.message, cartData: _cachedCart));
        add(GetCartListEvent(lat: event.lat, lng: event.lng));
      } else {
        if (_isCartConflictError(response.message)) {
          emit(CartConflictError(
            message: response.message,
            pendingEvent: event,
            isFood: isFood,
            cartData: _cachedCart,
          ));
        } else {
          emit(CartError(response.message, cartData: _cachedCart));
        }
      }
    } catch (e) {
      String errorMsg = e.toString();
      if (errorMsg.startsWith('Exception: ')) {
        errorMsg = errorMsg.substring(11).trim();
      }
      if (_isCartConflictError(errorMsg)) {
        emit(CartConflictError(
          message: errorMsg,
          pendingEvent: event,
          isFood: isFood,
          cartData: _cachedCart,
        ));
      } else {
        emit(CartError(errorMsg, cartData: _cachedCart));
      }
    }
  }

  bool _isCartConflictError(String message) {
    final lower = message.toLowerCase();
    return lower.contains('another restaurant') ||
        lower.contains('clear your cart') ||
        lower.contains('items from another') ||
        lower.contains('different restaurant') ||
        lower.contains('reset your cart') ||
        lower.contains('reset cart') ||
        lower.contains('replace cart') ||
        lower.contains('another vendor') ||
        lower.contains('different vendor') ||
        lower.contains('conflict');
  }

  Future<void> _onGetCartList(
    GetCartListEvent event,
    Emitter<CartState> emit,
  ) async {
    if (state is CartInitial) {
      final localData = await SecureStorage.getCartData(isFood: isFood);
      if (localData != null && localData.isNotEmpty) {
        try {
          final cartResponse = CartResponse.fromJson(jsonDecode(localData));
          if (cartResponse.data != null) {
            _cachedCart = cartResponse.data!;
            emit(CartLoaded(cartResponse.data!));
          }
        } catch (_) {}
      }
    }

    emit(CartLoading(cartData: _cachedCart));
    try {
      final response = await getCartListUseCase.execute(
        GetCartListParams(
          lat: event.lat,
          lng: event.lng,
          isFood: isFood,
        ),
      );
      if (response.status == 200 && response.data != null) {
        _cachedCart = response.data!;
        emit(CartLoaded(response.data!));
      } else if (response.status == 404) {
        _cachedCart = CartData(items: [], totalItems: 0);
        emit(CartLoaded(_cachedCart!));
      } else {
        emit(CartError(response.message, cartData: _cachedCart));
      }
    } catch (e) {
      if (e is NotFoundException || e.toString().contains('404')) {
        _cachedCart = CartData(items: [], totalItems: 0);
        emit(CartLoaded(_cachedCart!));
      } else {
        emit(CartError(e.toString(), cartData: _cachedCart));
      }
    }
  }

  Future<void> _onUpdateCart(
    UpdateCartEvent event,
    Emitter<CartState> emit,
  ) async {
    try {
      final response = await updateCartUseCase.execute(
        UpdateCartParams(
          cartItemId: event.cartItemId,
          quantity: event.quantity,
          lat: event.lat,
          lng: event.lng,
          isFood: isFood,
          addonId: event.addonId ?? event.addonIds,
          addonData: event.addonData ?? event.addonDataList,
          vendorItemId: event.vendorItemId,
          productVariantId: event.productVariantId,
        ),
      );
      if (response.status == 200 && response.data != null) {
        await _resetAppliedWallet();
        _cachedCart = _mergeCartData(_cachedCart, response.data);
        emit(CartActionSuccess(response.message, cartData: _cachedCart));
        add(GetCartListEvent(lat: event.lat, lng: event.lng));
      } else {
        emit(CartError(response.message, cartData: _cachedCart));
      }
    } catch (e) {
      emit(CartError(e.toString(), cartData: _cachedCart));
    }
  }

  Future<void> _onClearCart(
    ClearCartEvent event,
    Emitter<CartState> emit,
  ) async {
    if (!event.isSilent) {
      emit(CartLoading(cartData: _cachedCart));
    }
    // Always clear local data and cache immediately
    await _resetAppliedWallet();
    await SecureStorage.deleteCartData(isFood: isFood);
    await SecureStorage.saveCartData('', isFood: isFood);
    if (isFood) {
      await SecureStorage.saveSelectedCouponCode('');
      await SecureStorage.saveAppliedWalletPoints(0);
      await SecureStorage.saveSelectedVendorUuid('');
      await SecureStorage.saveSelectedVendorName('');
      await SecureStorage.saveSelectedVendorImage('');
      try {
        await FoodCartDb.instance.clearCart();
      } catch (_) {}
    }
    _cachedCart = CartData(items: [], totalItems: 0);

    try {
      final response = await clearCartUseCase.execute(ClearCartParams(isFood: isFood));
      if (response.status == 200) {
        _cachedCart = response.data ?? CartData(items: [], totalItems: 0);
        if (event.isSilent) {
          emit(CartLoaded(_cachedCart!));
        } else {
          emit(CartActionSuccess(response.message, cartData: _cachedCart));
        }
      } else {
        if (event.isSilent) {
          emit(CartLoaded(_cachedCart!));
        } else {
          emit(CartError(response.message, cartData: _cachedCart));
        }
      }
    } catch (e) {
      if (event.isSilent) {
        emit(CartLoaded(_cachedCart!));
      } else {
        emit(CartError(e.toString(), cartData: _cachedCart));
      }
    }
  }

  Future<void> _onClearCartAndRetryAdd(
    ClearCartAndRetryAddEvent event,
    Emitter<CartState> emit,
  ) async {
    emit(CartLoading(cartData: null));
    try {
      await clearCartUseCase.execute(ClearCartParams(isFood: isFood));
      await _resetAppliedWallet();
      await SecureStorage.deleteCartData(isFood: isFood);
      await SecureStorage.saveCartData('', isFood: isFood);
      if (isFood) {
        await SecureStorage.saveSelectedCouponCode('');
        await SecureStorage.saveAppliedWalletPoints(0);
        await SecureStorage.saveSelectedVendorUuid('');
        await SecureStorage.saveSelectedVendorName('');
        await SecureStorage.saveSelectedVendorImage('');
        try {
          await FoodCartDb.instance.clearCart();
        } catch (_) {}
      }
      _cachedCart = CartData(items: []);
      await _onAddToCart(event.pendingEvent, emit);
    } catch (e) {
      emit(CartError(e.toString(), cartData: _cachedCart));
    }
  }

  Future<void> _onRestoreExistingCart(
    RestoreExistingCartEvent event,
    Emitter<CartState> emit,
  ) async {
    CartData? cartToRestore = _cachedCart;
    if (cartToRestore == null ||
        !((cartToRestore.items?.isNotEmpty ?? false) || (cartToRestore.totalItems ?? 0) > 0)) {
      final localData = await SecureStorage.getCartData(isFood: isFood);
      if (localData != null && localData.isNotEmpty) {
        try {
          final cartResponse = CartResponse.fromJson(jsonDecode(localData));
          if (cartResponse.data != null &&
              ((cartResponse.data!.items?.isNotEmpty ?? false) ||
                  (cartResponse.data!.totalItems ?? 0) > 0)) {
            cartToRestore = cartResponse.data!;
            _cachedCart = cartToRestore;
          }
        } catch (_) {}
      }
    }

    if (cartToRestore != null &&
        ((cartToRestore.items?.isNotEmpty ?? false) || (cartToRestore.totalItems ?? 0) > 0)) {
      _cachedCart = cartToRestore;
      emit(CartLoaded(cartToRestore));
    } else if (_cachedCart != null) {
      emit(CartLoaded(_cachedCart!));
    }
  }

  Future<void> _onValidateAddress(
    ValidateAddressEvent event,
    Emitter<CartState> emit,
  ) async {
    emit(CartLoading(cartData: _cachedCart));
    try {
      final response = await validateAddressUseCase.execute(ValidateAddressParams(addressUuid: event.addressUuid));
      if (response.status == 200) {
        _cachedCart = response.data;
        emit(CartActionSuccess(response.message, cartData: response.data));
      } else {
        emit(CartError(response.message, cartData: _cachedCart));
      }
    } catch (e) {
      emit(CartError(e.toString(), cartData: _cachedCart));
    }
  }

  Future<void> _onRemoveCartItem(
    RemoveCartItemEvent event,
    Emitter<CartState> emit,
  ) async {
    try {
      int? removedVariantId;
      if (_cachedCart != null && _cachedCart!.items != null) {
        final match = _cachedCart!.items!.firstWhere(
          (item) =>
              item.id == event.cartItemId ||
              item.productVariantId == event.cartItemId ||
              (item.vendorItemId != null && item.vendorItemId == event.cartItemId.toString()),
          orElse: () => CartItem(
            id: 0,
            productVariantId: 0,
            quantity: 0,
            price: 0,
            totalPrice: 0,
            variantUuId: '',
            sellingPrice: 0,
            actualPrice: 0,
            subUomName: '',
            subUomShortName: '',
            conversionFactor: 0,
            uomName: '',
            uomShortName: '',
          ),
        );
        if (match.productVariantId > 0) {
          removedVariantId = match.productVariantId;
        } else if (match.id > 0) {
          removedVariantId = match.id;
        } else if (match.vendorItemId != null) {
          removedVariantId = int.tryParse(match.vendorItemId!);
        }
      }

      final response = await removeCartItemUseCase.execute(
        RemoveCartItemParams(cartItemId: event.cartItemId, isFood: isFood),
      );
      if (response.status == 200) {
        await _resetAppliedWallet();
        _cachedCart = _mergeCartData(_cachedCart, response.data, removedVariantId: removedVariantId);
        emit(CartActionSuccess(response.message, cartData: _cachedCart));
        final loc = locationService.locationNotifier.value;
        add(GetCartListEvent(lat: loc?.lat ?? 0.0, lng: loc?.lng ?? 0.0));
      } else {
        emit(CartError(response.message, cartData: _cachedCart));
      }
    } catch (e) {
      emit(CartError(e.toString(), cartData: _cachedCart));
    }
  }

  Future<void> _onEditCartItemCustomization(
    EditCartItemCustomizationEvent event,
    Emitter<CartState> emit,
  ) async {
    emit(CartLoading(cartData: _cachedCart));
    try {
      final response = await updateCartUseCase.execute(
        UpdateCartParams(
          cartItemId: event.oldCartItemId,
          quantity: event.quantity,
          lat: event.lat,
          lng: event.lng,
          isFood: isFood,
          addonId: event.addonIds,
          addonData: event.addonData,
          vendorItemId: isFood ? event.productVariantId : null,
          productVariantId: !isFood ? event.productVariantId : null,
        ),
      );

      if (response.status == 200 && response.data != null) {
        await _resetAppliedWallet();
        _cachedCart = _mergeCartData(_cachedCart, response.data);
        emit(CartActionSuccess(response.message, cartData: _cachedCart));
      } else {
        emit(CartError(response.message, cartData: _cachedCart));
      }
      add(GetCartListEvent(lat: event.lat, lng: event.lng));
    } catch (e) {
      emit(CartError(e.toString(), cartData: _cachedCart));
      add(GetCartListEvent(lat: event.lat, lng: event.lng));
    }
  }

  Future<void> _onFetchAvailableCoupons(
    FetchAvailableCouponsEvent event,
    Emitter<CartState> emit,
  ) async {
    emit(CartLoading(cartData: _cachedCart));
    try {
      final response = await getAvailableCouponsUseCase.execute(
        GetAvailableCouponsParams(isFood: isFood),
      );
      if (response.status == 200 && response.data != null) {
        emit(CouponsLoaded(response.data!));
      } else {
        emit(CartError(response.message, cartData: _cachedCart));
      }
    } catch (e) {
      emit(CartError(e.toString(), cartData: _cachedCart));
    }
  }

  Future<void> _onApplyCoupon(
    ApplyCouponEvent event,
    Emitter<CartState> emit,
  ) async {
    emit(CartLoading(cartData: _cachedCart));
    try {
      final response = await applyCouponUseCase.execute(
        ApplyCouponParams(couponCode: event.couponCode, isFood: isFood),
      );
      if (response.status == 200) {
        await SecureStorage.saveSelectedCouponCode(event.couponCode);
        if (_cachedCart != null) {
          _cachedCart = CartData(
            cartId: _cachedCart!.cartId,
            productVariantId: _cachedCart!.productVariantId,
            cartItemId: _cachedCart!.cartItemId,
            quantity: _cachedCart!.quantity,
            price: _cachedCart!.price,
            totalPrice: _cachedCart!.totalPrice,
            totalAmount: _cachedCart!.totalAmount,
            productsTotal: response.data?.productsTotal ?? _cachedCart!.productsTotal,
            grandTotal: _cachedCart!.grandTotal,
            totalItems: _cachedCart!.totalItems,
            deliveryInfo: _cachedCart!.deliveryInfo,
            item: _cachedCart!.item,
            items: _cachedCart!.items,
            couponCode: event.couponCode,
            couponType: response.data?.couponType ?? _cachedCart!.couponType,
            discountAmount: response.data?.discountAmount ?? _cachedCart!.discountAmount,
            discountedTotal: response.data?.discountedTotal ?? _cachedCart!.discountedTotal,
            walletPointsUsed: _cachedCart!.walletPointsUsed,
            walletDiscountAmount: _cachedCart!.walletDiscountAmount,
            appliedWalletPoints: _cachedCart!.appliedWalletPoints,
            mrpTotal: _cachedCart!.mrpTotal,
            productDiscount: _cachedCart!.productDiscount,
            taxAmount: _cachedCart!.taxAmount,
            packingCharge: _cachedCart!.packingCharge,
            platformCharges: _cachedCart!.platformCharges,
            autoAssignMode: _cachedCart!.autoAssignMode,
            walletSettings: _cachedCart!.walletSettings,
          );
        }
        emit(CouponActionSuccess(response.message, data: response.data));
      } else {
        emit(CartError(response.message, cartData: _cachedCart));
      }
    } catch (e) {
      emit(CartError(e.toString(), cartData: _cachedCart));
    }
  }

  Future<void> _onRemoveCoupon(
    RemoveCouponEvent event,
    Emitter<CartState> emit,
  ) async {
    emit(CartLoading(cartData: _cachedCart));
    try {
      final response = await removeCouponUseCase.execute(
        RemoveCouponParams(isFood: isFood),
      );
      if (response.status == 200) {
        await SecureStorage.saveSelectedCouponCode('');
        if (_cachedCart != null) {
          _cachedCart = CartData(
            cartId: _cachedCart!.cartId,
            productVariantId: _cachedCart!.productVariantId,
            cartItemId: _cachedCart!.cartItemId,
            quantity: _cachedCart!.quantity,
            price: _cachedCart!.price,
            totalPrice: _cachedCart!.totalPrice,
            totalAmount: _cachedCart!.totalAmount,
            productsTotal: _cachedCart!.productsTotal,
            grandTotal: _cachedCart!.grandTotal,
            totalItems: _cachedCart!.totalItems,
            deliveryInfo: _cachedCart!.deliveryInfo,
            item: _cachedCart!.item,
            items: _cachedCart!.items,
            couponCode: null,
            couponType: null,
            discountAmount: 0.0,
            discountedTotal: response.data?.discountedTotal ?? _cachedCart!.discountedTotal,
            walletPointsUsed: _cachedCart!.walletPointsUsed,
            walletDiscountAmount: _cachedCart!.walletDiscountAmount,
            appliedWalletPoints: _cachedCart!.appliedWalletPoints,
            mrpTotal: _cachedCart!.mrpTotal,
            productDiscount: _cachedCart!.productDiscount,
            taxAmount: _cachedCart!.taxAmount,
            packingCharge: _cachedCart!.packingCharge,
            platformCharges: _cachedCart!.platformCharges,
            autoAssignMode: _cachedCart!.autoAssignMode,
            walletSettings: _cachedCart!.walletSettings,
          );
        }
        emit(CouponActionSuccess(response.message, data: response.data));
      } else {
        emit(CartError(response.message, cartData: _cachedCart));
      }
    } catch (e) {
      emit(CartError(e.toString(), cartData: _cachedCart));
    }
  }

  Future<void> _onValidateCoupon(
    ValidateCouponEvent event,
    Emitter<CartState> emit,
  ) async {
    emit(CartLoading(cartData: _cachedCart));
    try {
      final response = await validateCouponUseCase.execute(
        ValidateCouponParams(code: event.couponCode, isFood: isFood),
      );
      if (response.status == 200 && response.data != null) {
        emit(CouponValidationSuccess(response.data!));
      } else {
        emit(CartError("Failed to validate coupon", cartData: _cachedCart));
      }
    } catch (e) {
      emit(CartError(e.toString(), cartData: _cachedCart));
    }
  }

  Future<void> onCalculateFoodOrderTotals(
    CalculateFoodOrderTotalsEvent event,
    Emitter<CartState> emit,
  ) async {
    if (calculateFoodOrderTotalsUseCase == null) return;
    logger.i('🧮 CartBloc: Calculating food order totals (vendorId=${event.vendorId})');
    emit(CartLoading(cartData: _cachedCart));
    try {
      final params = CalculateFoodOrderTotalsParams(
        vendorId: event.vendorId,
        customerUuid: event.customerUuid,
        couponCode: event.couponCode,
        items: event.items,
        addressUuid: event.addressUuid,
        useWallet: event.useWallet,
        applyWalletPoints: event.applyWalletPoints,
      );
      final result = await calculateFoodOrderTotalsUseCase!(params);
      result.fold(
        (failure) {
          logger.e('❌ CartBloc: Calculate totals failed: ${failure.message}');
          emit(CartError(failure.message, cartData: _cachedCart));
        },
        (response) {
          if (response.data != null) {
            logger.i('✅ CartBloc: Calculated totals success: grandTotal=₹${response.data!.grandTotal}');
            if (_cachedCart != null) {
              _cachedCart = _cachedCart!.copyWithTotals(
                totals: response.data!,
                couponCode: event.couponCode,
                appliedWalletPoints: event.applyWalletPoints,
              );
            }
            if (_cachedCart != null) {
              emit(CartLoaded(_cachedCart!));
            } else {
              emit(CartActionSuccess(response.message));
            }
          } else {
            emit(CartError(response.message, cartData: _cachedCart));
          }
        },
      );
    } catch (e) {
      logger.e('❌ CartBloc: Calculate totals exception: $e');
      emit(CartError(e.toString(), cartData: _cachedCart));
    }
  }
}
