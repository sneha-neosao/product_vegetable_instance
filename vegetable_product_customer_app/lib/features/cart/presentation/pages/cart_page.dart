import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter/services.dart'; // Make sure this is imported
import 'package:go_router/go_router.dart';
import 'package:vegetable_product_app/core/storage/secure_storage.dart';
import 'package:vegetable_product_app/core/storage/food_cart_db.dart';
import 'package:vegetable_product_app/features/cart/bloc/cart_bloc.dart';
import 'package:vegetable_product_app/features/cart/bloc/food_cart_bloc.dart';
import 'package:vegetable_product_app/features/cart/bloc/cart_event.dart';
import 'package:vegetable_product_app/features/cart/bloc/cart_state.dart';

import '../../../../widgets/custom_bottom_nav_bar.dart';
import '../../../../core/utils/logger.dart';
import '../../../../core/utils/location_service.dart';
import '../../../../widgets/shimmer_placeholder.dart';

import 'package:vegetable_product_app/remote/models/cart_model/cart_model.dart'
    as model;
import 'package:vegetable_product_app/core/utils/snackbar_utils.dart';

import '../../../../core/utils/responsive_utils.dart';
import '../../../../core/utils/network_images.dart';
import './coupon_page.dart';

import 'package:vegetable_product_app/features/restaurant_details/widget/customization_bottom_sheet.dart';
import 'package:vegetable_product_app/remote/datasource/auth_remote_datasource.dart';
import 'package:vegetable_product_app/features/restaurant_details/domain/usecase/restaurant_details_usecases.dart';
import 'package:vegetable_product_app/features/address/bloc/address_bloc.dart';
import 'package:vegetable_product_app/features/address/bloc/address_event.dart';
import 'package:vegetable_product_app/features/address/bloc/address_state.dart';
import 'package:vegetable_product_app/features/checkout/bloc/checkout_bloc.dart';
import 'package:vegetable_product_app/features/checkout/bloc/checkout_event.dart';
import 'package:vegetable_product_app/features/checkout/bloc/checkout_state.dart';
import 'package:vegetable_product_app/remote/models/address_model/address_model.dart';
import 'package:vegetable_product_app/remote/models/checkout_model/checkout_model.dart';
import 'package:vegetable_product_app/config/injector_conf.dart';
import 'package:vegetable_product_app/routes/app_route_path.dart';
import 'package:vegetable_product_app/features/cart/data/cart_data.dart';
import 'package:vegetable_product_app/features/wallet/bloc/wallet_bloc.dart';
import 'package:vegetable_product_app/features/wallet/bloc/wallet_event.dart';
import 'package:vegetable_product_app/features/wallet/bloc/wallet_state.dart';
import 'package:vegetable_product_app/features/orders/bloc/food_order_bloc.dart';
import 'package:vegetable_product_app/features/orders/bloc/food_order_event.dart';
import 'package:vegetable_product_app/features/orders/bloc/food_order_state.dart';
import 'package:vegetable_product_app/core/services/payment_orchestrator_service.dart';
import 'package:flutter_animate/flutter_animate.dart';

class CartPage extends StatefulWidget {
  final bool isFood;
  const CartPage({super.key, this.isFood = false});

  @override
  State<CartPage> createState() => _CartPageState();
}

class _CartPageState extends State<CartPage> {
  final GlobalKey _billDetailsKey = GlobalKey();
  model.CartData? _lastKnownCartData;
  int? _updatingCartItemId;

  String? selectedPaymentMethod;
  PaymentGatewayType _activePaymentGateway = PaymentGatewayType.phonepe;
  String? selectedSlotUuid;
  String? selectedSlotLabel;
  AddressModel? selectedAddress;
  OrderSettingsModel? _orderSettings;
  List<SlotModel>? _cachedSlots;
  bool _isOrderPlaced = false;
  int _appliedWalletPoints = 0;
  String? _appliedCouponCode;
  bool _isApplyWalletDialogOpen = false;

  late CheckoutBloc _checkoutBloc;
  late WalletBloc _walletBloc;
  late CartBloc _cartBloc;
  FoodOrderBloc? _foodOrderBloc;
  final TextEditingController _customerNoteController = TextEditingController();

  bool _isInitialFetchInProgress = true;
  bool _hasStartedLoading = false;
  bool _isCalculatingTotals = false;

  Future<void> _triggerCalculateTotals() async {
    final cart = _lastKnownCartData;
    if (cart == null || cart.items == null || cart.items!.isEmpty) return;
    if (!_isFoodCart(cart)) return;

    if (_isCalculatingTotals) {
      logger.d(
        'ℹ️ CartPage: Calculate totals already in progress, skipping duplicate call',
      );
      return;
    }

    _isCalculatingTotals = true;

    try {
      int vendorId = 0;
      final List<Map<String, dynamic>> itemsList = [];

      for (var item in cart.items!) {
        if (vendorId == 0 && item.vendorItem != null) {
          vendorId = item.vendorItem!.vendorId ?? 0;
        }

        final int itemId =
            int.tryParse(item.vendorItemId ?? '') ??
            (item.productVariantId > 0 ? item.productVariantId : item.id);

        final Map<String, dynamic> itemMap = {
          "vendor_item_id": itemId,
          "quantity": item.quantity,
        };

        if (item.currentAddonIds.isNotEmpty) {
          itemMap["addon_id"] = item.currentAddonIds;
        }

        if (item.addonData.isNotEmpty) {
          itemMap["addon_data"] = item.addonData
              .map((e) => e.toJson())
              .toList();
        }

        itemsList.add(itemMap);
      }

      if (vendorId == 0) {
        vendorId = await FoodCartDb.instance.getVendorId();
      }

      final customerUuid =
          await SecureStorage.getCustomerUuid() ??
          "16b33cd8-a38a-4462-a575-c8b1938ab438";

      final storedCouponCode = await SecureStorage.getSelectedCouponCode();
      final String? appliedCouponCode =
          (_appliedCouponCode != null && _appliedCouponCode!.trim().isNotEmpty)
          ? _appliedCouponCode!.trim()
          : (storedCouponCode != null && storedCouponCode.trim().isNotEmpty)
          ? storedCouponCode.trim()
          : (_appliedCouponCode == null)
          ? null
          : (cart.couponCode != null && cart.couponCode!.trim().isNotEmpty)
          ? cart.couponCode!.trim()
          : null;

      final walletPoints = await SecureStorage.getAppliedWalletPoints();
      final addressUuid =
          selectedAddress?.uuId ?? selectedAddress?.id?.toString();

      _cartBloc.add(
        CalculateFoodOrderTotalsEvent(
          vendorId: vendorId,
          customerUuid: customerUuid,
          couponCode: appliedCouponCode,
          items: itemsList,
          addressUuid: addressUuid,
          useWallet: walletPoints > 0,
          applyWalletPoints: walletPoints,
        ),
      );
    } catch (e) {
      _isCalculatingTotals = false;
      logger.e('❌ CartPage: Error preparing calculate totals: $e');
    }
  }

  @override
  void initState() {
    super.initState();
    _cartBloc = context.read<CartBloc>();
    final cartState = _cartBloc.state;
    if (cartState is CartLoaded) {
      _lastKnownCartData = cartState.cartData;
    } else if (cartState is CartActionSuccess && cartState.cartData != null) {
      _lastKnownCartData = cartState.cartData;
    } else if (cartState is CartLoading && cartState.cartData != null) {
      _lastKnownCartData = cartState.cartData;
    } else if (cartState is CartError && cartState.cartData != null) {
      _lastKnownCartData = cartState.cartData;
    }

    final loc = locationService.locationNotifier.value;
    selectedPaymentMethod = 'COD (Cash on Delivery)';
    context.read<CartBloc>().add(
      GetCartListEvent(lat: loc?.lat ?? 0.0, lng: loc?.lng ?? 0.0),
    );
    PaymentOrchestratorService.instance.initCashfreeCallbacks(
      onPaymentVerify: (orderId) {
        logger.i('💳 CartPage: Cashfree payment verified for orderId=$orderId');
      },
      onPaymentError: (result) {
        logger.w('⚠️ CartPage: Cashfree payment error: ${result.message}');
      },
    );

    _checkoutBloc = getIt<CheckoutBloc>()..add(LoadCheckoutDataEvent());
    _walletBloc = getIt<WalletBloc>()..add(FetchWalletSummary());
    try {
      _foodOrderBloc = context.read<FoodOrderBloc>();
    } catch (_) {
      try {
        _foodOrderBloc = getIt<FoodOrderBloc>();
      } catch (_) {}
    }
    context.read<AddressBloc>().add(FetchAddressList());

    SecureStorage.getAppliedWalletPoints().then((pts) {
      if (mounted && pts > 0) {
        setState(() => _appliedWalletPoints = pts);
      }
    });

    SecureStorage.getSelectedCouponCode().then((code) {
      if (mounted && code != null && code.trim().isNotEmpty) {
        setState(() => _appliedCouponCode = code.trim());
      }
    });

    locationService.locationNotifier.addListener(_onLocationChanged);
    _loadInitialSelectedAddress();

    logger.i('🛒 CartPage: Opened — fetching cart, checkout, and address data');
  }

  @override
  void dispose() {
    locationService.locationNotifier.removeListener(_onLocationChanged);
    _checkoutBloc.close();
    _customerNoteController.dispose();
    super.dispose();
  }

  AddressModel? _findSelectedAddress(
    List<AddressModel> addresses, {
    String? targetUuid,
  }) {
    if (addresses.isEmpty) return null;

    // 1. Try matching with targetUuid or current selectedAddress UUID / ID
    final uuidToMatch =
        targetUuid ?? selectedAddress?.uuId ?? selectedAddress?.id?.toString();
    if (uuidToMatch != null && uuidToMatch.trim().isNotEmpty) {
      final String trimmed = uuidToMatch.trim();
      for (final a in addresses) {
        if (a.uuId != null && a.uuId!.trim() == trimmed) return a;
        if (a.id != null && a.id.toString() == trimmed) return a;
      }
    }

    // 2. Try matching with active location in locationService:
    final currentLoc = locationService.locationNotifier.value;
    if (currentLoc != null) {
      // Coordinate proximity check (within ~0.002 deg ≈ 200m)
      for (final a in addresses) {
        if (a.lat != null && a.lng != null) {
          final latDiff = (a.lat! - currentLoc.lat).abs();
          final lngDiff = (a.lng! - currentLoc.lng).abs();
          if (latDiff < 0.002 && lngDiff < 0.002) {
            return a;
          }
        }
      }

      // Match by label (Home, Office, etc.)
      if (currentLoc.label != null && currentLoc.label!.trim().isNotEmpty) {
        final locLabel = currentLoc.label!.trim().toLowerCase();
        for (final a in addresses) {
          if (a.label.trim().toLowerCase() == locLabel) {
            return a;
          }
        }
      }

      // Match by addressLine
      if (currentLoc.address.trim().isNotEmpty) {
        final locAddr = currentLoc.address.trim().toLowerCase();
        for (final a in addresses) {
          if (a.addressLine.trim().toLowerCase() == locAddr) {
            return a;
          }
        }
      }
    }

    // 3. Fallback to default address
    for (final a in addresses) {
      if (a.isDefault) return a;
    }

    // 4. Fallback to first address
    return addresses.first;
  }

  Future<void> _loadInitialSelectedAddress() async {
    final savedUuid = await SecureStorage.getSelectedAddressUuid();
    if (!mounted) return;
    final addressState = context.read<AddressBloc>().state;
    if (addressState is AddressLoaded && addressState.addresses.isNotEmpty) {
      final chosen = _findSelectedAddress(
        addressState.addresses,
        targetUuid: savedUuid,
      );
      if (chosen != null && mounted) {
        setState(() {
          selectedAddress = chosen;
        });
        logger.i(
          '🛒 CartPage: Initialized selectedAddress to "${chosen.label}" (${chosen.addressLine})',
        );
      }
    }
  }

  void _onLocationChanged() {
    if (!mounted) return;
    _checkoutBloc.add(LoadCheckoutDataEvent());
    final addressState = context.read<AddressBloc>().state;
    if (addressState is AddressLoaded && addressState.addresses.isNotEmpty) {
      SecureStorage.getSelectedAddressUuid().then((savedUuid) {
        final chosen = _findSelectedAddress(
          addressState.addresses,
          targetUuid: savedUuid,
        );
        if (chosen != null && mounted && chosen != selectedAddress) {
          setState(() {
            selectedAddress = chosen;
          });
          logger.i(
            '🛒 CartPage: Location changed - updated selectedAddress to "${chosen.label}"',
          );
        }
      });
    }
  }

  bool _isAutoAssign(OrderSettingsModel? settings, [model.CartData? cartData]) {
    if (settings != null) {
      if (settings.isAutoAssign) return true;
      if (settings.isSlotWise) return false;
    }
    final mode =
        (settings?.mode ??
                settings?.autoAssignMode ??
                cartData?.autoAssignMode ??
                _lastKnownCartData?.autoAssignMode ??
                '')
            .trim()
            .toLowerCase();
    if (mode.contains('auto')) return true;
    if (mode.contains('slot')) return false;
    return false;
  }

  bool _isSlotWise(OrderSettingsModel? settings, [model.CartData? cartData]) {
    if (settings != null && settings.isSlotWise) return true;
    final mode =
        (settings?.mode ??
                settings?.autoAssignMode ??
                cartData?.autoAssignMode ??
                _lastKnownCartData?.autoAssignMode ??
                '')
            .trim()
            .toLowerCase();
    return mode.contains('slot');
  }

  bool _isFoodCart([model.CartData? cartData]) {
    final items = cartData?.items ?? _lastKnownCartData?.items;
    if (items != null && items.isNotEmpty) {
      return items.any(
        (it) =>
            it.vendorItem != null ||
            (it.cuisineType != null && it.cuisineType!.isNotEmpty) ||
            (it.foodType != null && it.foodType!.isNotEmpty) ||
            it.addonData.isNotEmpty ||
            (it.vendorItemId != null && it.productVariantId == 0),
      );
    }
    return widget.isFood;
  }

  Color _themePrimary([model.CartData? cartData]) =>
      _isFoodCart(cartData) ? const Color(0xFFFF6600) : const Color(0xFF2E7D32);

  Color _themeLightBg([model.CartData? cartData]) =>
      _isFoodCart(cartData) ? const Color(0xFFFFF3E0) : const Color(0xFFEAF7EE);

  Color _themeAppliedBg([model.CartData? cartData]) =>
      _isFoodCart(cartData) ? const Color(0xFFFFEDD5) : const Color(0xFFDCFCE7);

  Color _themeAppliedText([model.CartData? cartData]) =>
      _isFoodCart(cartData) ? const Color(0xFFC2410C) : const Color(0xFF166534);

  Color _themeTintBg([model.CartData? cartData]) =>
      _isFoodCart(cartData) ? const Color(0xFFFFF7ED) : const Color(0xFFF0FDF4);

  Color _themeBorder([model.CartData? cartData]) =>
      _isFoodCart(cartData) ? const Color(0xFFFFCC80) : const Color(0xFFC8E6C9);

  List<Color> _themeGradient([model.CartData? cartData]) =>
      _isFoodCart(cartData)
      ? const [Color(0xFFFF9933), Color(0xFFFF6600)]
      : const [Color(0xFF43A047), Color(0xFF2E7D32)];

  int _calculateEffectiveWalletPointsUsed(
    model.CartData cartData,
    WalletDataState walletData,
  ) {
    if (cartData.walletPointsUsed != null && cartData.walletPointsUsed! > 0) {
      return cartData.walletPointsUsed!;
    }
    if (walletData.appliedPoints > 0) {
      return walletData.appliedPoints;
    }
    return _appliedWalletPoints;
  }

  double _calculateEffectiveWalletDiscount(
    model.CartData cartData,
    WalletDataState walletData,
  ) {
    final bool cartSaysWalletApplied =
        (cartData.walletPointsUsed != null && cartData.walletPointsUsed! > 0) ||
        (cartData.walletDiscountAmount != null &&
            cartData.walletDiscountAmount! > 0);

    final bool isWalletApplied;
    if (walletData.applyStatus == WalletApplyStatus.failed) {
      isWalletApplied = false;
    } else if (walletData.applyStatus == WalletApplyStatus.applied) {
      isWalletApplied = true;
    } else {
      isWalletApplied = cartSaysWalletApplied || _appliedWalletPoints > 0;
    }

    if (!isWalletApplied) return 0.0;

    final double orderTotal =
        cartData.productsTotal ?? cartData.totalAmount ?? 0.0;
    final double limitPercent = _getEffectiveLimitPercent(cartData, walletData);
    final double maxAllowedRupees = orderTotal > 0
        ? (orderTotal * (limitPercent / 100.0))
        : 0.0;

    if (cartData.walletDiscountAmount != null &&
        cartData.walletDiscountAmount! > 0) {
      return maxAllowedRupees > 0
          ? cartData.walletDiscountAmount!.clamp(0.0, maxAllowedRupees)
          : cartData.walletDiscountAmount!;
    }
    if (walletData.appliedRupees > 0) {
      return maxAllowedRupees > 0
          ? walletData.appliedRupees.clamp(0.0, maxAllowedRupees)
          : walletData.appliedRupees;
    }
    final int points = _calculateEffectiveWalletPointsUsed(
      cartData,
      walletData,
    );
    if (points > 0) {
      final int avail = walletData.summary?.walletBalancePoints ?? 0;
      final double availRs = walletData.summary?.walletBalanceRupees ?? 0.0;
      final double rate = (avail > 0 && availRs > 0) ? (availRs / avail) : 0.20;
      final double rawDiscount = points * rate;
      final double maxDiscount = maxAllowedRupees > 0
          ? maxAllowedRupees
          : (orderTotal > 0 ? orderTotal : rawDiscount);
      return rawDiscount.clamp(
        0.0,
        maxDiscount > 0 ? maxDiscount : rawDiscount,
      );
    }
    return 0.0;
  }

  void _removeAppliedWalletOnCartChange() {
    final walletState = _walletBloc.state;
    final walletData = walletState is WalletDataState
        ? walletState
        : const WalletDataState();
    final bool isWalletApplied =
        walletData.applyStatus == WalletApplyStatus.applied ||
        _appliedWalletPoints > 0 ||
        (_lastKnownCartData?.walletPointsUsed != null &&
            _lastKnownCartData!.walletPointsUsed! > 0) ||
        (_lastKnownCartData?.walletDiscountAmount != null &&
            _lastKnownCartData!.walletDiscountAmount! > 0);

    if (isWalletApplied) {
      logger.i(
        '🔄 CartPage: Cart changed, automatically removing applied wallet points',
      );
      setState(() {
        _appliedWalletPoints = 0;
      });
      SecureStorage.saveAppliedWalletPoints(0);
      _walletBloc.add(RemoveWalletPoints());
    }
  }

  bool _didCartItemsChange(model.CartData? oldCart, model.CartData newCart) {
    if (oldCart == null) return false;
    final oldItems = oldCart.items ?? [];
    final newItems = newCart.items ?? [];
    if (oldItems.isEmpty && newItems.isEmpty) return false;
    if (oldItems.length != newItems.length) return true;
    for (int i = 0; i < oldItems.length; i++) {
      if (oldItems[i].id != newItems[i].id ||
          oldItems[i].quantity != newItems[i].quantity ||
          oldItems[i].productVariantId != newItems[i].productVariantId) {
        return true;
      }
    }
    return false;
  }

  double _getEffectiveLimitPercent([
    model.CartData? cartData,
    WalletDataState? walletData,
  ]) {
    final cart = cartData ?? _lastKnownCartData;
    if (cart?.walletSettings?.maxUsagePercent != null &&
        cart!.walletSettings!.maxUsagePercent > 0) {
      return cart.walletSettings!.maxUsagePercent;
    }
    final wallet =
        walletData ??
        (_walletBloc.state is WalletDataState
            ? _walletBloc.state as WalletDataState
            : null);
    if (wallet?.summary?.walletSettings?.maxUsagePercent != null &&
        wallet!.summary!.walletSettings!.maxUsagePercent > 0) {
      return wallet.summary!.walletSettings!.maxUsagePercent;
    }
    if (wallet?.summary?.walletUsageLimitPercent != null &&
        wallet!.summary!.walletUsageLimitPercent > 0) {
      return wallet.summary!.walletUsageLimitPercent;
    }
    return 100.0;
  }

  double _getEffectivePerPointAmount([
    model.CartData? cartData,
    WalletDataState? walletData,
  ]) {
    final cart = cartData ?? _lastKnownCartData;
    if (cart?.walletSettings?.perPointAmount != null &&
        cart!.walletSettings!.perPointAmount > 0) {
      return cart.walletSettings!.perPointAmount;
    }
    final wallet =
        walletData ??
        (_walletBloc.state is WalletDataState
            ? _walletBloc.state as WalletDataState
            : null);
    if (wallet?.summary?.walletSettings?.perPointAmount != null &&
        wallet!.summary!.walletSettings!.perPointAmount > 0) {
      return wallet.summary!.walletSettings!.perPointAmount;
    }
    final avail = wallet?.summary?.walletBalancePoints ?? 0;
    final availRs = wallet?.summary?.walletBalanceRupees ?? 0.0;
    if (avail > 0 && availRs > 0) {
      return availRs / avail;
    }
    return 1.0;
  }

  double _calculateEffectiveToPay(
    model.CartData cartData,
    WalletDataState walletData,
  ) {
    double baseTotal = cartData.grandTotal ?? 0.0;
    if (baseTotal <= 0.0) {
      final itemsTotal = cartData.productsTotal ?? cartData.totalAmount ?? 0.0;
      final deliveryFee = cartData.deliveryInfo?.deliveryCharge ?? 0.0;
      final packingFee = cartData.packingCharge ?? 0.0;
      final platformFee = cartData.platformCharges ?? 0.0;
      final couponDiscount = cartData.discountAmount ?? 0.0;
      baseTotal =
          (itemsTotal + deliveryFee + packingFee + platformFee - couponDiscount)
              .clamp(0.0, double.infinity);
    }

    final bool backendDeductedWallet =
        (cartData.walletDiscountAmount != null &&
        cartData.walletDiscountAmount! > 0);
    if (backendDeductedWallet) {
      return baseTotal;
    }
    final double walletDiscount = _calculateEffectiveWalletDiscount(
      cartData,
      walletData,
    );
    return (baseTotal - walletDiscount).clamp(0.0, double.infinity);
  }

  // ── Combined Offers & Wallet Card ────────────────────────────────────────

  Widget _buildOffersAndWalletCard(
    BuildContext context,
    model.CartData cartData, {
    bool isLoading = false,
  }) {
    final String cartCouponCode = cartData.couponCode?.trim() ?? '';
    final String stateCouponCode = _appliedCouponCode?.trim() ?? '';
    final String displayCouponCode = cartCouponCode.isNotEmpty
        ? cartCouponCode
        : stateCouponCode;
    final bool isCouponApplied = displayCouponCode.isNotEmpty;

    final bool cartSaysWalletApplied =
        (cartData.walletPointsUsed != null && cartData.walletPointsUsed! > 0) ||
        (cartData.walletDiscountAmount != null &&
            cartData.walletDiscountAmount! > 0);

    return BlocBuilder<WalletBloc, WalletState>(
      bloc: _walletBloc,
      builder: (context, walletState) {
        final walletData = walletState is WalletDataState
            ? walletState
            : const WalletDataState();
        final int availablePoints =
            walletData.summary?.walletBalancePoints ?? 0;
        final bool isWalletEnabled =
            cartData.walletSettings?.isEnabled ??
            walletData.summary?.walletSettings?.isEnabled ??
            false;

        final bool isWalletApplied;
        if (walletData.applyStatus == WalletApplyStatus.failed) {
          isWalletApplied = false;
        } else if (walletData.applyStatus == WalletApplyStatus.applied) {
          isWalletApplied = true;
        } else {
          isWalletApplied = cartSaysWalletApplied || _appliedWalletPoints > 0;
        }

        final int pointsUsed = _calculateEffectiveWalletPointsUsed(
          cartData,
          walletData,
        );
        final double walletDiscount = _calculateEffectiveWalletDiscount(
          cartData,
          walletData,
        );

        return Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16.w),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.05),
                spreadRadius: 1,
                blurRadius: 10,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            children: [
              // 1. Coupon Row
              Material(
                color: isCouponApplied
                    ? _themeTintBg(cartData)
                    : Colors.transparent,
                child: InkWell(
                  onTap: isCouponApplied
                      ? null
                      : () async {
                          logger.i('🎟️ CartPage: User tapped "Apply Coupon"');
                          final String? selectedCode =
                              await Navigator.push<String?>(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => BlocProvider.value(
                                    value: context.read<CartBloc>(),
                                    child: const CouponPage(),
                                  ),
                                ),
                              );
                          if (selectedCode != null &&
                              selectedCode.trim().isNotEmpty &&
                              mounted) {
                            setState(() {
                              _appliedCouponCode = selectedCode.trim();
                            });
                            await SecureStorage.saveSelectedCouponCode(
                              selectedCode.trim(),
                            );
                            // CartBloc listener already triggered calculate totals on CouponActionSuccess,
                            // avoiding duplicate cart/list or calculate totals calls.
                          }
                        },
                  child: Padding(
                    padding: EdgeInsets.symmetric(
                      horizontal: 16.w,
                      vertical: 14.h,
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Row(
                            children: [
                              Container(
                                padding: EdgeInsets.all(7.w),
                                decoration: BoxDecoration(
                                  color: isCouponApplied
                                      ? _themeAppliedBg(cartData)
                                      : _themeLightBg(cartData),
                                  shape: BoxShape.circle,
                                ),
                                child: Icon(
                                  isCouponApplied
                                      ? Icons.check_circle_rounded
                                      : Icons.local_offer_outlined,
                                  color: _themePrimary(cartData),
                                  size: 18.sp,
                                ),
                              ),
                              SizedBox(width: 12.w),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      isCouponApplied
                                          ? "'$displayCouponCode' applied"
                                          : 'Apply Coupon',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 14.5.sp,
                                        fontWeight: FontWeight.w700,
                                        color: isCouponApplied
                                            ? _themeAppliedText(cartData)
                                            : const Color(0xFF1E242B),
                                      ),
                                    ),
                                    if (isCouponApplied &&
                                        (cartData.discountAmount ?? 0) > 0) ...[
                                      SizedBox(height: 2.h),
                                      isLoading
                                          ? ShimmerPlaceholder.rounded(
                                              height: 12,
                                              width: 90,
                                            )
                                          : Text(
                                              "₹${cartData.discountAmount?.toStringAsFixed(2)} savings active",
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: TextStyle(
                                                fontSize: 12.sp,
                                                fontWeight: FontWeight.w600,
                                                color: _themePrimary(cartData),
                                              ),
                                            ),
                                    ] else if (!isCouponApplied) ...[
                                      SizedBox(height: 2.h),
                                      Text(
                                        "Save more with coupons & offers",
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 11.5.sp,
                                          fontWeight: FontWeight.w500,
                                          color: const Color(0xFF64748B),
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                        SizedBox(width: 8.w),
                        if (isCouponApplied)
                          TextButton(
                            onPressed: () async {
                              logger.w(
                                '🗑️ CartPage: User tapped "Remove Coupon"',
                              );
                              setState(() {
                                _appliedCouponCode = null;
                              });
                              await SecureStorage.saveSelectedCouponCode('');
                              if (context.mounted) {
                                context.read<CartBloc>().add(
                                  RemoveCouponEvent(),
                                );
                              }
                            },
                            style: TextButton.styleFrom(
                              padding: EdgeInsets.symmetric(
                                horizontal: 10.w,
                                vertical: 4.h,
                              ),
                              minimumSize: Size.zero,
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            ),
                            child: Text(
                              'Remove',
                              style: TextStyle(
                                fontSize: 13.5.sp,
                                fontWeight: FontWeight.w700,
                                color: Colors.red.shade600,
                              ),
                            ),
                          )
                        else
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                'Select',
                                style: TextStyle(
                                  fontSize: 13.sp,
                                  fontWeight: FontWeight.w700,
                                  color: _themePrimary(cartData),
                                ),
                              ),
                              SizedBox(width: 4.w),
                              Icon(
                                Icons.arrow_forward_ios_rounded,
                                size: 11.sp,
                                color: _themePrimary(cartData),
                              ),
                            ],
                          ),
                      ],
                    ),
                  ),
                ),
              ),

              if (isWalletEnabled) ...[
                Divider(color: Colors.grey.shade100, height: 1, thickness: 1),

                // 2. Wallet Row
                Material(
                  color: isWalletApplied
                      ? _themeTintBg(cartData)
                      : Colors.transparent,
                  child: InkWell(
                    onTap: (isWalletApplied || availablePoints <= 0)
                        ? null
                        : () =>
                              _showApplyWalletDialog(context, availablePoints),
                    child: Padding(
                      padding: EdgeInsets.symmetric(
                        horizontal: 16.w,
                        vertical: 14.h,
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Row(
                              children: [
                                Container(
                                  padding: EdgeInsets.all(7.w),
                                  decoration: BoxDecoration(
                                    color: isWalletApplied
                                        ? _themeAppliedBg(cartData)
                                        : _themeLightBg(cartData),
                                    shape: BoxShape.circle,
                                  ),
                                  child: Icon(
                                    isWalletApplied
                                        ? Icons.account_balance_wallet_rounded
                                        : Icons.account_balance_wallet_outlined,
                                    color: _themePrimary(cartData),
                                    size: 18.sp,
                                  ),
                                ),
                                SizedBox(width: 12.w),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        isWalletApplied
                                            ? (pointsUsed > 0
                                                  ? "Wallet Points Applied ($pointsUsed pts)"
                                                  : "Wallet Points Applied")
                                            : 'Use Wallet Points',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 14.5.sp,
                                          fontWeight: FontWeight.w700,
                                          color: isWalletApplied
                                              ? _themeAppliedText(cartData)
                                              : const Color(0xFF1E242B),
                                        ),
                                      ),
                                      SizedBox(height: 2.h),
                                      if (isWalletApplied && walletDiscount > 0)
                                        isLoading
                                            ? ShimmerPlaceholder.rounded(
                                                height: 12,
                                                width: 90,
                                              )
                                            : Text(
                                                "₹${walletDiscount.toStringAsFixed(2)} discount active",
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: TextStyle(
                                                  fontSize: 12.sp,
                                                  fontWeight: FontWeight.w600,
                                                  color: _themePrimary(
                                                    cartData,
                                                  ),
                                                ),
                                              )
                                      else
                                        Builder(
                                          builder: (_) {
                                            final double availRs =
                                                walletData
                                                    .summary
                                                    ?.walletBalanceRupees ??
                                                0.0;
                                            final String rsFormatted =
                                                (availRs ==
                                                    availRs.roundToDouble())
                                                ? availRs.toInt().toString()
                                                : availRs.toStringAsFixed(1);
                                            final double perPointAmt =
                                                _getEffectivePerPointAmount(
                                                  cartData,
                                                  walletData,
                                                );
                                            final String ppFormatted =
                                                (perPointAmt ==
                                                    perPointAmt.roundToDouble())
                                                ? perPointAmt.toInt().toString()
                                                : perPointAmt.toStringAsFixed(
                                                    2,
                                                  );
                                            return Text.rich(
                                              TextSpan(
                                                children: [
                                                  TextSpan(
                                                    text:
                                                        'Available: $availablePoints Pts',
                                                    style: TextStyle(
                                                      fontSize: 11.5.sp,
                                                      fontWeight:
                                                          FontWeight.w600,
                                                      color: const Color(
                                                        0xFF1E242B,
                                                      ),
                                                    ),
                                                  ),
                                                  TextSpan(
                                                    text:
                                                        ' (Worth ₹$rsFormatted)',
                                                    style: TextStyle(
                                                      fontSize: 11.sp,
                                                      fontWeight:
                                                          FontWeight.w500,
                                                      color: const Color(
                                                        0xFF64748B,
                                                      ),
                                                    ),
                                                  ),
                                                  TextSpan(
                                                    text:
                                                        ' • 1 Pts = ₹$ppFormatted',
                                                    style: TextStyle(
                                                      fontSize: 10.5.sp,
                                                      fontWeight:
                                                          FontWeight.w600,
                                                      color: _themePrimary(
                                                        cartData,
                                                      ),
                                                    ),
                                                  ),
                                                ],
                                              ),
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                            );
                                          },
                                        ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                          SizedBox(width: 8.w),
                          if (isWalletApplied)
                            TextButton(
                              onPressed: walletData.isActionLoading
                                  ? null
                                  : () async {
                                      logger.w(
                                        '🗑️ CartPage: User tapped "Remove Wallet"',
                                      );
                                      setState(() {
                                        _appliedWalletPoints = 0;
                                      });
                                      await SecureStorage.saveAppliedWalletPoints(
                                        0,
                                      );
                                      _walletBloc.add(RemoveWalletPoints());
                                    },
                              style: TextButton.styleFrom(
                                padding: EdgeInsets.symmetric(
                                  horizontal: 10.w,
                                  vertical: 4.h,
                                ),
                                minimumSize: Size.zero,
                                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                              ),
                              child: walletData.isActionLoading
                                  ? SizedBox(
                                      height: 12.sp,
                                      width: 12.sp,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 1.8,
                                        color: Colors.red.shade600,
                                      ),
                                    )
                                  : Text(
                                      'Remove',
                                      style: TextStyle(
                                        fontSize: 13.5.sp,
                                        fontWeight: FontWeight.w700,
                                        color: Colors.red.shade600,
                                      ),
                                    ),
                            )
                          else
                            Container(
                              padding: EdgeInsets.symmetric(
                                horizontal: 12.w,
                                vertical: 5.h,
                              ),
                              decoration: BoxDecoration(
                                color: availablePoints > 0
                                    ? _themeLightBg(cartData)
                                    : Colors.grey.shade100,
                                borderRadius: BorderRadius.circular(20.w),
                                border: Border.all(
                                  color: availablePoints > 0
                                      ? _themeBorder(cartData)
                                      : Colors.grey.shade300,
                                  width: 0.8,
                                ),
                              ),
                              child: walletData.isActionLoading
                                  ? SizedBox(
                                      height: 12.sp,
                                      width: 12.sp,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 1.8,
                                        color: _themePrimary(cartData),
                                      ),
                                    )
                                  : Text(
                                      'Apply',
                                      style: TextStyle(
                                        fontSize: 12.5.sp,
                                        fontWeight: FontWeight.w800,
                                        color: availablePoints > 0
                                            ? _themePrimary(cartData)
                                            : Colors.grey.shade400,
                                      ),
                                    ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }

  Widget _buildBillDetailsItemRow({
    required IconData icon,
    required String title,
    required String value,
    String? oldPrice,
    String? savedBadge,
    bool isFree = false,
    Color? valueColor,
    bool hasDottedUnderline = false,
    bool isLoading = false,
  }) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(
          child: Row(
            children: [
              Icon(icon, size: 15.sp, color: const Color(0xFF475569)),
              SizedBox(width: 8.w),
              Text(
                title,
                style: TextStyle(
                  color: const Color(0xFF334155),
                  fontSize: 13.5.sp,
                  fontWeight: FontWeight.w500,
                  decoration: hasDottedUnderline
                      ? TextDecoration.underline
                      : TextDecoration.none,
                  decorationStyle: TextDecorationStyle.dotted,
                  decorationColor: Colors.grey.shade400,
                ),
              ),
              if (savedBadge != null && savedBadge.isNotEmpty) ...[
                SizedBox(width: 6.w),
                isLoading
                    ? ShimmerPlaceholder.rounded(height: 12, width: 45)
                    : Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: 6.w,
                          vertical: 2.h,
                        ),
                        decoration: BoxDecoration(
                          color: _themeLightBg(),
                          borderRadius: BorderRadius.circular(4.w),
                        ),
                        child: Text(
                          savedBadge,
                          style: TextStyle(
                            color: _themePrimary(),
                            fontSize: 10.5.sp,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
              ],
            ],
          ),
        ),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (oldPrice != null && oldPrice.isNotEmpty) ...[
              isLoading
                  ? ShimmerPlaceholder.rounded(height: 13, width: 35)
                  : Text(
                      oldPrice,
                      style: TextStyle(
                        color: const Color(0xFF94A3B8),
                        fontSize: 12.5.sp,
                        decoration: TextDecoration.lineThrough,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
              SizedBox(width: 5.w),
            ],
            isLoading
                ? ShimmerPlaceholder.rounded(height: 13, width: 50)
                : Text(
                    value,
                    style: TextStyle(
                      fontSize: 13.5.sp,
                      fontWeight: FontWeight.w700,
                      color: isFree
                          ? _themePrimary()
                          : (valueColor ?? const Color(0xFF1E242B)),
                    ),
                  ),
          ],
        ),
      ],
    );
  }

  // ── Bill Details Card ─────────────────────────────────────────────────────

  Widget _buildBillDetailsCard(
    model.CartData cartData, {
    bool isLoading = false,
  }) {
    return BlocBuilder<WalletBloc, WalletState>(
      bloc: _walletBloc,
      builder: (context, walletState) {
        final walletData = walletState is WalletDataState
            ? walletState
            : const WalletDataState();

        // 1. Selling price total
        final double sellingTotal =
            cartData.productsTotal ?? cartData.totalAmount ?? 0.0;

        // 2. MRP total
        double mrpTotal = 0.0;
        for (final it in (cartData.items ?? <model.CartItem>[])) {
          final itemActual = it.actualPrice > 0
              ? it.actualPrice
              : it.sellingPrice;
          mrpTotal += itemActual * it.quantity;
        }
        if (mrpTotal <= sellingTotal &&
            cartData.mrpTotal != null &&
            cartData.mrpTotal! > sellingTotal) {
          mrpTotal = cartData.mrpTotal!;
        }

        // 3. Item Savings
        final double itemSavings = (mrpTotal > sellingTotal)
            ? (mrpTotal - sellingTotal)
            : (cartData.productDiscount ?? 0.0);

        // 4. Discounts
        final double couponDiscount = cartData.discountAmount ?? 0.0;
        final String couponCode =
            (cartData.couponCode != null && cartData.couponCode!.isNotEmpty)
            ? cartData.couponCode!
            : "Applied";
        final double walletDiscount = _calculateEffectiveWalletDiscount(
          cartData,
          walletData,
        );

        // 5. Taxes & Other Charges
        final double tax = cartData.taxAmount ?? 0.0;
        final double packing = cartData.packingCharge ?? 0.0;
        final double platformFee = cartData.platformCharges ?? 0.0;

        // 6. Delivery Fee
        final double deliveryFee = cartData.deliveryInfo?.deliveryCharge ?? 0.0;
        final bool isFreeDelivery =
            (cartData.deliveryInfo?.isFree ?? false) || deliveryFee == 0;
        final double freeDeliverySavings = isFreeDelivery ? 30.0 : 0.0;

        // 7. Final Grand Total
        final double toPay = _calculateEffectiveToPay(cartData, walletData);

        // 8. Total Savings across all heads
        final double totalSavings =
            itemSavings + couponDiscount + walletDiscount + freeDeliverySavings;

        return Container(
          key: _billDetailsKey,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(18.w),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.05),
                spreadRadius: 1,
                blurRadius: 10,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: EdgeInsets.fromLTRB(16.w, 16.h, 16.w, 14.h),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Bill details',
                      style: TextStyle(
                        fontSize: 16.sp,
                        fontWeight: FontWeight.w800,
                        color: const Color(0xFF1E242B),
                      ),
                    ),
                    SizedBox(height: 14.h),

                    // 1. Items total row
                    _buildBillDetailsItemRow(
                      icon: Icons.article_outlined,
                      title: 'Items total',
                      savedBadge: itemSavings > 0
                          ? 'Saved ₹${itemSavings.toInt()}'
                          : null,
                      oldPrice: mrpTotal > sellingTotal
                          ? '₹${mrpTotal.toInt()}'
                          : null,
                      value: '₹${sellingTotal.toInt()}',
                      isLoading: isLoading,
                    ),
                    // 2. Coupon Discount
                    if (couponDiscount > 0) ...[
                      SizedBox(height: 12.h),
                      _buildBillDetailsItemRow(
                        icon: Icons.local_offer_outlined,
                        title: 'Coupon ($couponCode)',
                        value: '-₹${couponDiscount.toInt()}',
                        valueColor: _themePrimary(cartData),
                        isLoading: isLoading,
                      ),
                    ],
                    // 3. Wallet Discount
                    if (walletDiscount > 0) ...[
                      SizedBox(height: 12.h),
                      _buildBillDetailsItemRow(
                        icon: Icons.account_balance_wallet_outlined,
                        title: 'Wallet discount',
                        value: '-₹${walletDiscount.toInt()}',
                        valueColor: _themePrimary(cartData),
                        isLoading: isLoading,
                      ),
                    ],
                    // 4. Platform Charges row (below Delivery charges)
                    if (platformFee > 0) ...[
                      SizedBox(height: 12.h),
                      _buildBillDetailsItemRow(
                        icon: Icons.receipt_outlined,
                        title: 'Platform Charges',
                        hasDottedUnderline: true,
                        value: '₹${platformFee.toInt()}',
                        isLoading: isLoading,
                      ),
                    ],
                    // 5. Packing charges row
                    if (packing > 0) ...[
                      SizedBox(height: 12.h),
                      _buildBillDetailsItemRow(
                        icon: Icons.shopping_bag_outlined,
                        title: 'Packing charges',
                        hasDottedUnderline: true,
                        value: '₹${packing.toInt()}',
                        isLoading: isLoading,
                      ),
                    ],
                    SizedBox(height: 12.h),
                    // 6. Delivery charges row
                    _buildBillDetailsItemRow(
                      icon: Icons.delivery_dining_outlined,
                      title: 'Delivery charges',
                      hasDottedUnderline: true,
                      oldPrice: isFreeDelivery
                          ? '₹${freeDeliverySavings.toInt()}'
                          : null,
                      value: isFreeDelivery
                          ? 'FREE'
                          : '₹${deliveryFee.toInt()}',
                      isFree: isFreeDelivery,
                      isLoading: isLoading,
                    ),
                    // 7. Taxes & Charges
                    if (tax > 0) ...[
                      SizedBox(height: 12.h),
                      _buildBillDetailsItemRow(
                        icon: Icons.receipt_outlined,
                        title: 'Taxes & Charges',
                        value: '₹${tax.toInt()}',
                        isLoading: isLoading,
                      ),
                    ],

                    SizedBox(height: 14.h),
                    Divider(
                      color: Colors.grey.shade100,
                      height: 1,
                      thickness: 1,
                    ),
                    SizedBox(height: 12.h),

                    // Grand total row
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Grand total',
                          style: TextStyle(
                            fontSize: 15.sp,
                            fontWeight: FontWeight.w800,
                            color: const Color(0xFF1E242B),
                            decoration: TextDecoration.underline,
                            decorationStyle: TextDecorationStyle.dotted,
                            decorationColor: Colors.grey.shade400,
                          ),
                        ),
                        isLoading
                            ? ShimmerPlaceholder.rounded(height: 18, width: 80)
                            : Text(
                                '₹${toPay.toInt()}',
                                style: TextStyle(
                                  fontSize: 17.5.sp,
                                  fontWeight: FontWeight.w900,
                                  color: const Color(0xFF1E242B),
                                ),
                              ),
                      ],
                    ),
                  ],
                ),
              ),

              // Bottom Wavy Savings Banner
              if (totalSavings > 0)
                ClipPath(
                  clipper: _BillScallopTopClipper(),
                  child: Container(
                    width: double.infinity,
                    color: _themeLightBg(cartData),
                    padding: EdgeInsets.fromLTRB(16.w, 14.h, 16.w, 14.h),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Your total savings',
                              style: TextStyle(
                                fontSize: 14.sp,
                                fontWeight: FontWeight.w800,
                                color: _themePrimary(cartData),
                              ),
                            ),
                            isLoading
                                ? ShimmerPlaceholder.rounded(
                                    height: 16,
                                    width: 55,
                                  )
                                : Text(
                                    '₹${totalSavings.toInt()}',
                                    style: TextStyle(
                                      fontSize: 15.5.sp,
                                      fontWeight: FontWeight.w900,
                                      color: _themePrimary(cartData),
                                    ),
                                  ),
                          ],
                        ),
                        SizedBox(height: 3.h),
                        isLoading
                            ? ShimmerPlaceholder.rounded(height: 12, width: 180)
                            : Text(
                                (isFreeDelivery && freeDeliverySavings > 0)
                                    ? 'Includes ₹${freeDeliverySavings.toInt()} savings through free delivery'
                                    : 'Includes item & promotional savings',
                                style: TextStyle(
                                  fontSize: 11.5.sp,
                                  color: const Color(0xFF475569),
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }

  // ── Note Card ─────────────────────────────────────────────────────────────

  Widget _buildNoteCard() {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFFFFFBEB),
        borderRadius: BorderRadius.circular(14.w),
        border: Border.all(color: const Color(0xFFFDE68A), width: 0.9),
      ),
      padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 12.h),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.access_time_filled_rounded,
            color: const Color(0xFFD97706),
            size: 18.sp,
          ),
          SizedBox(width: 10.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                RichText(
                  text: TextSpan(
                    style: TextStyle(
                      color: const Color(0xFF92400E),
                      fontSize: 12.sp,
                      height: 1.4,
                      fontWeight: FontWeight.w500,
                    ),
                    children: const [
                      TextSpan(
                        text: 'Serviceable Time: ',
                        style: TextStyle(fontWeight: FontWeight.w800),
                      ),
                      TextSpan(text: '9:00 AM to 7:00 PM'),
                    ],
                  ),
                ),
                SizedBox(height: 6.h),
                RichText(
                  text: TextSpan(
                    style: TextStyle(
                      color: const Color(0xFF92400E),
                      fontSize: 12.sp,
                      height: 1.4,
                      fontWeight: FontWeight.w500,
                    ),
                    children: const [
                      TextSpan(
                        text: 'Delivery Time: ',
                        style: TextStyle(fontWeight: FontWeight.w800),
                      ),
                      TextSpan(
                        text: 'Your order will be delivered to you within 1 to 2 hours approximately.',
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCustomerNoteSection() {
    const quickTags = [
      'Avoid ringing bell',
      'Leave at door / gate',
      'Call before delivery',
      'Leave with guard',
    ];

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16.w),
        border: Border.all(color: const Color(0xFFE2E8F0), width: 0.9),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      padding: EdgeInsets.all(16.w),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header Row
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Container(
                    padding: EdgeInsets.all(6.w),
                    decoration: BoxDecoration(
                      color: _themeLightBg(),
                      borderRadius: BorderRadius.circular(8.w),
                    ),
                    child: Icon(
                      Icons.edit_note_rounded,
                      color: _themePrimary(),
                      size: 18.sp,
                    ),
                  ),
                  SizedBox(width: 8.w),
                  Text(
                    'Delivery Instructions',
                    style: TextStyle(
                      fontSize: 14.5.sp,
                      fontWeight: FontWeight.w800,
                      color: const Color(0xFF1E242B),
                    ),
                  ),
                ],
              ),
              Container(
                padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 3.h),
                decoration: BoxDecoration(
                  color: const Color(0xFFF1F5F9),
                  borderRadius: BorderRadius.circular(12.w),
                ),
                child: Text(
                  'Optional',
                  style: TextStyle(
                    fontSize: 10.5.sp,
                    fontWeight: FontWeight.w600,
                    color: const Color(0xFF64748B),
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: 12.h),

          // Quick Chips
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: quickTags.map((tag) {
                final bool isContained = _customerNoteController.text.contains(
                  tag,
                );
                return Padding(
                  padding: EdgeInsets.only(right: 8.w),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(20.w),
                    onTap: () {
                      setState(() {
                        if (isContained) {
                          _customerNoteController.text = _customerNoteController
                              .text
                              .replaceAll(tag, '')
                              .replaceAll(RegExp(r',\s*,'), ',')
                              .replaceAll(RegExp(r'^\s*,\s*|\s*,\s*$'), '')
                              .trim();
                        } else {
                          final current = _customerNoteController.text.trim();
                          _customerNoteController.text = current.isEmpty
                              ? tag
                              : '$current, $tag';
                        }
                      });
                    },
                    child: Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: 10.w,
                        vertical: 6.h,
                      ),
                      decoration: BoxDecoration(
                        color: isContained
                            ? _themeLightBg()
                            : const Color(0xFFF8FAFC),
                        borderRadius: BorderRadius.circular(20.w),
                        border: Border.all(
                          color: isContained
                              ? _themePrimary()
                              : const Color(0xFFE2E8F0),
                          width: 0.9,
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (isContained) ...[
                            Icon(
                              Icons.check_rounded,
                              size: 13.sp,
                              color: _themePrimary(),
                            ),
                            SizedBox(width: 4.w),
                          ],
                          Text(
                            tag,
                            style: TextStyle(
                              fontSize: 11.5.sp,
                              fontWeight: isContained
                                  ? FontWeight.w700
                                  : FontWeight.w500,
                              color: isContained
                                  ? _themePrimary()
                                  : const Color(0xFF475569),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
          SizedBox(height: 10.h),

          // Text Field
          TextField(
            controller: _customerNoteController,
            maxLines: 2,
            maxLength: 150,
            onChanged: (_) => setState(() {}),
            style: TextStyle(
              fontSize: 13.sp,
              fontWeight: FontWeight.w500,
              color: const Color(0xFF1E242B),
            ),
            decoration: InputDecoration(
              hintText: 'e.g. Please ring doorbell twice, leave at gate...',
              hintStyle: TextStyle(
                color: const Color(0xFF94A3B8),
                fontSize: 12.sp,
              ),
              counterText: '',
              filled: true,
              fillColor: const Color(0xFFF8FAFC),
              contentPadding: EdgeInsets.symmetric(
                horizontal: 14.w,
                vertical: 10.h,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12.w),
                borderSide: const BorderSide(
                  color: Color(0xFFE2E8F0),
                  width: 0.9,
                ),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12.w),
                borderSide: const BorderSide(
                  color: Color(0xFFE2E8F0),
                  width: 0.9,
                ),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12.w),
                borderSide: BorderSide(color: _themePrimary(), width: 1.2),
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _getPaymentMethodDisplayName(String? method) {
    if (method == null || method.isEmpty) return 'Select';
    if (method.contains('COD') || method.contains('Cash')) return 'COD';
    if (method.toUpperCase().contains('UPI')) return 'UPI';
    if (method.toUpperCase().contains('CARD')) return 'Card';
    return method;
  }

  IconData _getPaymentMethodIcon(String? method) {
    if (method == null || method.isEmpty) return Icons.payment_rounded;
    if (method.contains('COD') || method.contains('Cash'))
      return Icons.payments_outlined;
    if (method == 'UPI') return Icons.account_balance_wallet_outlined;
    if (method == 'Card') return Icons.credit_card_outlined;
    return Icons.payment_rounded;
  }

  void _showPaymentMethodBottomSheet(
    BuildContext context,
    OrderSettingsModel? settings,
  ) {
    final bool isOnlineEnabled = settings?.isOnlineEnabled ?? true;
    final bool isCodEnabled = settings?.isCodEnabled ?? true;

    final List<Map<String, dynamic>> options = [
      if (isCodEnabled)
        {
          'id': 'COD',
          'title': 'Cash on Delivery (COD)',
          'subtitle': 'Pay with cash at your doorstep',
          'icon': Icons.payments_outlined,
        },
      if (isOnlineEnabled) ...[
        {
          'id': 'UPI',
          'title': 'UPI',
          'subtitle': 'Google Pay, PhonePe, Paytm & more',
          'icon': Icons.account_balance_wallet_outlined,
        },
        {
          'id': 'Card',
          'title': 'Credit / Debit Card',
          'subtitle': 'Visa, Mastercard, RuPay & more',
          'icon': Icons.credit_card_outlined,
        },
      ],
    ];

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            return Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(top: Radius.circular(20.w)),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.12),
                    blurRadius: 16,
                    offset: const Offset(0, -3),
                  ),
                ],
              ),
              padding: EdgeInsets.fromLTRB(16.w, 12.h, 16.w, 24.h),
              child: SafeArea(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Handle bar
                    Center(
                      child: Container(
                        width: 38.w,
                        height: 4.h,
                        margin: EdgeInsets.only(bottom: 14.h),
                        decoration: BoxDecoration(
                          color: Colors.grey.shade300,
                          borderRadius: BorderRadius.circular(2.w),
                        ),
                      ),
                    ),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Select Payment Method',
                          style: TextStyle(
                            fontSize: 16.sp,
                            fontWeight: FontWeight.w800,
                            color: const Color(0xFF1E242B),
                          ),
                        ),
                        GestureDetector(
                          onTap: () => Navigator.pop(ctx),
                          child: Container(
                            padding: EdgeInsets.all(6.w),
                            decoration: BoxDecoration(
                              color: Colors.grey.shade100,
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              Icons.close,
                              color: Colors.black87,
                              size: 18.w,
                            ),
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: 14.h),
                    ...options.map((opt) {
                      final String id = opt['id'] as String;
                      final String title = opt['title'] as String;
                      final String subtitle = opt['subtitle'] as String;
                      final IconData icon = opt['icon'] as IconData;
                      final bool isSelected =
                          selectedPaymentMethod == id ||
                          (id == 'COD' &&
                              (selectedPaymentMethod?.contains('COD') ??
                                  false)) ||
                          (id == 'UPI' &&
                              (selectedPaymentMethod?.toUpperCase().contains(
                                    'UPI',
                                  ) ??
                                  false)) ||
                          (id == 'Card' &&
                              (selectedPaymentMethod?.toUpperCase().contains(
                                    'CARD',
                                  ) ??
                                  false));

                      return Container(
                        margin: EdgeInsets.only(bottom: 10.h),
                        decoration: BoxDecoration(
                          color: isSelected ? _themeTintBg() : Colors.white,
                          borderRadius: BorderRadius.circular(12.w),
                          border: Border.all(
                            color: isSelected
                                ? _themePrimary()
                                : Colors.grey.shade200,
                            width: isSelected ? 1.5 : 1,
                          ),
                        ),
                        child: Material(
                          color: Colors.transparent,
                          child: InkWell(
                            borderRadius: BorderRadius.circular(12.w),
                            onTap: () {
                              setState(() {
                                selectedPaymentMethod = id;
                              });
                              setModalState(() {});
                              Navigator.pop(ctx);
                            },
                            child: Padding(
                              padding: EdgeInsets.symmetric(
                                horizontal: 14.w,
                                vertical: 12.h,
                              ),
                              child: Row(
                                children: [
                                  Container(
                                    padding: EdgeInsets.all(8.w),
                                    decoration: BoxDecoration(
                                      color: isSelected
                                          ? _themeAppliedBg()
                                          : const Color(0xFFF1F5F9),
                                      shape: BoxShape.circle,
                                    ),
                                    child: Icon(
                                      icon,
                                      size: 20.sp,
                                      color: isSelected
                                          ? _themePrimary()
                                          : const Color(0xFF475569),
                                    ),
                                  ),
                                  SizedBox(width: 12.w),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          title,
                                          style: TextStyle(
                                            fontSize: 14.sp,
                                            fontWeight: FontWeight.w700,
                                            color: isSelected
                                                ? _themeAppliedText()
                                                : const Color(0xFF1E242B),
                                          ),
                                        ),
                                        SizedBox(height: 2.h),
                                        Text(
                                          subtitle,
                                          style: TextStyle(
                                            fontSize: 11.5.sp,
                                            color: const Color(0xFF64748B),
                                            fontWeight: FontWeight.w500,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Icon(
                                    isSelected
                                        ? Icons.check_circle_rounded
                                        : Icons.radio_button_off,
                                    color: isSelected
                                        ? _themePrimary()
                                        : Colors.grey.shade400,
                                    size: 22.sp,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      );
                    }),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  bool _isServiceableTime() {
    final now = DateTime.now();
    final currentMinutes = now.hour * 60 + now.minute;
    final startMinutes = 9 * 60; // 9:00 AM
    final endMinutes = 19 * 60; // 7:00 PM
    return currentMinutes >= startMinutes && currentMinutes <= endMinutes;
  }

  Future<void> _checkServiceableTimeAndProceed({
    required Future<void> Function() onProceed,
  }) async {
    if (_isServiceableTime()) {
      await onProceed();
    } else {
      final shouldPlace = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          backgroundColor: Colors.white,
          surfaceTintColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16.w),
          ),
          title: Row(
            children: [
              Icon(
                Icons.access_time_filled_rounded,
                color: Colors.orange.shade800,
                size: 24.sp,
              ),
              SizedBox(width: 10.w),
              Expanded(
                child: Text(
                  'Serviceable Time Over',
                  style: TextStyle(
                    fontSize: 17.sp,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          content: Text(
            'Serviceable time is over (9:00 AM to 7:00 PM). Your placed order will be delivered tomorrow. If you want, you can place your order now.',
            style: TextStyle(
              fontSize: 13.5.sp,
              color: const Color(0xFF475569),
              height: 1.4,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: Text(
                'Cancel',
                style: TextStyle(
                  color: Colors.grey.shade600,
                  fontWeight: FontWeight.bold,
                  fontSize: 14.sp,
                ),
              ),
            ),
            ElevatedButton(
              onPressed: () => Navigator.of(ctx).pop(true),
              style: ElevatedButton.styleFrom(
                backgroundColor: _themePrimary(),
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10.w),
                ),
                padding: EdgeInsets.symmetric(horizontal: 18.w, vertical: 10.h),
              ),
              child: Text(
                'Place',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14.sp),
              ),
            ),
          ],
        ),
      );

      if (shouldPlace == true && mounted) {
        await onProceed();
      }
    }
  }

  Widget _buildBottomCheckoutBar(
    model.CartData cartData, {
    bool isLoading = false,
  }) {
    return BlocBuilder<WalletBloc, WalletState>(
      bloc: _walletBloc,
      builder: (context, walletState) {
        final walletData = walletState is WalletDataState
            ? walletState
            : const WalletDataState();
        final double toPay = _calculateEffectiveToPay(cartData, walletData);
        return Container(
          padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 10.h),
          decoration: BoxDecoration(
            color: Colors.white,
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.08),
                spreadRadius: 0,
                blurRadius: 10,
                offset: const Offset(0, -2),
              ),
            ],
          ),
          child: SafeArea(
            child: Row(
              children: [
                // Left: Payment Mode Selector
                Expanded(
                  flex: 5,
                  child: GestureDetector(
                    onTap: () =>
                        _showPaymentMethodBottomSheet(context, _orderSettings),
                    behavior: HitTestBehavior.opaque,
                    child: Row(
                      children: [
                        Container(
                          padding: EdgeInsets.all(7.w),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF1F5F9),
                            borderRadius: BorderRadius.circular(8.w),
                          ),
                          child: Icon(
                            _getPaymentMethodIcon(selectedPaymentMethod),
                            color: const Color(0xFF1E242B),
                            size: 20.sp,
                          ),
                        ),
                        SizedBox(width: 8.w),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                'PAY USING',
                                style: TextStyle(
                                  fontSize: 9.5.sp,
                                  fontWeight: FontWeight.w800,
                                  color: const Color(0xFF94A3B8),
                                  letterSpacing: 0.5,
                                ),
                              ),
                              SizedBox(height: 1.h),
                              Row(
                                children: [
                                  Flexible(
                                    child: Text(
                                      _getPaymentMethodDisplayName(
                                        selectedPaymentMethod,
                                      ),
                                      style: TextStyle(
                                        fontSize: 12.5.sp,
                                        fontWeight: FontWeight.w800,
                                        color: const Color(0xFF1E242B),
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                  SizedBox(width: 2.w),
                                  Icon(
                                    Icons.keyboard_arrow_up_rounded,
                                    size: 16.sp,
                                    color: _themePrimary(cartData),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                SizedBox(width: 10.w),
                // Right: Place Order Button with Amount
                Expanded(
                  flex: 6,
                  child: SizedBox(
                    height: 48.h,
                    child: _isFoodCart(cartData)
                        ? BlocBuilder<FoodOrderBloc, FoodOrderState>(
                            bloc: _foodOrderBloc,
                            builder: (context, foodState) {
                              final bool isPlacingOrder =
                                  foodState is FoodOrderPlacing;
                              final bool isSlotRequired = _isSlotWise(
                                _orderSettings,
                                cartData,
                              );
                              final List<SlotModel> availableSlots =
                                  _cachedSlots ?? <SlotModel>[];
                              final bool hasAvailableSlots =
                                  availableSlots.isNotEmpty;
                              final bool isNoSlotsAvailable =
                                  isSlotRequired && !hasAvailableSlots;
                              final bool isMissingSelection =
                                  selectedAddress == null ||
                                  (isSlotRequired &&
                                      (selectedSlotUuid == null ||
                                          !hasAvailableSlots)) ||
                                  selectedPaymentMethod == null;

                              return ElevatedButton(
                                onPressed:
                                    (isLoading ||
                                        isPlacingOrder ||
                                        isMissingSelection)
                                    ? null
                                    : () {
                                        _checkServiceableTimeAndProceed(
                                          onProceed: () async {
                                            String finalPaymentMode = 'COD';
                                            if (selectedPaymentMethod ==
                                                    'UPI' ||
                                                selectedPaymentMethod ==
                                                    'Card') {
                                              finalPaymentMode = 'ONLINE';
                                              SnackbarUtils.showSuccessSnackbar(
                                                context,
                                                'Redirecting to ${_activePaymentGateway.name.toUpperCase()} Payment Gateway...',
                                              );
                                            }

                                            // Build items list from backend cart data or local FoodCartDb fallback
                                            final List<Map<String, dynamic>>
                                            payloadItems = [];
                                            int vendorId = 0;

                                            if (_lastKnownCartData != null &&
                                                _lastKnownCartData!.items !=
                                                    null &&
                                                _lastKnownCartData!
                                                    .items!
                                                    .isNotEmpty) {
                                              for (var item
                                                  in _lastKnownCartData!
                                                      .items!) {
                                                // Extract vendorId from the first item that has it
                                                if (vendorId == 0 &&
                                                    item.vendorItem != null) {
                                                  vendorId =
                                                      item
                                                          .vendorItem!
                                                          .vendorId ??
                                                      0;
                                                }

                                                final int itemId =
                                                    int.tryParse(
                                                      item.vendorItemId ?? '',
                                                    ) ??
                                                    (item.productVariantId > 0
                                                        ? item.productVariantId
                                                        : item.id);
                                                final Map<String, dynamic>
                                                itemMap = {
                                                  "vendor_item_id": itemId,
                                                  "quantity": item.quantity,
                                                };

                                                if (item
                                                    .currentAddonIds
                                                    .isNotEmpty) {
                                                  itemMap["addon_id"] =
                                                      jsonEncode(
                                                        item.currentAddonIds,
                                                      );
                                                }
                                                if (item.addonData.isNotEmpty) {
                                                  itemMap["addon_data"] =
                                                      jsonEncode(
                                                        item.addonData
                                                            .map(
                                                              (e) => e.toJson(),
                                                            )
                                                            .toList(),
                                                      );
                                                }

                                                payloadItems.add(itemMap);
                                              }
                                            } else {
                                              final localCartItems =
                                                  await FoodCartDb.instance
                                                      .getCartItems();
                                              if (vendorId == 0) {
                                                vendorId = await FoodCartDb
                                                    .instance
                                                    .getVendorId();
                                              }
                                              for (var item in localCartItems) {
                                                final int itemId =
                                                    (item['vendor_item_id']
                                                            as num?)
                                                        ?.toInt() ??
                                                    0;
                                                final int qty =
                                                    (item['quantity'] as num?)
                                                        ?.toInt() ??
                                                    0;
                                                final String? addonIdsStr =
                                                    item['addon_ids']
                                                        as String?;
                                                final String? addonDataStr =
                                                    item['addon_data']
                                                        as String?;

                                                final Map<String, dynamic>
                                                itemMap = {
                                                  "vendor_item_id": itemId,
                                                  "quantity": qty,
                                                };
                                                if (addonIdsStr != null &&
                                                    addonIdsStr
                                                        .trim()
                                                        .isNotEmpty) {
                                                  itemMap["addon_id"] =
                                                      addonIdsStr.trim();
                                                }
                                                if (addonDataStr != null &&
                                                    addonDataStr
                                                        .trim()
                                                        .isNotEmpty) {
                                                  itemMap["addon_data"] =
                                                      addonDataStr.trim();
                                                }
                                                payloadItems.add(itemMap);
                                              }
                                            }

                                            final customerUuid =
                                                await SecureStorage.getCustomerUuid() ??
                                                "16b33cd8-a38a-4462-a575-c8b1938ab438";
                                            final storedCouponCode =
                                                await SecureStorage.getSelectedCouponCode();
                                            final String? appliedCouponCode =
                                                (_appliedCouponCode != null &&
                                                    _appliedCouponCode!
                                                        .trim()
                                                        .isNotEmpty)
                                                ? _appliedCouponCode!.trim()
                                                : (cartData.couponCode !=
                                                          null &&
                                                      cartData.couponCode!
                                                          .trim()
                                                          .isNotEmpty)
                                                ? cartData.couponCode!.trim()
                                                : (storedCouponCode != null &&
                                                      storedCouponCode
                                                          .trim()
                                                          .isNotEmpty)
                                                ? storedCouponCode.trim()
                                                : null;
                                            final walletPoints =
                                                await SecureStorage.getAppliedWalletPoints();

                                            _foodOrderBloc?.add(
                                              PlaceFoodOrderEvent(
                                                vendorId: vendorId,
                                                customerUuid: customerUuid,
                                                addressUuid:
                                                    selectedAddress!.uuId ??
                                                    selectedAddress!.id
                                                        .toString(),
                                                couponCode: appliedCouponCode,
                                                applyWalletPoints:
                                                    walletPoints > 0
                                                    ? walletPoints
                                                    : null,
                                                paymentMode: finalPaymentMode,
                                                customerNote:
                                                    _customerNoteController.text
                                                        .trim()
                                                        .isNotEmpty
                                                    ? _customerNoteController
                                                          .text
                                                          .trim()
                                                    : null,
                                                items: payloadItems,
                                              ),
                                            );
                                          },
                                        );
                                      },
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: _themePrimary(cartData),
                                  disabledBackgroundColor: Colors.grey.shade300,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12.w),
                                  ),
                                  padding: EdgeInsets.symmetric(
                                    horizontal: 10.w,
                                  ),
                                ),
                                child: isPlacingOrder
                                    ? const SizedBox(
                                        height: 20,
                                        width: 20,
                                        child: CircularProgressIndicator(
                                          color: Colors.white,
                                          strokeWidth: 2,
                                        ),
                                      )
                                    : Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.center,
                                        children: [
                                          Text(
                                            'Place Order',
                                            style: TextStyle(
                                              color: Colors.white,
                                              fontSize: 14.sp,
                                              fontWeight: FontWeight.w800,
                                            ),
                                          ),
                                          SizedBox(width: 6.w),
                                          Container(
                                            width: 1,
                                            height: 13.h,
                                            color: Colors.white.withValues(
                                              alpha: 0.5,
                                            ),
                                          ),
                                          SizedBox(width: 6.w),
                                          isLoading
                                              ? ShimmerPlaceholder.rounded(
                                                  height: 14,
                                                  width: 45,
                                                  borderRadius: 4,
                                                )
                                              : Text(
                                                  '₹${toPay.toInt()}',
                                                  style: TextStyle(
                                                    color: Colors.white,
                                                    fontSize: 14.5.sp,
                                                    fontWeight: FontWeight.w900,
                                                  ),
                                                ),
                                        ],
                                      ),
                              );
                            },
                          )
                        : BlocBuilder<CheckoutBloc, CheckoutState>(
                            bloc: _checkoutBloc,
                            builder: (context, state) {
                              final bool isPlacingOrder = state is OrderPlacing;
                              final OrderSettingsModel? orderSettings =
                                  state is CheckoutLoaded
                                  ? state.settings
                                  : _orderSettings;
                              final bool isAutoAssign = _isAutoAssign(
                                orderSettings,
                                cartData,
                              );
                              final bool isSlotRequired =
                                  _isSlotWise(orderSettings, cartData) ||
                                  !isAutoAssign;
                              final List<SlotModel> availableSlots =
                                  state is CheckoutLoaded
                                  ? state.slots
                                  : (_cachedSlots ?? <SlotModel>[]);
                              final bool hasAvailableSlots =
                                  availableSlots.isNotEmpty;
                              final bool isNoSlotsAvailable =
                                  isSlotRequired && !hasAvailableSlots;
                              final bool isMissingSelection =
                                  selectedAddress == null ||
                                  (isSlotRequired &&
                                      (selectedSlotUuid == null ||
                                          !hasAvailableSlots)) ||
                                  selectedPaymentMethod == null;

                              return ElevatedButton(
                                onPressed:
                                    (isLoading ||
                                        isPlacingOrder ||
                                        isMissingSelection)
                                    ? null
                                    : () {
                                        _checkServiceableTimeAndProceed(
                                          onProceed: () async {
                                            String finalPaymentMode = 'COD';
                                            if (selectedPaymentMethod ==
                                                    'UPI' ||
                                                selectedPaymentMethod ==
                                                    'Card') {
                                              finalPaymentMode = 'ONLINE';
                                              SnackbarUtils.showSuccessSnackbar(
                                                context,
                                                'Redirecting to ${_activePaymentGateway.name.toUpperCase()} Payment Gateway...',
                                              );
                                            }

                                            final String? appliedCouponCode =
                                                (_appliedCouponCode != null &&
                                                    _appliedCouponCode!
                                                        .trim()
                                                        .isNotEmpty)
                                                ? _appliedCouponCode!.trim()
                                                : (cartData.couponCode !=
                                                          null &&
                                                      cartData.couponCode!
                                                          .trim()
                                                          .isNotEmpty)
                                                ? cartData.couponCode!.trim()
                                                : null;

                                            _checkoutBloc.add(
                                              PlaceOrderEvent(
                                                paymentMode: finalPaymentMode,
                                                addressUuid:
                                                    selectedAddress!.uuId ??
                                                    selectedAddress!.id
                                                        .toString(),
                                                slotUuid: isAutoAssign
                                                    ? null
                                                    : selectedSlotUuid,
                                                customerNote:
                                                    _customerNoteController.text
                                                        .trim()
                                                        .isNotEmpty
                                                    ? _customerNoteController
                                                          .text
                                                          .trim()
                                                    : null,
                                                couponCode: appliedCouponCode,
                                              ),
                                            );
                                          },
                                        );
                                      },
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: _themePrimary(cartData),
                                  disabledBackgroundColor: Colors.grey.shade300,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12.w),
                                  ),
                                  padding: EdgeInsets.symmetric(
                                    horizontal: 10.w,
                                  ),
                                ),
                                child: isPlacingOrder
                                    ? const SizedBox(
                                        height: 20,
                                        width: 20,
                                        child: CircularProgressIndicator(
                                          color: Colors.white,
                                          strokeWidth: 2,
                                        ),
                                      )
                                    : Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.center,
                                        children: [
                                          Text(
                                            'Place Order',
                                            style: TextStyle(
                                              color: Colors.white,
                                              fontSize: 14.sp,
                                              fontWeight: FontWeight.w800,
                                            ),
                                          ),
                                          SizedBox(width: 6.w),
                                          Container(
                                            width: 1,
                                            height: 13.h,
                                            color: Colors.white.withValues(
                                              alpha: 0.5,
                                            ),
                                          ),
                                          SizedBox(width: 6.w),
                                          isLoading
                                              ? ShimmerPlaceholder.rounded(
                                                  height: 14,
                                                  width: 45,
                                                  borderRadius: 4,
                                                )
                                              : Text(
                                                  '₹${toPay.toInt()}',
                                                  style: TextStyle(
                                                    color: Colors.white,
                                                    fontSize: 14.5.sp,
                                                    fontWeight: FontWeight.w900,
                                                  ),
                                                ),
                                        ],
                                      ),
                              );
                            },
                          ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  // ── Cart Customization Editing ─────────────────────────────────────────────

  void _openEditCustomizationSheet(
    BuildContext context,
    model.CartItem item,
  ) async {
    final categories = item.customizedCategories.isNotEmpty
        ? item.customizedCategories
        : (item.vendorItem?.customizedCategories ??
              item.vendorItem?.addons ??
              []);

    if (categories.isEmpty) {
      final int vendorItemId =
          int.tryParse(item.vendorItemId ?? '') ??
          (item.vendorItem?.id ??
              (item.productVariantId > 0 ? item.productVariantId : 0));
      if (vendorItemId > 0) {
        showDialog(
          context: context,
          barrierDismissible: false,
          builder: (_) => const Center(
            child: CircularProgressIndicator(color: Color(0xFFFF7A00)),
          ),
        );
        try {
          final loc = locationService.locationNotifier.value;
          final res = await getIt<RemoteDataSource>().fetchVendorItemDetails(
            GetVendorItemDetailsParams(
              vendorItemId: vendorItemId,
              lat: loc?.lat,
              lng: loc?.lng,
            ),
          );
          if (context.mounted && Navigator.of(context).canPop()) {
            Navigator.of(context).pop();
          }
          if (res.data != null) {
            final details = res.data!;
            if (context.mounted) {
              _showCustomizationBottomSheet(context, item, details);
            }
            return;
          }
        } catch (e) {
          if (context.mounted && Navigator.of(context).canPop()) {
            Navigator.of(context).pop();
          }
          logger.w(
            '⚠️ Error fetching vendor item details for customization: $e',
          );
        }
      }
    }

    if (context.mounted) {
      _showCustomizationBottomSheet(context, item, item);
    }
  }

  void _showCustomizationBottomSheet(
    BuildContext context,
    model.CartItem cartItem,
    dynamic sourceItem,
  ) {
    CustomizationBottomSheet.show(
      context,
      item: sourceItem,
      initialQuantity: cartItem.quantity > 0 ? cartItem.quantity : 1,
      initialSelectedAddonIds: cartItem.currentAddonIds,
      submitButtonText: 'Confirm',
      onAdd: (qty, addonIds, addonData) {
        final loc = locationService.locationNotifier.value;
        final int effectiveCartItemId = cartItem.id > 0
            ? cartItem.id
            : (int.tryParse(cartItem.vendorItemId ?? '') ??
                  cartItem.productVariantId);

        setState(() => _updatingCartItemId = effectiveCartItemId);

        final int? parsedVendorItemId = int.tryParse(
          cartItem.vendorItemId ?? '',
        );

        _removeAppliedWalletOnCartChange();
        context.read<CartBloc>().add(
          UpdateCartEvent(
            cartItemId: effectiveCartItemId,
            quantity: qty,
            lat: loc?.lat ?? 0.0,
            lng: loc?.lng ?? 0.0,
            vendorItemId: parsedVendorItemId,
            productVariantId: cartItem.productVariantId,
            addonIds: addonIds,
            addonDataList: addonData,
          ),
        );
      },
    );
  }

  // ── Cart Item ─────────────────────────────────────────────────────────────

  Widget _buildCartItem(
    BuildContext context,
    model.CartItem item,
    int index, {
    required int totalCount,
    bool isLoading = false,
  }) {
    final title = item.title.isNotEmpty
        ? item.title
        : (item.product?.productName ??
              (_isFoodCart() ? 'Food Item' : 'Product'));
    final imageUrl = item.imageUrl.isNotEmpty
        ? item.imageUrl
        : (item.product?.productImage ?? '');
    final resolvedImageUrl = imageUrl.isNotEmpty
        ? (imageUrl.startsWith('http')
              ? imageUrl
              : NetworkImages.mapAssetToNetwork(imageUrl))
        : '';
    final totalPrice = item.totalPrice;
    final quantity = item.quantity;
    final info = item.displayInformation;

    final actualPrice = item.actualPrice;
    final sellingPrice = item.sellingPrice;
    final int effectiveCartItemId = item.id > 0
        ? item.id
        : (int.tryParse(item.vendorItemId ?? '') ?? item.productVariantId);
    final isUpdating =
        _updatingCartItemId == item.id ||
        _updatingCartItemId == effectiveCartItemId;

    final double addonsTotalPerUnit = item.addonData.fold<double>(
      0.0,
      (sum, addon) => sum + addon.price,
    );
    double baseItemPrice = 0.0;
    if (item.vendorItem?.salePrice != null && item.vendorItem!.salePrice > 0) {
      baseItemPrice = item.vendorItem!.salePrice;
    } else if (item.sellingPrice > 0) {
      if (item.sellingPrice > addonsTotalPerUnit &&
          item.totalPrice >= item.sellingPrice * item.quantity) {
        baseItemPrice = item.sellingPrice - addonsTotalPerUnit;
      } else {
        baseItemPrice = item.sellingPrice;
      }
    } else if (item.price > 0) {
      if (item.price > addonsTotalPerUnit &&
          item.totalPrice >= item.price * item.quantity) {
        baseItemPrice = item.price - addonsTotalPerUnit;
      } else {
        baseItemPrice = item.price;
      }
    }
    if (baseItemPrice <= 0 && item.totalPrice > 0 && quantity > 0) {
      baseItemPrice = (item.totalPrice / quantity) - addonsTotalPerUnit;
      if (baseItemPrice < 0) baseItemPrice = 0;
    }

    return Container(
      padding: EdgeInsets.symmetric(vertical: 10.h),
      child: Column(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // Product / Food Thumbnail
              Container(
                width: 64.w,
                height: 64.w,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(14.w),
                  color: const Color(0xFFF8FAFC),
                  border: Border.all(
                    color: const Color(0xFFE2E8F0),
                    width: 0.8,
                  ),
                ),
                clipBehavior: Clip.antiAlias,
                child: (resolvedImageUrl.isNotEmpty)
                    ? Image.network(
                        resolvedImageUrl,
                        width: 64.w,
                        height: 64.w,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => Container(
                          color: _isFoodCart()
                              ? const Color(0xFFFFF3E0)
                              : Colors.grey.shade100,
                          child: Icon(
                            _isFoodCart()
                                ? Icons.fastfood_rounded
                                : Icons.inventory_2_outlined,
                            size: 24.w,
                            color: _isFoodCart()
                                ? const Color(0xFFFFB74D)
                                : Colors.grey.shade400,
                          ),
                        ),
                      )
                    : Container(
                        color: _isFoodCart()
                            ? const Color(0xFFFFF3E0)
                            : Colors.grey.shade100,
                        child: Icon(
                          _isFoodCart()
                              ? Icons.fastfood_rounded
                              : Icons.inventory_2_outlined,
                          size: 24.w,
                          color: _isFoodCart()
                              ? const Color(0xFFFFB74D)
                              : Colors.grey.shade400,
                        ),
                      ),
              ),
              SizedBox(width: 12.w),

              // Title & Information / Customization Details
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 14.sp,
                        color: const Color(0xFF1E242B),
                        height: 1.2,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (info.isNotEmpty &&
                        (item.addonData.isEmpty ||
                            (info != item.addonSummary &&
                                !info.contains(item.addonSummary)))) ...[
                      SizedBox(height: 3.h),
                      Text(
                        info,
                        style: TextStyle(
                          color: const Color(0xFF64748B),
                          fontSize: 12.sp,
                          fontWeight: FontWeight.w500,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                    if (item.addonData.isNotEmpty) ...[
                      SizedBox(height: 4.h),
                      Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: 8.w,
                          vertical: 6.h,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF8FAFC),
                          borderRadius: BorderRadius.circular(8.w),
                          border: Border.all(
                            color: const Color(0xFFE2E8F0),
                            width: 0.8,
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Base item price
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  'Item price',
                                  style: TextStyle(
                                    fontSize: 11.sp,
                                    color: const Color(0xFF64748B),
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                                Text(
                                  '₹${baseItemPrice % 1 == 0 ? baseItemPrice.toInt() : baseItemPrice.toStringAsFixed(1)}',
                                  style: TextStyle(
                                    fontSize: 11.sp,
                                    color: const Color(0xFF1E293B),
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                            Padding(
                              padding: EdgeInsets.symmetric(vertical: 3.h),
                              child: const Divider(
                                height: 1,
                                thickness: 0.7,
                                color: Color(0xFFE2E8F0),
                              ),
                            ),
                            // Addons list with name and price
                            ...item.addonData.map((addon) {
                              final addonTitle =
                                  addon.subCategoryTitle.isNotEmpty
                                  ? addon.subCategoryTitle
                                  : (addon.categoryTitle.isNotEmpty
                                        ? addon.categoryTitle
                                        : 'Addon');
                              final formattedAddonPrice = addon.price % 1 == 0
                                  ? addon.price.toInt().toString()
                                  : addon.price.toStringAsFixed(1);
                              return Padding(
                                padding: EdgeInsets.symmetric(vertical: 1.5.h),
                                child: Row(
                                  children: [
                                    Icon(
                                      Icons.add_circle_outline_rounded,
                                      size: 11.sp,
                                      color: const Color(0xFFFF7A00),
                                    ),
                                    SizedBox(width: 4.w),
                                    Expanded(
                                      child: Text(
                                        addonTitle,
                                        style: TextStyle(
                                          fontSize: 10.5.sp,
                                          color: const Color(0xFF334155),
                                          fontWeight: FontWeight.w500,
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                    SizedBox(width: 6.w),
                                    Text(
                                      addon.price > 0
                                          ? '+₹$formattedAddonPrice'
                                          : 'Free',
                                      style: TextStyle(
                                        fontSize: 10.5.sp,
                                        color: addon.price > 0
                                            ? const Color(0xFF0F8A5F)
                                            : const Color(0xFF64748B),
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            }),
                          ],
                        ),
                      ),
                    ] else if (item.addonSummary.isNotEmpty &&
                        item.addonSummary != info) ...[
                      SizedBox(height: 3.h),
                      Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: 6.w,
                          vertical: 2.h,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFFF7ED),
                          borderRadius: BorderRadius.circular(4.w),
                          border: Border.all(
                            color: const Color(0xFFFFEDD5),
                            width: 0.8,
                          ),
                        ),
                        child: Text(
                          item.addonSummary,
                          style: TextStyle(
                            fontSize: 10.5.sp,
                            fontWeight: FontWeight.w600,
                            color: const Color(0xFFC2410C),
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                    if (item.hasCustomization) ...[
                      SizedBox(height: 6.h),
                      InkWell(
                        onTap: (isUpdating || isLoading)
                            ? null
                            : () => _openEditCustomizationSheet(context, item),
                        borderRadius: BorderRadius.circular(6.w),
                        child: Container(
                          padding: EdgeInsets.symmetric(
                            horizontal: 8.w,
                            vertical: 3.5.h,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFFF7ED),
                            borderRadius: BorderRadius.circular(6.w),
                            border: Border.all(
                              color: const Color(0xFFFF7A00)
                                  .withValues(alpha: 0.35),
                              width: 0.8,
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.edit_note_rounded,
                                size: 14.sp,
                                color: const Color(0xFFFF7A00),
                              ),
                              SizedBox(width: 4.w),
                              Text(
                                'Edit Customization',
                                style: TextStyle(
                                  fontSize: 11.sp,
                                  fontWeight: FontWeight.w700,
                                  color: const Color(0xFFFF7A00),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              SizedBox(width: 8.w),

              // Stepper Button & Prices on the right
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Stepper
                  Container(
                    width: 76.w,
                    height: 30.h,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: _themeGradient(),
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                      ),
                      borderRadius: BorderRadius.circular(8.w),
                      boxShadow: [
                        BoxShadow(
                          color: _themePrimary().withValues(alpha: 0.22),
                          blurRadius: 3,
                          offset: const Offset(0, 1.5),
                        ),
                      ],
                    ),
                    child: isUpdating
                        ? const Center(
                            child: SizedBox(
                              width: 12,
                              height: 12,
                              child: CircularProgressIndicator(
                                strokeWidth: 1.8,
                                valueColor: AlwaysStoppedAnimation<Color>(
                                  Colors.white,
                                ),
                              ),
                            ),
                          )
                        : Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              InkWell(
                                onTap: isLoading
                                    ? null
                                    : () {
                                        setState(
                                          () => _updatingCartItemId =
                                              effectiveCartItemId,
                                        );
                                        final loc = locationService
                                            .locationNotifier
                                            .value;
                                        _removeAppliedWalletOnCartChange();
                                        if (quantity > 1) {
                                          context.read<CartBloc>().add(
                                            UpdateCartEvent(
                                              cartItemId: effectiveCartItemId,
                                              quantity: quantity - 1,
                                              lat: loc?.lat ?? 0.0,
                                              lng: loc?.lng ?? 0.0,
                                            ),
                                          );
                                        } else {
                                          context.read<CartBloc>().add(
                                            RemoveCartItemEvent(
                                              effectiveCartItemId,
                                            ),
                                          );
                                        }
                                      },
                                child: Padding(
                                  padding: EdgeInsets.symmetric(
                                    horizontal: 7.w,
                                    vertical: 4.h,
                                  ),
                                  child: const Icon(
                                    Icons.remove,
                                    size: 15,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                              Text(
                                '$quantity',
                                style: TextStyle(
                                  fontWeight: FontWeight.w900,
                                  color: Colors.white,
                                  fontSize: 13.5.sp,
                                ),
                              ),
                              InkWell(
                                onTap: isLoading
                                    ? null
                                    : () {
                                        setState(
                                          () => _updatingCartItemId =
                                              effectiveCartItemId,
                                        );
                                        final loc = locationService
                                            .locationNotifier
                                            .value;
                                        _removeAppliedWalletOnCartChange();
                                        context.read<CartBloc>().add(
                                          UpdateCartEvent(
                                            cartItemId: effectiveCartItemId,
                                            quantity: quantity + 1,
                                            lat: loc?.lat ?? 0.0,
                                            lng: loc?.lng ?? 0.0,
                                          ),
                                        );
                                      },
                                child: Padding(
                                  padding: EdgeInsets.symmetric(
                                    horizontal: 7.w,
                                    vertical: 4.h,
                                  ),
                                  child: const Icon(
                                    Icons.add,
                                    size: 15,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                            ],
                          ),
                  ),
                  SizedBox(height: 5.h),

                  // Prices: MRP strikethrough + Selling Price
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    children: [
                      if (actualPrice > sellingPrice && actualPrice > 0) ...[
                        isLoading || isUpdating
                            ? ShimmerPlaceholder.rounded(height: 12, width: 30)
                            : Text(
                                '₹${(actualPrice * quantity).toInt()}',
                                style: TextStyle(
                                  color: const Color(0xFF94A3B8),
                                  decoration: TextDecoration.lineThrough,
                                  fontSize: 11.sp,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                        SizedBox(width: 4.w),
                      ],
                      isLoading || isUpdating
                          ? ShimmerPlaceholder.rounded(height: 14, width: 45)
                          : Column(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  '₹${totalPrice % 1 == 0 ? totalPrice.toInt() : totalPrice.toStringAsFixed(1)}',
                                  style: TextStyle(
                                    fontWeight: FontWeight.w800,
                                    fontSize: 13.5.sp,
                                    color: const Color(0xFF1E242B),
                                  ),
                                ),
                                if (item.addonData.isNotEmpty)
                                  Text(
                                    'Total',
                                    style: TextStyle(
                                      fontSize: 9.sp,
                                      fontWeight: FontWeight.w600,
                                      color: const Color(0xFF94A3B8),
                                      letterSpacing: 0.3,
                                    ),
                                  ),
                              ],
                            ),
                    ],
                  ),
                ],
              ),
            ],
          ),
          if (index < totalCount - 1) ...[
            SizedBox(height: 10.h),
            Divider(color: Colors.grey.shade100, height: 1, thickness: 1),
          ],
        ],
      ),
    );
  }

  // ── Loaded Cart Layout ────────────────────────────────────────────────────

  // ── Checkout Sections ──────────────────────────────────────────────────

  Widget _buildSectionCard({
    required String title,
    required Widget child,
    Widget? trailing,
  }) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.symmetric(vertical: 8),
      padding: EdgeInsets.all(16.w),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withValues(alpha: 0.4),
            spreadRadius: 1,
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                title.toUpperCase(),
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  color: Colors.black54,
                  letterSpacing: 1.2,
                ),
              ),
              if (trailing != null) trailing,
            ],
          ),
          SizedBox(height: 16.h),
          child,
        ],
      ),
    );
  }

  Future<void> _changeAddress(BuildContext context) async {
    final result = await context.push(
      AppRoutePath.address,
      extra: {'fromCart': true, 'fromHome': false},
    );
    if (result != null && result is AddressModel) {
      setState(() {
        selectedAddress = result;
      });
      await SecureStorage.saveSelectedAddressUuid(
        result.uuId ?? result.id.toString(),
      );
      if (result.lat != null && result.lng != null) {
        locationService.locationNotifier.value = LocationState(
          lat: result.lat!,
          lng: result.lng!,
          address: result.addressLine,
          label: result.label,
          city: result.city,
          pincode: result.pincode,
        );
        logger.i(
          '🛒 CartPage: Updated locationNotifier to manually chosen address: ${result.label}',
        );
      }
      if (context.mounted) {
        if (_isFoodCart()) {
          _triggerCalculateTotals();
        } else {
          final loc = locationService.locationNotifier.value;
          context.read<CartBloc>().add(
            GetCartListEvent(lat: loc?.lat ?? 0.0, lng: loc?.lng ?? 0.0),
          );
        }
      }
    } else {
      final savedUuid = await SecureStorage.getSelectedAddressUuid();
      if (context.mounted) {
        final addressState = context.read<AddressBloc>().state;
        if (addressState is AddressLoaded &&
            addressState.addresses.isNotEmpty) {
          final chosen = _findSelectedAddress(
            addressState.addresses,
            targetUuid: savedUuid,
          );
          if (chosen != null && mounted) {
            setState(() => selectedAddress = chosen);
          }
        }
      }
    }
    if (context.mounted) {
      context.read<AddressBloc>().add(FetchAddressList());
    }
  }

  // ── Delivering To Header (Above Items) ────────────────────────────────────

  Widget _buildDeliveringToHeader(BuildContext context) {
    return BlocBuilder<AddressBloc, AddressState>(
      builder: (context, state) {
        AddressModel? currentDisplayAddress = selectedAddress;
        if (currentDisplayAddress == null &&
            state is AddressLoaded &&
            state.addresses.isNotEmpty) {
          currentDisplayAddress = _findSelectedAddress(state.addresses);
          if (selectedAddress == null && currentDisplayAddress != null) {
            final toSet = currentDisplayAddress;
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (mounted && selectedAddress == null) {
                setState(() => selectedAddress = toSet);
              }
            });
          }
        }

        final currentLoc = locationService.locationNotifier.value;
        final bool hasAddress = currentDisplayAddress != null;
        final String label = hasAddress
            ? (currentDisplayAddress.label.isNotEmpty
                  ? currentDisplayAddress.label
                  : 'Delivery Address')
            : (currentLoc?.label != null && currentLoc!.label!.isNotEmpty
                  ? currentLoc.label!
                  : 'Select Location');
        final String fullAddress = hasAddress
            ? (currentDisplayAddress.addressLine.isNotEmpty
                  ? currentDisplayAddress.addressLine
                  : (currentDisplayAddress.city ?? ''))
            : (currentLoc != null && currentLoc.address.isNotEmpty
                  ? currentLoc.address
                  : 'Add delivery address');

        return Container(
          margin: EdgeInsets.only(bottom: 12.h),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16.w),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.04),
                spreadRadius: 1,
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Material(
            color: Colors.transparent,
            borderRadius: BorderRadius.circular(16.w),
            child: InkWell(
              borderRadius: BorderRadius.circular(16.w),
              onTap: () => _changeAddress(context),
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 11.h),
                child: Row(
                  children: [
                    Container(
                      padding: EdgeInsets.all(7.w),
                      decoration: BoxDecoration(
                        color: _themeLightBg(),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.location_on,
                        color: _themePrimary(),
                        size: 18.sp,
                      ),
                    ),
                    SizedBox(width: 10.w),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Row(
                            children: [
                              Text(
                                'Delivering to ',
                                style: TextStyle(
                                  fontSize: 13.5.sp,
                                  fontWeight: FontWeight.w700,
                                  color: const Color(0xFF1E242B),
                                ),
                              ),
                              Flexible(
                                child: Text(
                                  label,
                                  style: TextStyle(
                                    fontSize: 13.5.sp,
                                    fontWeight: FontWeight.w800,
                                    color: _themePrimary(),
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                          SizedBox(height: 2.h),
                          Text(
                            fullAddress,
                            style: TextStyle(
                              fontSize: 11.5.sp,
                              color: const Color(0xFF64748B),
                              fontWeight: FontWeight.w500,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                    SizedBox(width: 8.w),
                    Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: 12.w,
                        vertical: 5.h,
                      ),
                      decoration: BoxDecoration(
                        color: _themeLightBg(),
                        borderRadius: BorderRadius.circular(20.w),
                        border: Border.all(color: _themeBorder(), width: 0.8),
                      ),
                      child: Text(
                        hasAddress ? 'Change' : 'Add',
                        style: TextStyle(
                          fontSize: 12.sp,
                          fontWeight: FontWeight.w800,
                          color: _themePrimary(),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildDeliverySlotsSection(List<SlotModel> slots) {
    if (slots.isEmpty) {
      return _buildSectionCard(
        title: 'Delivery Slots',
        child: Padding(
          padding: EdgeInsets.symmetric(vertical: 8.h),
          child: Row(
            children: [
              Icon(
                Icons.access_time_rounded,
                color: Colors.orange.shade700,
                size: 20.w,
              ),
              SizedBox(width: 8.w),
              Expanded(
                child: Text(
                  'No delivery slots available for today. Please try again later.',
                  style: TextStyle(
                    fontSize: 12.sp,
                    color: Colors.grey.shade700,
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }

    if (selectedSlotUuid == null && slots.isNotEmpty) {
      final firstUpcoming = slots.firstWhere(
        (s) => !s.isPassedToday(),
        orElse: () => slots.first,
      );
      selectedSlotUuid = firstUpcoming.uuId;
      selectedSlotLabel = firstUpcoming.displayLabel();
    }

    return _buildSectionCard(
      title: 'Delivery Slots',
      child: Column(
        children: slots.map((slot) {
          bool isSelected = selectedSlotUuid == slot.uuId;
          final labelText = slot.displayLabel();
          return GestureDetector(
            onTap: () => setState(() {
              selectedSlotUuid = slot.uuId;
              selectedSlotLabel = labelText;
            }),
            child: Container(
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                border: Border.all(
                  color: isSelected ? _themePrimary() : Colors.grey.shade300,
                ),
                borderRadius: BorderRadius.circular(12),
                color: isSelected
                    ? _themePrimary().withValues(alpha: 0.05)
                    : Colors.white,
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.access_time_rounded,
                    color: isSelected ? _themePrimary() : Colors.grey.shade600,
                    size: 22,
                  ),
                  SizedBox(width: 12.w),
                  Expanded(
                    child: Text(
                      labelText,
                      style: TextStyle(
                        fontWeight: isSelected
                            ? FontWeight.bold
                            : FontWeight.w500,
                        fontSize: 14.sp,
                      ),
                    ),
                  ),
                  if (isSelected)
                    Icon(Icons.check_circle, color: _themePrimary(), size: 20.w)
                  else
                    Icon(
                      Icons.radio_button_off,
                      color: Colors.grey.shade400,
                      size: 20.w,
                    ),
                ],
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildLoadedCart(model.CartData cartData, {bool isLoading = false}) {
    final items = cartData.items ?? [];
    return Column(
      children: [
        Expanded(
          child: RefreshIndicator(
            onRefresh: () async {
              logger.i('🔄 CartPage: Pull-to-refresh triggered');
              setState(() {
                _isInitialFetchInProgress = true;
                _hasStartedLoading = false;
              });
              _checkoutBloc.add(LoadCheckoutDataEvent());
              final loc = locationService.locationNotifier.value;
              context.read<CartBloc>().add(
                GetCartListEvent(lat: loc?.lat ?? 0.0, lng: loc?.lng ?? 0.0),
              );
              // Wait for a loading state to start so the indicator stays visible
              await Future.delayed(const Duration(milliseconds: 600));
            },
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: EdgeInsets.all(16.w),
              child: BlocBuilder<CheckoutBloc, CheckoutState>(
                bloc: _checkoutBloc,
                builder: (context, checkoutState) {
                  final settings = checkoutState is CheckoutLoaded
                      ? checkoutState.settings
                      : _orderSettings;
                  final slots = checkoutState is CheckoutLoaded
                      ? checkoutState.slots
                      : (_cachedSlots ?? <SlotModel>[]);
                  final bool isSlotMode =
                      _isSlotWise(settings, cartData) ||
                      (!_isAutoAssign(settings, cartData) &&
                          !_isFoodCart(cartData));

                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Delivering To Header
                      _buildDeliveringToHeader(context),

                      // Items card
                      Container(
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.05),
                              spreadRadius: 1,
                              blurRadius: 10,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        padding: EdgeInsets.all(16.w),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Cart items list
                            ListView.builder(
                              shrinkWrap: true,
                              physics: const NeverScrollableScrollPhysics(),
                              padding: EdgeInsets.zero,
                              itemCount: items.length,
                              itemBuilder: (context, index) =>
                                  _buildCartItem(
                                        context,
                                        items[index],
                                        index,
                                        totalCount: items.length,
                                        isLoading: isLoading,
                                      )
                                      .animate()
                                      .fadeIn(delay: (40 * index).ms)
                                      .slideY(begin: 0.08, end: 0),
                            ),
                            SizedBox(height: 12.h),
                            Row(
                              children: [
                                // Add more items button
                                Expanded(
                                  child: Material(
                                    color: Colors.transparent,
                                    child: InkWell(
                                      borderRadius: BorderRadius.circular(12.w),
                                      onTap: () async {
                                        final bool isFood = _isFoodCart(
                                          cartData,
                                        );
                                        if (isFood) {
                                          int vendorId = 0;
                                          String vendorName = 'Restaurant';
                                          String vendorImage = '';

                                          for (final it
                                              in (cartData.items ?? [])) {
                                            if (it.vendorItem != null) {
                                              if (vendorId == 0 &&
                                                  (it.vendorItem!.vendorId ??
                                                          0) >
                                                      0) {
                                                vendorId =
                                                    it.vendorItem!.vendorId!;
                                              }
                                              if (vendorName == 'Restaurant' &&
                                                  it.vendorItem!.entityName !=
                                                      null &&
                                                  it
                                                      .vendorItem!
                                                      .entityName!
                                                      .isNotEmpty) {
                                                vendorName =
                                                    it.vendorItem!.entityName!;
                                              }
                                              if (vendorImage.isEmpty &&
                                                  it.vendorItem!.entityImage !=
                                                      null &&
                                                  it
                                                      .vendorItem!
                                                      .entityImage!
                                                      .isNotEmpty) {
                                                vendorImage =
                                                    it.vendorItem!.entityImage!;
                                              }
                                            }
                                          }

                                          if (vendorId == 0) {
                                            vendorId = await FoodCartDb.instance
                                                .getVendorId();
                                          }

                                          if (vendorId > 0 && context.mounted) {
                                            logger.i(
                                              '🛍️ CartPage: User tapped "Add more items" → opening restaurant $vendorId ($vendorName)',
                                            );
                                            await context.push(
                                              AppRoutePath.restaurantDetails,
                                              extra: {
                                                "id": vendorId,
                                                "name": vendorName,
                                                "image": vendorImage,
                                              },
                                            );
                                            if (context.mounted) {
                                              final loc = locationService
                                                  .locationNotifier
                                                  .value;
                                              context.read<CartBloc>().add(
                                                GetCartListEvent(
                                                  lat: loc?.lat ?? 0.0,
                                                  lng: loc?.lng ?? 0.0,
                                                ),
                                              );
                                            }
                                            return;
                                          }
                                        }

                                        logger.i(
                                          '🛍️ CartPage: User tapped "Add more items" (Mart) → popping back to previous screen',
                                        );
                                        if (context.mounted) {
                                          if (context.canPop()) {
                                            context.pop();
                                          } else if (Navigator.of(context)
                                              .canPop()) {
                                            Navigator.of(context).pop();
                                          } else {
                                            context.go(
                                              '/?fromCart=true&isFood=${widget.isFood}',
                                            );
                                          }
                                        }
                                      },
                                      child: Container(
                                        padding: EdgeInsets.symmetric(
                                          vertical: 10.h,
                                          horizontal: 8.w,
                                        ),
                                        decoration: BoxDecoration(
                                          color: _themeLightBg(cartData),
                                          borderRadius: BorderRadius.circular(
                                            12.w,
                                          ),
                                          border: Border.all(
                                            color: _themeBorder(cartData),
                                            width: 1,
                                          ),
                                        ),
                                        child: Row(
                                          mainAxisAlignment:
                                              MainAxisAlignment.center,
                                          children: [
                                            Icon(
                                              Icons.add_circle_outline_rounded,
                                              size: 16.sp,
                                              color: _themePrimary(cartData),
                                            ),
                                            SizedBox(width: 6.w),
                                            Text(
                                              'Add more items',
                                              style: TextStyle(
                                                color: _themePrimary(cartData),
                                                fontWeight: FontWeight.w800,
                                                fontSize: 12.5.sp,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                ),

                                SizedBox(width: 10.w),

                                // Clear all items button
                                Expanded(
                                  child: Material(
                                    color: Colors.transparent,
                                    child: InkWell(
                                      borderRadius: BorderRadius.circular(12.w),
                                      onTap: () {
                                        logger.w(
                                          '🗑️ CartPage: User tapped "Clear all items"',
                                        );
                                        _removeAppliedWalletOnCartChange();
                                        context.read<CartBloc>().add(
                                          ClearCartEvent(),
                                        );
                                      },
                                      child: Container(
                                        padding: EdgeInsets.symmetric(
                                          vertical: 10.h,
                                          horizontal: 8.w,
                                        ),
                                        decoration: BoxDecoration(
                                          color: const Color(0xFFFFF1F2),
                                          borderRadius: BorderRadius.circular(
                                            12.w,
                                          ),
                                          border: Border.all(
                                            color: const Color(0xFFFFD2D7),
                                            width: 1,
                                          ),
                                        ),
                                        child: Row(
                                          mainAxisAlignment:
                                              MainAxisAlignment.center,
                                          children: [
                                            Icon(
                                              Icons.delete_outline_rounded,
                                              size: 16.sp,
                                              color: const Color(0xFFE11D48),
                                            ),
                                            SizedBox(width: 6.w),
                                            Text(
                                              'Clear all items',
                                              style: TextStyle(
                                                color: const Color(0xFFE11D48),
                                                fontWeight: FontWeight.w700,
                                                fontSize: 12.5.sp,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      SizedBox(height: 14.h),
                      // 1. Combined Offers & Wallet Section
                      _buildOffersAndWalletCard(
                        context,
                        cartData,
                        isLoading: isLoading,
                      ),
                      SizedBox(height: 14.h),

                      // 2. Bill Details
                      _buildBillDetailsCard(cartData, isLoading: isLoading),
                      SizedBox(height: 16.h),

                      // CHECKOUT SECTIONS

                      // Delivery Information Section
                      // _buildDeliveryInfoSection(
                      //   cartData.deliveryInfo?.deliveryCharge ?? 0.0,
                      // ),
                      if (isSlotMode) ...[
                        if (settings != null)
                          _buildDeliverySlotsSection(slots)
                        else if (checkoutState is CheckoutLoading) ...[
                          // Delivery Slots Shimmer
                          _buildSectionCard(
                            title: 'Delivery Slots',
                            child: Column(
                              children: [
                                ShimmerPlaceholder.rounded(
                                  height: 45,
                                  width: double.infinity,
                                ),
                              ],
                            ),
                          ),
                        ] else
                          _buildDeliverySlotsSection(slots),
                      ],

                      SizedBox(height: 16.h),
                      _buildCustomerNoteSection(),
                      SizedBox(height: 16.h),
                      _buildNoteCard(),
                      const SizedBox(height: 20),
                    ],
                  );
                },
              ),
            ),
          ),
        ),
        _buildBottomCheckoutBar(cartData, isLoading: isLoading),
      ],
    );
  }

  // ── Empty Cart UI ─────────────────────────────────────────────────────────

  Widget _buildEmptyCart() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.shopping_cart_outlined,
            size: 100,
            color: Colors.grey.shade400,
          ),
          SizedBox(height: 20.h),
          Padding(
            padding: EdgeInsets.symmetric(horizontal: 24.w),
            child: const Text(
              'Your cart is empty',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: Colors.black54,
              ),
            ),
          ),
          SizedBox(height: 12.h),
          Padding(
            padding: EdgeInsets.symmetric(horizontal: 36.w),
            child: const Text(
              'Add items to start building your cart.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 16, color: Colors.grey),
            ),
          ),
        ],
      ),
    );
  }

  void _handleBackNavigation() {
    logger.i('⬅️ CartPage: Back navigation triggered');
    if (context.canPop()) {
      context.pop();
    } else if (Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
    } else {
      context.go(AppRoutePath.home);
    }
  }

  // ── Build ─────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    logger.d('🏗️ CartPage: build() called');

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, color: Colors.black),
          onPressed: _handleBackNavigation,
        ),
        title: const Text(
          'Your Cart',
          style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold),
        ),
        backgroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
      ),
      body: PopScope(
        canPop: false,
        onPopInvokedWithResult: (didPop, result) {
          if (didPop) return;
          _handleBackNavigation();
        },
        child: MultiBlocListener(
          listeners: [
            BlocListener<CheckoutBloc, CheckoutState>(
              bloc: _checkoutBloc,
              listener: (context, state) {
                if (state is CheckoutLoaded) {
                  final activeGateway = PaymentOrchestratorService.instance
                      .determineGatewayFromOrderSettings(state.settings);
                  logger.i(
                    '⚙️ CartPage: Order settings loaded — mode="${state.settings.mode ?? state.settings.autoAssignMode}", '
                    'activeGateway=${activeGateway.name}, isAutoAssign=${_isAutoAssign(state.settings)}, '
                    'isSlotWise=${_isSlotWise(state.settings)}, slotsCount=${state.slots.length}',
                  );
                  setState(() {
                    _activePaymentGateway = activeGateway;
                    _orderSettings = state.settings;
                    _cachedSlots = state.slots;
                    if (state.slots.isNotEmpty && selectedSlotUuid == null) {
                      final firstUpcoming = state.slots.firstWhere(
                        (s) => !s.isPassedToday(),
                        orElse: () => state.slots.first,
                      );
                      selectedSlotUuid = firstUpcoming.uuId;
                      selectedSlotLabel = firstUpcoming.displayLabel();
                    }
                    final bool isCod = state.settings.isCodEnabled;
                    final bool isOnline = state.settings.isOnlineEnabled;
                    if (isCod && !isOnline) {
                      selectedPaymentMethod = 'COD (Cash on Delivery)';
                    } else if (isOnline && !isCod) {
                      selectedPaymentMethod = 'UPI';
                    } else {
                      selectedPaymentMethod ??= isCod
                          ? 'COD (Cash on Delivery)'
                          : 'UPI';
                    }
                  });
                } else if (state is OrderPlacedSuccess) {
                  setState(() {
                    _isOrderPlaced = true;
                    _appliedWalletPoints = 0;
                    _appliedCouponCode = null;
                  });
                  SecureStorage.saveAppliedWalletPoints(0);
                  SecureStorage.saveSelectedCouponCode('');
                  isFoodCart = false;
                  globalCart.clear();
                  saveCartToStorage();
                  FoodCartDb.instance.clearCart();
                  context.read<CartBloc>().add(ClearCartEvent(isSilent: true));
                  context.read<FoodCartBloc>().add(
                    ClearCartEvent(isSilent: true),
                  );
                  context.pushReplacement(
                    AppRoutePath.success,
                    extra: widget.isFood,
                  );
                } else if (state is OrderPlacedFailure) {
                  String cleanMessage = state.message;
                  if (cleanMessage.startsWith('Invalid Request: ')) {
                    cleanMessage = cleanMessage.replaceFirst(
                      'Invalid Request: ',
                      '',
                    );
                  }
                  showDialog(
                    context: context,
                    builder: (ctx) => AlertDialog(
                      backgroundColor: Colors.white,
                      surfaceTintColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      title: Row(
                        children: [
                          const Icon(Icons.error_outline, color: Colors.red),
                          const SizedBox(width: 8),
                          Text(
                            'Cannot Place Order',
                            style: TextStyle(
                              fontSize: 18.sp,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                      content: Text(
                        cleanMessage,
                        style: const TextStyle(fontSize: 15),
                      ),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.of(ctx).pop(),
                          child: const Text(
                            'OK',
                            style: TextStyle(fontWeight: FontWeight.bold),
                          ),
                        ),
                      ],
                    ),
                  );
                }
              },
            ),
            BlocListener<AddressBloc, AddressState>(
              listener: (context, state) async {
                if (state is AddressLoaded && state.addresses.isNotEmpty) {
                  final savedUuid =
                      await SecureStorage.getSelectedAddressUuid();
                  final prevAddressUuid =
                      selectedAddress?.uuId ?? selectedAddress?.id?.toString();
                  final resolved = _findSelectedAddress(
                    state.addresses,
                    targetUuid: savedUuid,
                  );

                  if (resolved != null && mounted) {
                    setState(() {
                      selectedAddress = resolved;
                    });
                    final newAddressUuid =
                        resolved.uuId ?? resolved.id?.toString();
                    if (newAddressUuid != null) {
                      await SecureStorage.saveSelectedAddressUuid(
                        newAddressUuid,
                      );
                    }
                    logger.i(
                      '🛒 CartPage: AddressLoaded - selectedAddress set to "${resolved.label}"',
                    );
                    // Only re-calculate if address changed from an already selected address
                    if (prevAddressUuid != null &&
                        prevAddressUuid != newAddressUuid) {
                      if (_isFoodCart()) {
                        _triggerCalculateTotals();
                      } else if (context.mounted) {
                        final loc = locationService.locationNotifier.value;
                        context.read<CartBloc>().add(
                          GetCartListEvent(
                            lat: loc?.lat ?? 0.0,
                            lng: loc?.lng ?? 0.0,
                          ),
                        );
                      }
                    }
                  }
                }
              },
            ),
            BlocListener<WalletBloc, WalletState>(
              bloc: _walletBloc,
              listener: (context, state) {
                if (state is WalletActionSuccess) {
                  // If Apply Wallet dialog is open, close it (do NOT pop the cart page itself)
                  if (_isApplyWalletDialogOpen &&
                      Navigator.of(context).canPop()) {
                    _isApplyWalletDialogOpen = false;
                    Navigator.of(context).pop();
                  }
                  if (_isFoodCart()) {
                    _triggerCalculateTotals();
                  } else {
                    final loc = locationService.locationNotifier.value;
                    context.read<CartBloc>().add(
                      GetCartListEvent(
                        lat: loc?.lat ?? 0.0,
                        lng: loc?.lng ?? 0.0,
                      ),
                    );
                  }
                } else if (state is WalletActionError) {
                  SnackbarUtils.showErrorSnackbar(context, state.message);
                  // If it's already applied, refresh the cart to sync UI
                  if (state.message.toLowerCase().contains('already applied')) {
                    if (_isFoodCart()) {
                      _triggerCalculateTotals();
                    } else {
                      final loc = locationService.locationNotifier.value;
                      context.read<CartBloc>().add(
                        GetCartListEvent(
                          lat: loc?.lat ?? 0.0,
                          lng: loc?.lng ?? 0.0,
                        ),
                      );
                    }
                  }
                }
              },
            ),
            if (widget.isFood && _foodOrderBloc != null)
              BlocListener<FoodOrderBloc, FoodOrderState>(
                bloc: _foodOrderBloc,
                listener: (context, state) {
                  if (state is FoodOrderPlacedSuccess) {
                    setState(() {
                      _isOrderPlaced = true;
                      _appliedWalletPoints = 0;
                      _appliedCouponCode = null;
                    });
                    SecureStorage.saveAppliedWalletPoints(0);
                    SecureStorage.saveSelectedCouponCode('');
                    // Clear items
                    isFoodCart = false;
                    globalCart.clear();
                    saveCartToStorage();
                    FoodCartDb.instance.clearCart();
                    context.read<FoodCartBloc>().add(
                      ClearCartEvent(isSilent: true),
                    );
                    context.read<CartBloc>().add(
                      ClearCartEvent(isSilent: true),
                    );
                    context.pushReplacement(AppRoutePath.success, extra: true);
                  } else if (state is FoodOrderPlacedFailure) {
                    showDialog(
                      context: context,
                      builder: (ctx) => AlertDialog(
                        backgroundColor: Colors.white,
                        surfaceTintColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        title: Row(
                          children: [
                            const Icon(Icons.error_outline, color: Colors.red),
                            const SizedBox(width: 8),
                            Text(
                              'Cannot Place Order',
                              style: TextStyle(
                                fontSize: 18.sp,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                        content: Text(
                          state.message,
                          style: const TextStyle(fontSize: 15),
                        ),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.of(ctx).pop(),
                            child: const Text(
                              'OK',
                              style: TextStyle(fontWeight: FontWeight.bold),
                            ),
                          ),
                        ],
                      ),
                    );
                  }
                },
              ),
            BlocListener<CartBloc, CartState>(
              listener: (context, state) {
                if (state is CartLoaded) {
                  if (_updatingCartItemId != null) {
                    setState(() => _updatingCartItemId = null);
                  }
                  final cart = state.cartData;
                  final serverCouponCode = cart.couponCode?.trim() ?? '';
                  final hasActiveServerCoupon = serverCouponCode.isNotEmpty;

                  final hasServerCouponDiscount =
                      (cart.discountAmount ?? 0) > 0;

                  if (!hasActiveServerCoupon && !hasServerCouponDiscount) {
                    setState(() => _appliedCouponCode = null);
                    SecureStorage.saveSelectedCouponCode('');
                  } else if (hasActiveServerCoupon &&
                      _appliedCouponCode != serverCouponCode) {
                    setState(() => _appliedCouponCode = serverCouponCode);
                    SecureStorage.saveSelectedCouponCode(serverCouponCode);
                  }

                  final bool itemsChanged = _didCartItemsChange(
                    _lastKnownCartData,
                    cart,
                  );
                  _lastKnownCartData = cart;

                  if (_isCalculatingTotals) {
                    _isCalculatingTotals = false;
                    if (_isInitialFetchInProgress) {
                      setState(() {
                        _isInitialFetchInProgress = false;
                      });
                    }
                  } else {
                    if (cart.items == null || cart.items!.isEmpty) {
                      if (_isInitialFetchInProgress) {
                        setState(() {
                          _isInitialFetchInProgress = false;
                        });
                      }
                    } else {
                      if (_isFoodCart(cart)) {
                        _triggerCalculateTotals();
                      } else if (_isInitialFetchInProgress) {
                        setState(() {
                          _isInitialFetchInProgress = false;
                        });
                      }
                    }
                  }

                  if (itemsChanged) {
                    logger.i(
                      '🔄 CartPage: Cart items changed, automatically removing applied wallet points',
                    );
                    _removeAppliedWalletOnCartChange();
                  } else {
                    final walletData = _walletBloc.state is WalletDataState
                        ? _walletBloc.state as WalletDataState
                        : const WalletDataState();
                    final bool isWalletApplied =
                        walletData.applyStatus == WalletApplyStatus.applied ||
                        _appliedWalletPoints > 0 ||
                        (cart.walletPointsUsed != null &&
                            cart.walletPointsUsed! > 0) ||
                        (cart.walletDiscountAmount != null &&
                            cart.walletDiscountAmount! > 0);
                    if (isWalletApplied) {
                      final double orderTotal =
                          cart.productsTotal ?? cart.totalAmount ?? 0.0;
                      final double discount = _calculateEffectiveWalletDiscount(
                        cart,
                        walletData,
                      );
                      if ((cart.items?.isEmpty ?? true) ||
                          (orderTotal > 0 && discount > orderTotal)) {
                        _removeAppliedWalletOnCartChange();
                      }
                    }
                  }
                } else if (state is CartError) {
                  _isCalculatingTotals = false;
                  setState(() => _updatingCartItemId = null);
                  if (state.message.contains('Unauthorized') ||
                      state.message.contains('401') ||
                      state.message.contains('Token expired')) {
                    SecureStorage.clearAll().then((_) {
                      if (context.mounted) {
                        context.go(AppRoutePath.login);
                      }
                    });
                  } else {
                    SnackbarUtils.showErrorSnackbar(context, state.message);
                  }
                } else if (state is CartActionSuccess ||
                    state is CouponActionSuccess) {
                  if (state is CouponActionSuccess) {
                    final code =
                        state.data?.couponCode?.trim() ??
                        state.cartData?.couponCode?.trim();
                    if (code != null && code.trim().isNotEmpty && mounted) {
                      setState(() {
                        _appliedCouponCode = code.trim();
                        if (state.cartData != null) {
                          _lastKnownCartData = state.cartData;
                        }
                      });
                      SecureStorage.saveSelectedCouponCode(code.trim());
                    } else if (mounted) {
                      setState(() {
                        _appliedCouponCode = null;
                        if (state.cartData != null) {
                          _lastKnownCartData = state.cartData;
                        }
                      });
                      SecureStorage.saveSelectedCouponCode('');
                    }

                    if (_isFoodCart()) {
                      _triggerCalculateTotals();
                    } else {
                      final loc = locationService.locationNotifier.value;
                      context.read<CartBloc>().add(
                        GetCartListEvent(
                          lat: loc?.lat ?? 0.0,
                          lng: loc?.lng ?? 0.0,
                        ),
                      );
                    }
                  } else {
                    final loc = locationService.locationNotifier.value;
                    context.read<CartBloc>().add(
                      GetCartListEvent(
                        lat: loc?.lat ?? 0.0,
                        lng: loc?.lng ?? 0.0,
                      ),
                    );
                  }
                  String msg = state is CartActionSuccess
                      ? state.message
                      : (state as CouponActionSuccess).message;
                  SnackbarUtils.showSuccessSnackbar(context, msg);
                }
              },
            ),
          ],
          child: BlocBuilder<CartBloc, CartState>(
            builder: (context, state) {
              if (state is CartLoading) {
                _hasStartedLoading = true;
              }

              if (_isInitialFetchInProgress &&
                  _hasStartedLoading &&
                  state is CartError) {
                _isInitialFetchInProgress = false;
              }

              if (state is CartLoaded) {
                _lastKnownCartData = state.cartData;
              } else if (state is CartActionSuccess && state.cartData != null) {
                _lastKnownCartData = state.cartData;
              } else if (state is CartLoading && state.cartData != null) {
                _lastKnownCartData = state.cartData;
              } else if (state is CartError && state.cartData != null) {
                _lastKnownCartData = state.cartData;
              }

              if (_isOrderPlaced && _lastKnownCartData != null) {
                return _buildLoadedCart(_lastKnownCartData!, isLoading: false);
              }

              if (_isInitialFetchInProgress) {
                return _buildCartShimmer();
              }

              if (state is CartLoading && _lastKnownCartData != null) {
                return _buildLoadedCart(_lastKnownCartData!, isLoading: true);
              } else if (state is CartLoading) {
                return _buildCartShimmer();
              } else if (state is CartLoaded) {
                final items = state.cartData.items ?? [];
                if (items.isEmpty) {
                  return _buildEmptyCart();
                }
                return _buildLoadedCart(state.cartData, isLoading: false);
              } else if (state is CartError) {
                if (_lastKnownCartData != null &&
                    (_lastKnownCartData!.items?.isNotEmpty ?? false)) {
                  return _buildLoadedCart(
                    _lastKnownCartData!,
                    isLoading: false,
                  );
                }
                return Center(child: Text(state.message));
              }

              // For all other states (CartActionSuccess, CouponActionSuccess, CouponsLoaded, etc.)
              // we show the last known cart data if available.
              if (_lastKnownCartData != null) {
                final isLoading = state is CartLoading;
                return _buildLoadedCart(
                  _lastKnownCartData!,
                  isLoading: isLoading,
                );
              }

              return _buildEmptyCart();
            },
          ),
        ),
      ),
      bottomNavigationBar: const CustomBottomNavBar(currentIndex: 2),
    );
  }

  Widget _buildCartShimmer() {
    return SingleChildScrollView(
      physics: const NeverScrollableScrollPhysics(),
      padding: EdgeInsets.all(16.w),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 0. Delivering To Header Shimmer
          ShimmerPlaceholder.rounded(height: 50, borderRadius: 16),
          SizedBox(height: 12.h),

          // 1. Items Card Shimmer
          Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: Colors.grey.withValues(alpha: 0.15),
                  spreadRadius: 1,
                  blurRadius: 10,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            padding: EdgeInsets.all(16.w),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header row
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    ShimmerPlaceholder.rounded(height: 16, width: 100.w),
                    ShimmerPlaceholder.rounded(height: 14, width: 50.w),
                  ],
                ),
                SizedBox(height: 12.h),
                Divider(color: Colors.grey.shade100, height: 1, thickness: 1),
                SizedBox(height: 16.h),

                // 2 Items in List
                ...List.generate(
                  2,
                  (index) => Column(
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          ShimmerPlaceholder.rounded(
                            width: 60.w,
                            height: 60.w,
                            borderRadius: 12,
                          ),
                          SizedBox(width: 12.w),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                ShimmerPlaceholder.rounded(
                                  height: 15,
                                  width: 120.w,
                                ),
                                SizedBox(height: 6.h),
                                ShimmerPlaceholder.rounded(
                                  height: 12,
                                  width: 80.w,
                                ),
                                SizedBox(height: 8.h),
                                ShimmerPlaceholder.rounded(
                                  height: 20,
                                  width: 100.w,
                                  borderRadius: 6.w,
                                ),
                              ],
                            ),
                          ),
                          SizedBox(width: 12.w),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              ShimmerPlaceholder.rounded(
                                height: 32,
                                width: 75.w,
                                borderRadius: 8,
                              ),
                              SizedBox(height: 10.h),
                              ShimmerPlaceholder.rounded(
                                height: 15,
                                width: 50.w,
                              ),
                            ],
                          ),
                        ],
                      ),
                      if (index < 1) ...[
                        SizedBox(height: 14.h),
                        Divider(
                          color: Colors.grey.shade100,
                          height: 1,
                          thickness: 1,
                        ),
                        SizedBox(height: 14.h),
                      ],
                    ],
                  ),
                ),
                SizedBox(height: 16.h),

                // Add / Clear buttons
                Row(
                  children: [
                    Expanded(
                      child: ShimmerPlaceholder.rounded(
                        height: 40,
                        borderRadius: 10,
                      ),
                    ),
                    SizedBox(width: 15.w),
                    Expanded(
                      child: ShimmerPlaceholder.rounded(
                        height: 40,
                        borderRadius: 10,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          SizedBox(height: 16.h),

          // 2. Combined Offers & Wallet Card Shimmer
          ShimmerPlaceholder.rounded(height: 108, borderRadius: 16),
          SizedBox(height: 14.h),

          // 3. Bill Details Card Shimmer
          Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: Colors.grey.withValues(alpha: 0.15),
                  spreadRadius: 1,
                  blurRadius: 10,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            padding: EdgeInsets.all(16.w),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ShimmerPlaceholder.rounded(height: 14, width: 100.w),
                SizedBox(height: 16.h),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    ShimmerPlaceholder.rounded(height: 12, width: 80.w),
                    ShimmerPlaceholder.rounded(height: 12, width: 40.w),
                  ],
                ),
                SizedBox(height: 12.h),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    ShimmerPlaceholder.rounded(height: 12, width: 90.w),
                    ShimmerPlaceholder.rounded(height: 12, width: 40.w),
                  ],
                ),
                SizedBox(height: 12.h),
                Divider(color: Colors.grey.shade100, height: 1, thickness: 1),
                SizedBox(height: 12.h),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    ShimmerPlaceholder.rounded(height: 14, width: 60.w),
                    ShimmerPlaceholder.rounded(height: 14, width: 50.w),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _showApplyWalletDialog(BuildContext context, int availablePoints) {
    // Determine order total for percentage calculations
    final double orderTotal =
        _lastKnownCartData?.productsTotal ??
        _lastKnownCartData?.totalAmount ??
        0.0;

    final walletState = _walletBloc.state;
    final initialWalletData = walletState is WalletDataState
        ? walletState
        : const WalletDataState();
    final int currentPts =
        initialWalletData.summary?.walletBalancePoints ?? availablePoints;
    final double availRupees =
        initialWalletData.summary?.walletBalanceRupees ?? 0.0;
    final double limitPct = _getEffectiveLimitPercent(
      _lastKnownCartData,
      initialWalletData,
    );
    final double maxRupees = orderTotal > 0
        ? (orderTotal * (limitPct / 100.0))
        : 0.0;
    final double rPerPt = _getEffectivePerPointAmount(
      _lastKnownCartData,
      initialWalletData,
    );
    final int maxPtsFromLimit = rPerPt > 0
        ? (maxRupees / rPerPt).floor()
        : (maxRupees * 5).floor();
    final int initialMaxAllowed = math.min(currentPts, maxPtsFromLimit);

    final String initialText = initialMaxAllowed > 0
        ? initialMaxAllowed.toString()
        : (currentPts > 0 ? currentPts.toString() : '');
    final controller = TextEditingController(text: initialText);
    _isApplyWalletDialogOpen = true;

    showDialog(
      context: context,
      builder: (ctx) => BlocBuilder<WalletBloc, WalletState>(
        bloc: _walletBloc,
        builder: (context, state) {
          final walletData = state is WalletDataState
              ? state
              : const WalletDataState();
          final isLoading = walletData.isActionLoading;

          final currentPoints =
              walletData.summary?.walletBalancePoints ?? availablePoints;
          final double availRs = walletData.summary?.walletBalanceRupees ?? 0.0;
          final String rsFormatted = (availRs == availRs.roundToDouble())
              ? availRs.toInt().toString()
              : availRs.toStringAsFixed(1);
          final int pointsPerRupee = (currentPoints > 0 && availRs > 0)
              ? (currentPoints / availRs).round()
              : 5;
          final double rupeesPerPoint = _getEffectivePerPointAmount(
            _lastKnownCartData,
            walletData,
          );

          final double limitPercent = _getEffectiveLimitPercent(
            _lastKnownCartData,
            walletData,
          );

          // Max rupees that can be paid from wallet (e.g. 60% of order total)
          final double maxAllowedRupees = orderTotal > 0
              ? (orderTotal * (limitPercent / 100.0))
              : 0.0;

          // Max points allowed by the limit
          final int maxPointsFromLimit = rupeesPerPoint > 0
              ? (maxAllowedRupees / rupeesPerPoint).floor()
              : (maxAllowedRupees * pointsPerRupee).floor();

          // Maximum points the user is allowed to apply for this order
          final int maxPointsAllowed = math.min(
            currentPoints,
            maxPointsFromLimit,
          );

          // User can use wallet if they have points, cart has total, and allowed points > 0
          final bool canUseWallet =
              currentPoints > 0 && orderTotal > 0 && maxPointsAllowed > 0;

          return AlertDialog(
            backgroundColor: Colors.white,
            surfaceTintColor: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(24),
            ),
            titlePadding: const EdgeInsets.fromLTRB(20, 18, 20, 0),
            contentPadding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
            actionsPadding: const EdgeInsets.fromLTRB(16, 6, 16, 12),
            title: Row(
              children: [
                Icon(Icons.stars_rounded, color: _themePrimary(), size: 26),
                SizedBox(width: 10.w),
                const Text(
                  'Apply Wallet',
                  style: TextStyle(fontWeight: FontWeight.w900),
                ),
              ],
            ),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: 14.w,
                      vertical: 12.h,
                    ),
                    decoration: BoxDecoration(
                      color: _themeLightBg(),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: _themeBorder(), width: 0.8),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Text(
                                'Available Balance',
                                style: TextStyle(
                                  fontWeight: FontWeight.w600,
                                  fontSize: 13.sp,
                                  color: _themePrimary(),
                                ),
                              ),
                            ),
                            SizedBox(width: 8.w),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  '$currentPoints Pts',
                                  style: TextStyle(
                                    fontWeight: FontWeight.w900,
                                    fontSize: 15.sp,
                                    color: _themePrimary(),
                                  ),
                                ),
                                SizedBox(height: 2.h),
                                Text(
                                  '(Worth ₹$rsFormatted)',
                                  style: TextStyle(
                                    fontWeight: FontWeight.w600,
                                    fontSize: 11.sp,
                                    color: Colors.black54,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                        SizedBox(height: 8.h),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            Container(
                              padding: EdgeInsets.symmetric(
                                horizontal: 8.w,
                                vertical: 3.h,
                              ),
                              decoration: BoxDecoration(
                                color: _themePrimary().withValues(alpha: 0.1),
                                borderRadius: BorderRadius.circular(6),
                                border: Border.all(
                                  color: _themePrimary().withValues(alpha: 0.2),
                                  width: 0.8,
                                ),
                              ),
                              child: Text(
                                (() {
                                  final double perPointAmt =
                                      _getEffectivePerPointAmount(
                                        _lastKnownCartData,
                                        walletData,
                                      );
                                  final String ppFormatted =
                                      (perPointAmt ==
                                          perPointAmt.roundToDouble())
                                      ? perPointAmt.toInt().toString()
                                      : perPointAmt.toStringAsFixed(2);
                                  return '1 Pts = ₹$ppFormatted';
                                })(),
                                style: TextStyle(
                                  fontSize: 10.sp,
                                  fontWeight: FontWeight.w600,
                                  color: _themePrimary(),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  SizedBox(height: 10.h),

                  if (!canUseWallet)
                    Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: 12.w,
                        vertical: 10.h,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.red.shade50,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: Colors.red.shade200,
                          width: 0.8,
                        ),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(
                            Icons.info_outline_rounded,
                            size: 16.sp,
                            color: Colors.red.shade700,
                          ),
                          SizedBox(width: 8.w),
                          Expanded(
                            child: Text(
                              currentPoints <= 0
                                  ? 'You do not have any wallet points to apply.'
                                  : (orderTotal <= 0
                                        ? 'Your cart is empty.'
                                        : 'Wallet points cannot be applied to this order.'),
                              style: TextStyle(
                                color: Colors.red.shade800,
                                fontSize: 12.5.sp,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    )
                  else ...[
                    Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: 12.w,
                        vertical: 8.h,
                      ),
                      decoration: BoxDecoration(
                        color: _themeLightBg(),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: _themeBorder(), width: 0.8),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(
                            Icons.info_outline_rounded,
                            size: 15.sp,
                            color: _themePrimary(),
                          ),
                          SizedBox(width: 6.w),
                          Expanded(
                            child: Text(
                              'Max ${limitPercent.toInt()}% of order value (up to $maxPointsAllowed Pts / ₹${maxAllowedRupees.toStringAsFixed(1)}) can be paid using wallet.',
                              style: TextStyle(
                                fontSize: 11.5.sp,
                                fontWeight: FontWeight.w600,
                                color: _themePrimary(),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    SizedBox(height: 10.h),
                    const Text(
                      'Enter points to apply:',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                        color: Colors.black54,
                      ),
                    ),
                    SizedBox(height: 6.h),
                    TextField(
                      controller: controller,
                      keyboardType: TextInputType.number,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      enabled: !isLoading,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 18,
                      ),
                      decoration: InputDecoration(
                        hintText: 'e.g. $maxPointsAllowed',
                        prefixIcon: Icon(
                          Icons.account_balance_wallet_outlined,
                          color: _themePrimary(),
                        ),
                        filled: true,
                        fillColor: Colors.grey.shade50,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 12,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide(color: Colors.grey.shade300),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide(color: Colors.grey.shade300),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide(
                            color: _themePrimary(),
                            width: 1.5,
                          ),
                        ),
                      ),
                    ),
                    SizedBox(height: 6.h),
                    ValueListenableBuilder<TextEditingValue>(
                      valueListenable: controller,
                      builder: (context, value, _) {
                        final int enteredPts =
                            int.tryParse(value.text.trim()) ?? 0;
                        final double equivalentRupees =
                            enteredPts * rupeesPerPoint;
                        final String rsText =
                            (equivalentRupees ==
                                equivalentRupees.roundToDouble())
                            ? equivalentRupees.toInt().toString()
                            : equivalentRupees.toStringAsFixed(2);
                        final bool isOverLimit = enteredPts > maxPointsAllowed;

                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              padding: EdgeInsets.symmetric(
                                horizontal: 12.w,
                                vertical: 8.h,
                              ),
                              decoration: BoxDecoration(
                                color: isOverLimit
                                    ? Colors.red.shade50
                                    : _themeLightBg(),
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(
                                  color: isOverLimit
                                      ? Colors.red.shade200
                                      : _themeBorder(),
                                  width: 0.7,
                                ),
                              ),
                              child: Row(
                                children: [
                                  Icon(
                                    Icons.currency_rupee_rounded,
                                    size: 14.sp,
                                    color: isOverLimit
                                        ? Colors.red.shade700
                                        : _themePrimary(),
                                  ),
                                  SizedBox(width: 4.w),
                                  Text(
                                    'Discount: ₹$rsText',
                                    style: TextStyle(
                                      fontSize: 12.5.sp,
                                      fontWeight: FontWeight.w700,
                                      color: isOverLimit
                                          ? Colors.red.shade700
                                          : _themePrimary(),
                                    ),
                                  ),
                                  const Spacer(),
                                  Text(
                                    (() {
                                      final double perPointAmt =
                                          _getEffectivePerPointAmount(
                                            _lastKnownCartData,
                                            walletData,
                                          );
                                      final String ppFormatted =
                                          (perPointAmt ==
                                              perPointAmt.roundToDouble())
                                          ? perPointAmt.toInt().toString()
                                          : perPointAmt.toStringAsFixed(2);
                                      return '(1 Pts = ₹$ppFormatted)';
                                    })(),
                                    style: TextStyle(
                                      fontSize: 11.sp,
                                      fontWeight: FontWeight.w500,
                                      color: isOverLimit
                                          ? Colors.red.shade700
                                          : Colors.grey.shade600,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            if (isOverLimit) ...[
                              SizedBox(height: 4.h),
                              Padding(
                                padding: EdgeInsets.only(left: 4.w),
                                child: Text(
                                  'Exceeds maximum allowed ($maxPointsAllowed Pts)',
                                  style: TextStyle(
                                    fontSize: 11.sp,
                                    fontWeight: FontWeight.w600,
                                    color: Colors.red.shade700,
                                  ),
                                ),
                              ),
                            ],
                          ],
                        );
                      },
                    ),
                  ],
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: isLoading
                    ? null
                    : () {
                        _isApplyWalletDialogOpen = false;
                        Navigator.pop(ctx);
                      },
                child: Text(
                  'Cancel',
                  style: TextStyle(
                    color: Colors.grey.shade600,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              if (canUseWallet)
                ElevatedButton(
                  onPressed: isLoading
                      ? null
                      : () {
                          final pts = int.tryParse(controller.text.trim()) ?? 0;
                          if (pts <= 0) {
                            SnackbarUtils.showErrorSnackbar(
                              ctx,
                              'Please enter points greater than 0',
                            );
                            return;
                          }
                          if (pts > currentPoints) {
                            SnackbarUtils.showErrorSnackbar(
                              ctx,
                              'Entered points exceed available balance of $currentPoints pts',
                            );
                            return;
                          }
                          if (pts > maxPointsAllowed) {
                            SnackbarUtils.showErrorSnackbar(
                              ctx,
                              'You can apply at most $maxPointsAllowed pts (${limitPercent.toInt()}% of order value)',
                            );
                            return;
                          }

                          if (widget.isFood) {
                            setState(() {
                              _appliedWalletPoints = pts;
                            });
                            SecureStorage.saveAppliedWalletPoints(pts).then((
                              _,
                            ) {
                              if (context.mounted) {
                                _isApplyWalletDialogOpen = false;
                                Navigator.pop(ctx);
                                _triggerCalculateTotals();
                                SnackbarUtils.showSuccessSnackbar(
                                  context,
                                  '$pts wallet points applied successfully!',
                                );
                              }
                            });
                          } else {
                            setState(() {
                              _appliedWalletPoints = pts;
                            });
                            _walletBloc.add(ApplyWalletPoints(pts));
                          }
                        },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _themePrimary(),
                    foregroundColor: Colors.white,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 24,
                      vertical: 12,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: isLoading
                      ? const SizedBox(
                          height: 18,
                          width: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Text(
                          'Apply Points',
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                ),
            ],
          );
        },
      ),
    ).then((_) {
      _isApplyWalletDialogOpen = false;
    });
  }
}

class _BillScallopTopClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) {
    final path = Path();
    const double waveWidth = 14.0;
    const double waveHeight = 4.0;
    final int count = (size.width / waveWidth).ceil();
    final double step = size.width / count;

    path.moveTo(0, waveHeight);
    for (int i = 0; i < count; i++) {
      final double startX = i * step;
      path.quadraticBezierTo(startX + step / 2, 0, startX + step, waveHeight);
    }
    path.lineTo(size.width, size.height);
    path.lineTo(0, size.height);
    path.close();
    return path;
  }

  @override
  bool shouldReclip(covariant CustomClipper<Path> oldClipper) => false;
}
