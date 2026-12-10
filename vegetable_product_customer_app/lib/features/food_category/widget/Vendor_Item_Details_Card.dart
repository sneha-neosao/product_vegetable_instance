import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:vegetable_product_app/config/injector_conf.dart';
import 'package:vegetable_product_app/core/utils/logger.dart';
import 'package:vegetable_product_app/features/restaurant_details/bloc/restaurant_details_bloc.dart';
import 'package:vegetable_product_app/features/restaurant_details/bloc/restaurant_details_event.dart';
import 'package:vegetable_product_app/features/restaurant_details/bloc/restaurant_details_state.dart';
import 'package:vegetable_product_app/remote/models/vendor_model/vendor_item_details_model.dart';

import 'package:vegetable_product_app/features/cart/bloc/cart_state.dart';
import 'package:vegetable_product_app/remote/models/cart_model/cart_model.dart';
import 'package:vegetable_product_app/core/utils/location_service.dart';
import 'package:vegetable_product_app/features/cart/bloc/food_cart_bloc.dart';
import 'package:vegetable_product_app/features/cart/bloc/cart_event.dart';
import '../../../widgets/shimmer_placeholder.dart';
import '../../food_category/widget/veg_nonveg_filter.dart';

import 'package:vegetable_product_app/features/cart/presentation/widgets/cart_conflict_dialog.dart';
import 'package:vegetable_product_app/features/restaurant_details/widget/customization_bottom_sheet.dart';
import 'package:go_router/go_router.dart';
import '../../../core/utils/network_images.dart';
import '../../../core/utils/responsive_utils.dart';
import '../../../routes/app_route_path.dart';
import '../../../widgets/floating_view_cart_bar.dart';
import 'package:vegetable_product_app/core/utils/snackbar_utils.dart';
import '../../restaurant_details/widget/glowy_glassy_tag.dart';

class VenderItemDetailsCard extends StatefulWidget {
  final VendorItemDetailsData item;
  final bool isDeliverable;
  final ScrollController? scrollController;
  final double? fallbackRating;
  final int? fallbackTotalReviews;

  const VenderItemDetailsCard({
    super.key,
    required this.item,
    this.isDeliverable = true,
    this.scrollController,
    this.fallbackRating,
    this.fallbackTotalReviews,
  });

  static void show(
    BuildContext context,
    int itemId,
    bool isDeliverable, {
    double? fallbackRating,
    int? fallbackTotalReviews,
  }) {
    final loc = locationService.locationNotifier.value;
    showDialog(
      context: context,
      useSafeArea: true,
      barrierDismissible: true,
      barrierColor: Colors.black.withValues(alpha: 0.7),
      builder: (modalContext) {
        return Stack(
          alignment: Alignment.center,
          children: [
            Dialog(
              alignment: Alignment.center,
              backgroundColor: Colors.white,
              insetPadding: EdgeInsets.fromLTRB(20.w, 16.h, 20.w, 88.h),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(24.w),
              ),
              clipBehavior: Clip.antiAlias,
              child: BlocProvider(
                create: (context) => getIt<RestaurantDetailsBloc>()
                  ..add(FetchVendorItemDetailsEvent(
                    vendorItemId: itemId,
                    lat: loc?.lat,
                    lng: loc?.lng,
                  )),
                child: BlocBuilder<RestaurantDetailsBloc, RestaurantDetailsState>(
                  builder: (context, state) {
                    if (state.isItemDetailsLoading) {
                      return Container(
                        width: double.infinity,
                        constraints: const BoxConstraints(maxHeight: 450),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            ShimmerPlaceholder.rounded(
                              height: 220,
                              width: double.infinity,
                            ),
                            Padding(
                              padding: const EdgeInsets.all(20.0),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  ShimmerPlaceholder.rounded(height: 24, width: 150),
                                  const SizedBox(height: 12),
                                  ShimmerPlaceholder.rounded(height: 16, width: 250),
                                  const SizedBox(height: 8),
                                  ShimmerPlaceholder.rounded(height: 16, width: 200),
                                ],
                              ),
                            ),
                          ],
                        ),
                      );
                    } else if (state.itemDetailsError != null) {
                      return Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(24.0),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              state.itemDetailsError!,
                              style: const TextStyle(
                                color: Colors.red,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 16),
                            ElevatedButton(
                              onPressed: () => Navigator.pop(modalContext),
                              child: const Text('Close'),
                            ),
                          ],
                        ),
                      );
                    } else if (state.itemDetailsResponse?.data != null) {
                      final item = state.itemDetailsResponse!.data!;
                      return VenderItemDetailsCard(
                        item: item,
                        isDeliverable: isDeliverable,
                        fallbackRating: fallbackRating,
                        fallbackTotalReviews: fallbackTotalReviews,
                      );
                    }
                    return const SizedBox.shrink();
                  },
                ),
              ),
            ),
            Positioned(
              bottom: 20.h,
              left: 0,
              right: 0,
              child: SafeArea(
                top: false,
                bottom: true,
                child: Material(
                  type: MaterialType.transparency,
                  child: FloatingViewCartBar(
                    isFood: true,
                    onTap: () {
                      Navigator.of(modalContext).pop();
                      context.push(AppRoutePath.cart, extra: true);
                    },
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  @override
  State<VenderItemDetailsCard> createState() => _VenderItemDetailsCardState();
}

class _VenderItemDetailsCardState extends State<VenderItemDetailsCard> {
  int _qty = 0;
  bool _isLoadingLocal = false;
  int _currentImageIndex = 0;

  @override
  void initState() {
    super.initState();
    _qty = widget.item.cartQuantity ?? 0;
    // No-op for network state usage

  }

  @override
  void didUpdateWidget(covariant VenderItemDetailsCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.item.cartQuantity != oldWidget.item.cartQuantity) {
      setState(() {
        _qty = widget.item.cartQuantity ?? 0;
      });
    }
    if (widget.item.id != oldWidget.item.id) {
      _currentImageIndex = 0;
    }
  }

  List<String> _getAllImages() {
    final list = <String>[];
    if (widget.item.primaryImage != null && widget.item.primaryImage!.isNotEmpty) {
      list.add(widget.item.primaryImage!);
    }
    if (widget.item.images != null && widget.item.images!.isNotEmpty) {
      for (final img in widget.item.images!) {
        final url = img.itemImage;
        if (url != null && url.isNotEmpty && !list.contains(url)) {
          list.add(url);
        }
      }
    }
    return list;
  }

  Widget _buildQuantitySelector(double price, String image, String name, int currentQty, CartItem? cartItem, bool isLoading) {
    if (!widget.isDeliverable || currentQty == 0) {
      return const SizedBox.shrink();
    }
    return Container(
      width: 76.w,
      height: 36.h,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [
            Color(0xFFFF9933),
            Color(0xFFFF6600),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(10.w),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFFFF6600).withValues(alpha: 0.3),
            blurRadius: 6,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: isLoading 
        ? Center(
            child: SizedBox(
              width: 13.w, height: 13.w, 
              child: const CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
            ),
          )
        : Padding(
            padding: EdgeInsets.symmetric(horizontal: 6.w),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () async {
                    if (cartItem != null) {
                      setState(() { _isLoadingLocal = true; });
                      final loc = locationService.locationNotifier.value;
                      if (currentQty > 1) {
                        context.read<FoodCartBloc>().add(
                          UpdateCartEvent(
                            cartItemId: cartItem.id,
                            quantity: currentQty - 1,
                            lat: loc?.lat ?? 0.0,
                            lng: loc?.lng ?? 0.0,
                          ),
                        );
                      } else {
                        context.read<FoodCartBloc>().add(
                          RemoveCartItemEvent(cartItem.id),
                        );
                      }
                    }
                  },
                  child: Padding(
                    padding: EdgeInsets.symmetric(horizontal: 2.w, vertical: 4.h),
                    child: const Icon(Icons.remove, color: Colors.white, size: 16),
                  ),
                ),
                Text(
                  currentQty.toString(),
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w900,
                    fontSize: 14.sp,
                  ),
                ),
                GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () async {
                    if (cartItem != null) {
                      setState(() { _isLoadingLocal = true; });
                      final loc = locationService.locationNotifier.value;
                      context.read<FoodCartBloc>().add(
                        UpdateCartEvent(
                          cartItemId: cartItem.id,
                          quantity: currentQty + 1,
                          lat: loc?.lat ?? 0.0,
                          lng: loc?.lng ?? 0.0,
                        ),
                      );
                    }
                  },
                  child: Padding(
                    padding: EdgeInsets.symmetric(horizontal: 2.w, vertical: 4.h),
                    child: const Icon(Icons.add, color: Colors.white, size: 16),
                  ),
                ),
              ],
            ),
          ),
    );
  }

  void _refreshCartBloc() {
    try {
      if (mounted) {
        final loc = locationService.locationNotifier.value;
        context.read<FoodCartBloc>().add(
          GetCartListEvent(lat: loc?.lat ?? 0.0, lng: loc?.lng ?? 0.0),
        );
      }
    } catch (e) {
      logger.w(
        '⚠️ VendorItemDetailsCard: FoodCartBloc not found in context — $e',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final item = widget.item;
    final imageList = _getAllImages();
    final price = item.salePrice ?? 0.0;
    final String imageUrl = imageList.isNotEmpty ? imageList.first : '';

    final double? effectiveRating = (item.avgRating != null && item.avgRating! > 0)
        ? item.avgRating
        : ((widget.fallbackRating != null && widget.fallbackRating! > 0)
            ? widget.fallbackRating
            : (item.vendor?.avgRating != null && item.vendor!.avgRating! > 0
                ? item.vendor!.avgRating
                : null));

    final int? effectiveTotalReviews = (item.totalReviews != null && item.totalReviews! > 0)
        ? item.totalReviews
        : ((widget.fallbackTotalReviews != null && widget.fallbackTotalReviews! > 0)
            ? widget.fallbackTotalReviews
            : (item.vendor?.totalReviews != null && item.vendor!.totalReviews! > 0
                ? item.vendor!.totalReviews
                : null));

    return BlocConsumer<FoodCartBloc, CartState>(
      listener: (context, state) {
        if (state is! CartLoading) {
          if (_isLoadingLocal) {
            setState(() {
              _isLoadingLocal = false;
            });
          }
        }
        if (state is CartConflictError) {
          CartConflictDialog.showConflictDialog(
            context,
            message: state.message,
            isFood: true,
            onClearAndAdd: () {
              context.read<FoodCartBloc>().add(
                    ClearCartAndRetryAddEvent(state.pendingEvent),
                  );
            },
            onKeepExisting: () {
              context.read<FoodCartBloc>().add(RestoreExistingCartEvent());
            },
          );
        } else if (state is CartActionSuccess) {
          SnackbarUtils.showSuccessSnackbar(context, state.message);
        } else if (state is CartError) {
          SnackbarUtils.showErrorSnackbar(context, state.message);
        }
      },
      builder: (context, cartState) {
        CartData? cartData;
        if (cartState is CartLoaded) {
          cartData = cartState.cartData;
        } else if (cartState is CartActionSuccess) {
          cartData = cartState.cartData;
        } else if (cartState is CartLoading) {
          cartData = cartState.cartData;
        } else if (cartState is CartError) {
          cartData = cartState.cartData;
        } else if (cartState is CartConflictError) {
          cartData = cartState.cartData;
        }
        cartData ??= context.read<FoodCartBloc>().cachedCart;

        CartItem? cartItem;
        if (cartData?.items != null && item.id != null) {
          for (final ci in cartData!.items!) {
            if (ci.productVariantId == item.id || ci.vendorItemId == item.id.toString()) {
              cartItem = ci;
              break;
            }
          }
        }

        int currentQty = cartItem != null ? cartItem.quantity : 0;
        if (cartItem == null && _qty > 0 && cartData?.items == null) {
          currentQty = _qty;
        }
        
        final bool isLoading = _isLoadingLocal;

        return Container(
          width: double.infinity,
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(context).size.height * 0.72,
          ),
          color: Colors.white,
          child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Top Image Carousel Section
          Stack(
            children: [
              Container(
                height: 250,
                width: double.infinity,
                color: Colors.grey.shade100,
                child: imageList.isNotEmpty
                    ? PageView.builder(
                        itemCount: imageList.length,
                        physics: const ClampingScrollPhysics(),
                        onPageChanged: (idx) {
                          setState(() => _currentImageIndex = idx);
                        },
                        itemBuilder: (context, idx) {
                          final img = imageList[idx];
                          return img.startsWith('http')
                              ? Image.network(
                                  img,
                                  height: 250,
                                  width: double.infinity,
                                  fit: BoxFit.cover,
                                  errorBuilder: (context, error, stackTrace) => Container(
                                    height: 250,
                                    color: Colors.grey.shade100,
                                    child: const Icon(Icons.fastfood, size: 80, color: Colors.grey),
                                  ),
                                )
                              : Image.network(
                                  NetworkImages.mapAssetToNetwork(img),
                                  height: 250,
                                  width: double.infinity,
                                  fit: BoxFit.cover,
                                  errorBuilder: (context, error, stackTrace) => Container(
                                    height: 250,
                                    color: Colors.grey.shade100,
                                    child: const Icon(Icons.fastfood, size: 80, color: Colors.grey),
                                  ),
                                );
                        },
                      )
                    : (imageUrl.isNotEmpty
                        ? (imageUrl.startsWith('http')
                            ? Image.network(
                                imageUrl,
                                height: 250,
                                width: double.infinity,
                                fit: BoxFit.cover,
                                errorBuilder: (context, error, stackTrace) => Container(
                                  height: 250,
                                  color: Colors.grey.shade100,
                                  child: const Icon(Icons.fastfood, size: 80, color: Colors.grey),
                                ),
                              )
                            : Image.network(
                                NetworkImages.mapAssetToNetwork(imageUrl),
                                height: 250,
                                width: double.infinity,
                                fit: BoxFit.cover,
                                errorBuilder: (context, error, stackTrace) => Container(
                                  height: 250,
                                  color: Colors.grey.shade100,
                                  child: const Icon(Icons.fastfood, size: 80, color: Colors.grey),
                                ),
                              ))
                        : const Center(
                            child: Icon(Icons.fastfood, size: 80, color: Colors.grey),
                          )),
              ),

              // Indicator Dots at Bottom Center (matching vegetables detail card)
              if (imageList.length > 1)
                Positioned(
                  bottom: 12,
                  left: 0,
                  right: 0,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(imageList.length, (idx) {
                      final isActive = idx == _currentImageIndex;
                      return Container(
                        margin: const EdgeInsets.symmetric(horizontal: 2.5),
                        width: isActive ? 6.5 : 4.5,
                        height: isActive ? 6.5 : 4.5,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: isActive
                              ? const Color(0xFFFF6600)
                              : Colors.white.withValues(alpha: 0.75),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.25),
                              blurRadius: 3,
                            ),
                          ],
                        ),
                      );
                    }),
                  ),
                ),

              // Close Button
              Positioned(
                top: 12,
                right: 12,
                child: GestureDetector(
                  onTap: () => Navigator.pop(context),
                  child: Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.6),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.close, color: Colors.white, size: 20),
                  ),
                ),
              ),

              // Product Tags at Top Left
              if (item.productTags != null && item.productTags!.isNotEmpty)
                Positioned(
                  top: 12,
                  left: 12,
                  right: 48,
                  child: Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    children: item.productTags!
                        .map((t) => GlowyGlassyTag(tag: t))
                        .toList(),
                  ),
                ),

              // Food type & Rating on image
              Positioned(
                bottom: 12,
                left: 12,
                child: Row(
                  children: [
                    FoodTypeIcon(foodType: item.cuisineType),
                    if (effectiveRating != null && effectiveRating > 0) ...[
                      const SizedBox(width: 8),
                      Container(
                        padding:
                            const EdgeInsets.symmetric(horizontal: 7, vertical: 3.5),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.65),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.star,
                              color: Color(0xFFFFC107),
                              size: 12,
                            ),
                            const SizedBox(width: 3),
                            Text(
                              effectiveRating.toStringAsFixed(1),
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            if (effectiveTotalReviews != null &&
                                effectiveTotalReviews > 0) ...[
                              const SizedBox(width: 2),
                              Text(
                                '($effectiveTotalReviews)',
                                style: TextStyle(
                                  color: Colors.white.withValues(alpha: 0.8),
                                  fontSize: 10,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),

          // Content Section
          Flexible(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Text(
                          item.itemName ?? '',
                          style: const TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w900,
                            color: Color(0xFF1A1D1E),
                          ),
                        ),
                      ),
                      Text(
                        '₹${price.toStringAsFixed(0)}',
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w900,
                          color: Color(0xFF1A1D1E),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      if (effectiveRating != null && effectiveRating > 0) ...[
                        Container(
                          padding:
                              const EdgeInsets.symmetric(horizontal: 6, vertical: 2.5),
                          decoration: BoxDecoration(
                            color: effectiveRating >= 4.0
                                ? const Color(0xFFE8F5E9)
                                : const Color(0xFFFFF8E1),
                            borderRadius: BorderRadius.circular(5),
                            border: Border.all(
                              color: effectiveRating >= 4.0
                                  ? const Color(0xFFC8E6C9)
                                  : const Color(0xFFFFE082),
                              width: 0.8,
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.star,
                                color: effectiveRating >= 4.0
                                    ? const Color(0xFF0F8A5F)
                                    : Colors.amber.shade800,
                                size: 13,
                              ),
                              const SizedBox(width: 3),
                              Text(
                                effectiveRating.toStringAsFixed(1),
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w800,
                                  color: effectiveRating >= 4.0
                                      ? const Color(0xFF0F8A5F)
                                      : Colors.amber.shade900,
                                ),
                              ),
                              if (effectiveTotalReviews != null &&
                                  effectiveTotalReviews > 0) ...[
                                const SizedBox(width: 3),
                                Text(
                                  '($effectiveTotalReviews)',
                                  style: TextStyle(
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w600,
                                    color: effectiveRating >= 4.0
                                        ? const Color(0xFF2E7D32).withValues(alpha: 0.8)
                                        : Colors.amber.shade900.withValues(alpha: 0.8),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        const Text('|',
                            style: TextStyle(color: Colors.grey, fontSize: 14)),
                        const SizedBox(width: 8),
                      ],
                      FoodTypeIcon(foodType: item.cuisineType),
                      const SizedBox(width: 4),
                      Text(
                        item.cuisineType ?? '',
                        style: const TextStyle(
                          fontSize: 14,
                          color: Colors.grey,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  const Divider(height: 1, color: Color(0xFFF3F3F3)),
                  const SizedBox(height: 24),
                  const Text(
                    'DESCRIPTION',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: Colors.grey,
                      letterSpacing: 0.5,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    item.description ?? 'No description available.',
                    style: TextStyle(
                      fontSize: 14,
                      color: Colors.grey.shade600,
                      height: 1.5,
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Bottom Bar Section
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white,
              border: Border(
                top: BorderSide(color: Colors.grey.shade100, width: 1),
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'TOTAL PRICE',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: Colors.grey,
                      ),
                    ),
                    Text(
                      '₹${(currentQty > 0 ? price * currentQty : price).toStringAsFixed(0)}',
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w900,
                        color: Color(0xFF24963F),
                      ),
                    ),
                  ],
                ),
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    item.itemStatus == false
                        ? _buildNotDeliverableLargeButton()
                        : currentQty > 0
                            ? _buildQuantitySelector(price, imageUrl, item.itemName ?? '', currentQty, cartItem, isLoading)
                            : _buildLargeAddButton(price, imageUrl, item.itemName ?? '', isLoading),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
      },
    );
  }

  Widget _buildNotDeliverableLargeButton() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: const Color(0xFFFFEEF0),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFFFD2D7)),
      ),
      child: const Text(
        'Not Deliverable',
        style: TextStyle(
          color: Color(0xFF2C3E50),
          fontWeight: FontWeight.w700,
          fontSize: 14,
        ),
      ),
    );
  }

  Widget _buildLargeAddButton(double price, String image, String name, bool isLoading) {
    final isDeliverable = widget.isDeliverable;
    final isCustomize = widget.item.isCustomize == true;

    return GestureDetector(
      onTap: isDeliverable
          ? () async {
              final vendorId = widget.item.vendor?.id;

              if (isCustomize) {
                CustomizationBottomSheet.show(
                  context,
                  item: widget.item,
                  vendorId: vendorId,
                  onStartLoading: () {
                    if (mounted) {
                      setState(() {
                        _isLoadingLocal = true;
                      });
                    }
                  },
                  onAdd: (qty, addonIds, addonData) async {
                    if (mounted) {
                      setState(() {
                        _isLoadingLocal = true;
                      });
                    }
                    final loc = locationService.locationNotifier.value;
                    getIt<FoodCartBloc>().add(
                          AddToCartEvent(
                            productVariantId: widget.item.id!,
                            quantity: qty,
                            lat: loc?.lat ?? 0.0,
                            lng: loc?.lng ?? 0.0,
                            addonIds: addonIds,
                            addonData: addonData,
                          ),
                        );
                  },
                );
              } else {
                await CartValidationHelper.checkAndShowConflictDialog(
                  context,
                  isAddingFood: true,
                  newVendorId: vendorId,
                  onStartLoading: () {
                    if (mounted) {
                      setState(() {
                        _isLoadingLocal = true;
                      });
                    }
                  },
                  onKeepExisting: () {
                    context.read<FoodCartBloc>().add(RestoreExistingCartEvent());
                  },
                  onClearAndAdd: () async {
                    final loc = locationService.locationNotifier.value;
                    context.read<FoodCartBloc>().add(
                      AddToCartEvent(
                        productVariantId: widget.item.id!,
                        quantity: 1,
                        lat: loc?.lat ?? 0.0,
                        lng: loc?.lng ?? 0.0,
                      ),
                    );
                  },
                );
              }
            }
          : null,
      child: Container(
        width: 76.w,
        height: 36.h,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: isDeliverable ? Colors.white : Colors.grey.shade100,
          borderRadius: BorderRadius.circular(10.w),
          border: Border.all(
            color: isDeliverable ? const Color(0xFFFF6600) : Colors.grey.shade300,
            width: 1.2,
          ),
          boxShadow: isDeliverable
              ? [
                  BoxShadow(
                    color: const Color(0xFFFF6600).withValues(alpha: 0.08),
                    blurRadius: 4,
                    offset: const Offset(0, 2),
                  ),
                ]
              : null,
        ),
        child: isLoading 
            ? SizedBox(
                width: 13.w, height: 13.w,
                child: const CircularProgressIndicator(strokeWidth: 2, color: Color(0xFFFF6600)),
              )
            : isCustomize && isDeliverable
                ? ClipRRect(
                    borderRadius: BorderRadius.circular(9.w),
                    child: Column(
                      children: [
                        Expanded(
                          child: Center(
                            child: Text(
                              'ADD',
                              style: TextStyle(
                                color: const Color(0xFFFF6600),
                                fontSize: 11.5.sp,
                                fontWeight: FontWeight.w900,
                                height: 1.0,
                                letterSpacing: 0.5,
                              ),
                            ),
                          ),
                        ),
                        Container(
                          width: double.infinity,
                          padding: EdgeInsets.symmetric(vertical: 2.h),
                          color: const Color(0xFFFFF3E0),
                          child: Center(
                            child: Text(
                              'Customisable',
                              style: TextStyle(
                                color: const Color(0xFFFF6600),
                                fontSize: 7.5.sp,
                                fontWeight: FontWeight.w700,
                                height: 1.0,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  )
                : Text(
                    'ADD',
                    style: TextStyle(
                      color: isDeliverable ? const Color(0xFFFF6600) : Colors.grey.shade400,
                      fontWeight: FontWeight.w900,
                      fontSize: 12.5.sp,
                      letterSpacing: 0.5,
                    ),
                  ),
      ),
    );
  }

  double _calculateCustomizedPrice(double basePrice, List<dynamic> options) {
    double total = basePrice;
    for (var option in options) {
      total += (option.price ?? 0.0);
    }
    return total;
  }
}
