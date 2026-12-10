import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../config/injector_conf.dart';
import '../../../../core/storage/secure_storage.dart';
import '../../../../core/storage/food_cart_db.dart';
import '../../../../core/utils/responsive_utils.dart';
import '../../../../core/utils/logger.dart';
import '../../bloc/cart_bloc.dart';
import '../../bloc/cart_event.dart';
import '../../bloc/food_cart_bloc.dart';
import '../../domain/usecase/cart_usecases.dart';

enum ConflictType {
  foodVsGrocery,
  groceryVsFood,
  differentRestaurant,
}

class CartConflictDialog extends StatelessWidget {
  final ConflictType conflictType;
  final String? customMessage;
  final VoidCallback onClearAndAdd;
  final VoidCallback? onKeepExisting;
  final bool isFood;

  const CartConflictDialog({
    super.key,
    required this.conflictType,
    this.customMessage,
    required this.onClearAndAdd,
    this.onKeepExisting,
    this.isFood = true,
  });

  static bool _isShowing = false;

  static Future<bool?> showConflictDialog(
    BuildContext context, {
    ConflictType conflictType = ConflictType.differentRestaurant,
    String? message,
    required VoidCallback onClearAndAdd,
    VoidCallback? onKeepExisting,
    bool isFood = true,
  }) async {
    if (_isShowing) return false;
    _isShowing = true;
    try {
      final result = await showDialog<bool>(
        context: context,
        useRootNavigator: true,
        barrierDismissible: true,
        barrierColor: Colors.black.withValues(alpha: 0.55),
        builder: (dialogCtx) => CartConflictDialog(
          conflictType: conflictType,
          customMessage: message,
          onClearAndAdd: onClearAndAdd,
          onKeepExisting: onKeepExisting,
          isFood: isFood,
        ),
      );
      if (result != true) {
        onKeepExisting?.call();
      }
      return result;
    } finally {
      _isShowing = false;
    }
  }

  static Future<bool?> show(
    BuildContext context, {
    required ConflictType conflictType,
    String? customMessage,
    required VoidCallback onClearAndAdd,
    VoidCallback? onKeepExisting,
    bool isFood = true,
  }) {
    return showConflictDialog(
      context,
      conflictType: conflictType,
      message: customMessage,
      onClearAndAdd: onClearAndAdd,
      onKeepExisting: onKeepExisting,
      isFood: isFood,
    );
  }

  @override
  Widget build(BuildContext context) {
    final primaryColor = isFood
        ? const Color(0xFFFF6600) // Food Orange
        : const Color(0xFF2E7D32); // Grocery Green
    
    String title = 'Items from another restaurant';
    String message = '';

    if (customMessage != null && customMessage!.trim().isNotEmpty) {
      message = customMessage!.trim();
      if (message.toLowerCase().contains('grocery')) {
        title = 'Items already in cart';
      } else if (message.toLowerCase().contains('another restaurant')) {
        title = 'Items from another restaurant';
      }
    } else {
      switch (conflictType) {
        case ConflictType.foodVsGrocery:
          title = 'Items already in cart';
          message = 'Your cart contains grocery products. Please clear your cart first.';
          break;
        case ConflictType.groceryVsFood:
          title = 'Items already in cart';
          message = 'Your cart contains restaurant products. Please clear your cart first.';
          break;
        case ConflictType.differentRestaurant:
          title = 'Items from another restaurant';
          message = 'Your cart contains items from another restaurant. Please clear your cart first.';
          break;
      }
    }

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24.w)),
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.white,
      insetPadding: EdgeInsets.symmetric(horizontal: 32.w),
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 24.h),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Circular badge with matching theme icon
            Container(
              width: 64.w,
              height: 64.w,
              decoration: BoxDecoration(
                color: isFood
                    ? const Color(0xFFFFF3E0)
                    : const Color(0xFFE8F5E9),
                shape: BoxShape.circle,
              ),
              child: Center(
                child: Icon(
                  conflictType == ConflictType.differentRestaurant
                      ? Icons.restaurant_outlined
                      : (isFood
                          ? Icons.restaurant_menu_outlined
                          : Icons.shopping_basket_outlined),
                  color: primaryColor,
                  size: 28.w,
                ),
              ),
            ),
            SizedBox(height: 18.h),
            Text(
              title,
              style: TextStyle(
                fontSize: 17.sp,
                fontWeight: FontWeight.w800,
                color: const Color(0xFF1E293B),
              ),
              textAlign: TextAlign.center,
            ),
            SizedBox(height: 10.h),
            Text(
              message,
              style: TextStyle(
                fontSize: 13.sp,
                color: const Color(0xFF64748B),
                height: 1.45,
              ),
              textAlign: TextAlign.center,
            ),
            SizedBox(height: 24.h),
            // Button 1: Clear Cart & Add Item
            SizedBox(
              width: double.infinity,
              height: 48.h,
              child: ElevatedButton.icon(
                onPressed: () {
                  Navigator.of(context, rootNavigator: true).pop(true);
                  onClearAndAdd();
                },
                icon: Icon(Icons.delete_outline, color: Colors.white, size: 18.w),
                label: Text(
                  'Clear cart & add item',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                    fontSize: 14.sp,
                  ),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: primaryColor,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16.w),
                  ),
                  elevation: 0,
                ),
              ),
            ),
            SizedBox(height: 10.h),
            // Button 2: Keep Existing Items
            SizedBox(
              width: double.infinity,
              height: 48.h,
              child: OutlinedButton.icon(
                onPressed: () {
                  Navigator.of(context, rootNavigator: true).pop(false);
                },
                icon: Icon(Icons.shopping_bag_outlined, color: const Color(0xFF475569), size: 18.w),
                label: Text(
                  'Keep existing items',
                  style: TextStyle(
                    color: const Color(0xFF475569),
                    fontWeight: FontWeight.w700,
                    fontSize: 14.sp,
                  ),
                ),
                style: OutlinedButton.styleFrom(
                  backgroundColor: const Color(0xFFF8FAFC),
                  side: BorderSide(color: Colors.grey.shade200, width: 1),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16.w),
                  ),
                  elevation: 0,
                ),
              ),
            ),
            SizedBox(height: 16.h),
            Text(
              'RESTAURANT POLICY',
              style: TextStyle(
                fontSize: 9.sp,
                fontWeight: FontWeight.w600,
                color: const Color(0xFF94A3B8),
                letterSpacing: 1.2,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

class CartValidationHelper {
  static Future<bool> checkAndShowConflictDialog(
    BuildContext context, {
    required bool isAddingFood,
    int? newVendorId,
    required FutureOr<void> Function() onClearAndAdd,
    VoidCallback? onKeepExisting,
    VoidCallback? onStartLoading,
  }) async {
    final defaultKeepExisting = onKeepExisting ?? () {
      if (context.mounted) {
        if (isAddingFood) {
          context.read<FoodCartBloc>().add(RestoreExistingCartEvent());
        } else {
          context.read<CartBloc>().add(RestoreExistingCartEvent());
        }
      }
    };

    if (isAddingFood) {
      // 1. Check for Grocery Conflict
      final hasGrocery = await _hasGroceryItems();
      if (hasGrocery) {
        if (context.mounted) {
          final result = await CartConflictDialog.show(
            context,
            conflictType: ConflictType.foodVsGrocery,
            onKeepExisting: defaultKeepExisting,
            onClearAndAdd: () async {
              onStartLoading?.call();
              logger.i("🛒 CartValidationHelper: Clearing Grocery cart to add Food item");
              try {
                final cartBloc = getIt.isRegistered<CartBloc>() ? getIt<CartBloc>() : (context.mounted ? context.read<CartBloc>() : null);
                if (cartBloc != null) {
                  cartBloc.add(ClearCartEvent(isSilent: true));
                  await cartBloc.clearCartUseCase.execute(const ClearCartParams(isFood: false));
                  cartBloc.resetCachedCart();
                }
              } catch (e) {
                logger.w("⚠️ Error clearing Grocery cart in CartValidationHelper: $e");
              }
              await SecureStorage.deleteCartData(isFood: false);
              await SecureStorage.saveCartData('', isFood: false);
              await onClearAndAdd();
            },
          );
          return result ?? false;
        }
        return false;
      }

      // 2. Check for Different Restaurant Conflict
      if (newVendorId != null) {
        if (!context.mounted) return false;
        int currentVendorId = 0;
        try {
          final inMemoryCart = context.read<FoodCartBloc>().cachedCart;
          if (inMemoryCart?.items != null && inMemoryCart!.items!.isNotEmpty) {
            for (final item in inMemoryCart.items!) {
              if (item.vendorItem != null &&
                  item.vendorItem!.vendorId != null &&
                  item.vendorItem!.vendorId! > 0) {
                currentVendorId = item.vendorItem!.vendorId!;
                break;
              }
            }
          }
          if (currentVendorId == 0) {
            try {
              final dbItems = await FoodCartDb.instance.getCartItems();
              if (dbItems.isNotEmpty) {
                for (final dbItem in dbItems) {
                  final vId = int.tryParse(dbItem['vendor_id']?.toString() ?? '0') ?? 0;
                  if (vId > 0) {
                    currentVendorId = vId;
                    break;
                  }
                }
              }
            } catch (_) {}
          }
          if (currentVendorId == 0) {
            final data = await SecureStorage.getCartData(isFood: true);
            if (data != null && data.isNotEmpty) {
              final decoded = jsonDecode(data);
              final items = decoded['data']?['items'] as List?;
              if (items != null && items.isNotEmpty) {
                for (final first in items) {
                  final extractedId = int.tryParse(
                    (first['vendor_id'] ??
                     first['vendorId'] ??
                     (first['vendor_item'] is Map
                         ? (first['vendor_item']['vendor_id'] ??
                            (first['vendor_item']['vendor'] is Map
                                ? first['vendor_item']['vendor']['id']
                                : null))
                         : null) ??
                     (first['product'] is Map
                         ? (first['product']['vendor_id'] ??
                            (first['product']['vendor'] is Map
                                ? first['product']['vendor']['id']
                                : null))
                         : null) ??
                     decoded['data']?['vendor_id'] ??
                     0).toString(),
                  ) ?? 0;
                  if (extractedId > 0) {
                    currentVendorId = extractedId;
                    break;
                  }
                }
              }
            }
          }
        } catch (_) {}

        if (currentVendorId != 0 && currentVendorId != newVendorId) {
          if (context.mounted) {
            final result = await CartConflictDialog.show(
              context,
              conflictType: ConflictType.differentRestaurant,
              onKeepExisting: defaultKeepExisting,
              onClearAndAdd: () async {
                onStartLoading?.call();
                logger.i("🛒 CartValidationHelper: Clearing Food cart to add item from different Restaurant");
                try {
                  final foodBloc = getIt.isRegistered<FoodCartBloc>() ? getIt<FoodCartBloc>() : (context.mounted ? context.read<FoodCartBloc>() : null);
                  if (foodBloc != null) {
                    foodBloc.add(ClearCartEvent(isSilent: true));
                    await foodBloc.clearCartUseCase.execute(const ClearCartParams(isFood: true));
                    foodBloc.resetCachedCart();
                  }
                } catch (e) {
                  logger.w("⚠️ Error clearing Food cart in CartValidationHelper: $e");
                }
                await SecureStorage.deleteCartData(isFood: true);
                await SecureStorage.saveCartData('', isFood: true);
                await SecureStorage.saveSelectedCouponCode('');
                await SecureStorage.saveAppliedWalletPoints(0);
                await SecureStorage.saveSelectedVendorUuid('');
                await SecureStorage.saveSelectedVendorName('');
                await SecureStorage.saveSelectedVendorImage('');
                try {
                  await FoodCartDb.instance.clearCart();
                } catch (_) {}
                await onClearAndAdd();
              },
            );
            return result ?? false;
          }
          return false;
        }
      }
    } else {
      // 3. Check for Food Conflict when adding Grocery
      final hasFood = await _hasFoodItems();
      if (hasFood) {
        if (context.mounted) {
          final result = await CartConflictDialog.show(
            context,
            conflictType: ConflictType.groceryVsFood,
            onKeepExisting: defaultKeepExisting,
            onClearAndAdd: () async {
              onStartLoading?.call();
              logger.i("🛒 CartValidationHelper: Clearing Food cart to add Grocery item");
              try {
                final foodBloc = getIt.isRegistered<FoodCartBloc>() ? getIt<FoodCartBloc>() : (context.mounted ? context.read<FoodCartBloc>() : null);
                if (foodBloc != null) {
                  foodBloc.add(ClearCartEvent(isSilent: true));
                  await foodBloc.clearCartUseCase.execute(const ClearCartParams(isFood: true));
                  foodBloc.resetCachedCart();
                }
              } catch (e) {
                logger.w("⚠️ Error clearing Food cart in CartValidationHelper: $e");
              }
              await SecureStorage.deleteCartData(isFood: true);
              await SecureStorage.saveCartData('', isFood: true);
              await SecureStorage.saveSelectedCouponCode('');
              await SecureStorage.saveAppliedWalletPoints(0);
              await SecureStorage.saveSelectedVendorUuid('');
              await SecureStorage.saveSelectedVendorName('');
              await SecureStorage.saveSelectedVendorImage('');
              try {
                await FoodCartDb.instance.clearCart();
              } catch (_) {}
              await onClearAndAdd();
            },
          );
          return result ?? false;
        }
        return false;
      }
    }
    // No conflict, run standard addition flow
    onStartLoading?.call();
    await onClearAndAdd();
    return true;
  }

  static Future<bool> _hasGroceryItems() async {
    try {
      // 1. In-memory CartBloc check
      try {
        final cartBloc = getIt<CartBloc>();
        final inMemCart = cartBloc.cachedCart;
        if (inMemCart != null) {
          final count = inMemCart.totalItems ?? inMemCart.items?.length ?? 0;
          if (count > 0 || (inMemCart.items != null && inMemCart.items!.isNotEmpty)) {
            return true;
          }
        }
      } catch (_) {}

      // 2. Storage check
      final data = await SecureStorage.getCartData(isFood: false);
      if (data != null && data.trim().isNotEmpty && data != '{}') {
        final decoded = jsonDecode(data);
        if (decoded is Map<String, dynamic>) {
          final dataMap = decoded['data'] is Map<String, dynamic>
              ? decoded['data'] as Map<String, dynamic>
              : decoded;
          final items = dataMap['items'] as List?;
          final totalItems = dataMap['total_items'] ?? dataMap['totalItems'];
          if (items != null && items.isNotEmpty) {
            return true;
          }
          if (totalItems is num && totalItems > 0) {
            return true;
          }
        }
      }
    } catch (e) {
      logger.e('❌ CartValidationHelper._hasGroceryItems error: $e');
    }
    return false;
  }

  static Future<bool> _hasFoodItems() async {
    try {
      // 1. In-memory FoodCartBloc check
      try {
        final foodBloc = getIt<FoodCartBloc>();
        final inMemCart = foodBloc.cachedCart;
        if (inMemCart != null) {
          final count = inMemCart.totalItems ?? inMemCart.items?.length ?? 0;
          if (count > 0 || (inMemCart.items != null && inMemCart.items!.isNotEmpty)) {
            return true;
          }
        }
      } catch (_) {}

      // 2. Local SQLite check
      try {
        final dbItems = await FoodCartDb.instance.getCartItems();
        if (dbItems.isNotEmpty) {
          return true;
        }
      } catch (_) {}

      // 3. Storage check
      final data = await SecureStorage.getCartData(isFood: true);
      if (data != null && data.trim().isNotEmpty && data != '{}') {
        final decoded = jsonDecode(data);
        if (decoded is Map<String, dynamic>) {
          final dataMap = decoded['data'] is Map<String, dynamic>
              ? decoded['data'] as Map<String, dynamic>
              : decoded;
          final items = dataMap['items'] as List?;
          final totalItems = dataMap['total_items'] ?? dataMap['totalItems'];
          if (items != null && items.isNotEmpty) {
            return true;
          }
          if (totalItems is num && totalItems > 0) {
            return true;
          }
        }
      }
    } catch (e) {
      logger.e('❌ CartValidationHelper._hasFoodItems error: $e');
    }
    return false;
  }
}
