import 'package:vegetable_product_app/features/cart/presentation/widgets/cart_conflict_dialog.dart';
import 'package:vegetable_product_app/features/restaurant_details/widget/customization_bottom_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:vegetable_product_app/features/cart/bloc/cart_state.dart';
import 'package:vegetable_product_app/remote/models/cart_model/cart_model.dart';
import '../../../routes/app_route_path.dart';
import '../../food_category/widget/veg_nonveg_filter.dart';
import '../../cart/bloc/food_cart_bloc.dart';
import '../../cart/bloc/cart_event.dart';
import '../../../core/utils/location_service.dart';
import '../../../core/utils/network_images.dart';
import '../../../core/utils/responsive_utils.dart';
import 'package:vegetable_product_app/remote/models/vendor_model/vendor_item_details_model.dart';
import 'package:vegetable_product_app/remote/models/vendor_model/vendor_list_model.dart';
import 'glowy_glassy_tag.dart';

class Store99Accordion extends StatefulWidget {
  final List<dynamic> items;
  final Function(int)? onItemTap;
  final bool isDeliverable;

  const Store99Accordion({
    super.key,
    required this.items,
    this.onItemTap,
    this.isDeliverable = true,
  });

  @override
  State<Store99Accordion> createState() => _Store99AccordionState();
}

class _Store99AccordionState extends State<Store99Accordion> {
  bool _isExpanded = true;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        GestureDetector(
          onTap: () {
            setState(() {
              _isExpanded = !_isExpanded;
            });
          },
          behavior: HitTestBehavior.opaque,
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: 16.0,
              vertical: 16.0,
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Stack(
                        children: [
                          Text(
                            '99 store',
                            style: TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.w900,
                              foreground: Paint()
                                ..style = PaintingStyle.stroke
                                ..strokeWidth = 3
                                ..color = Colors.black,
                            ),
                          ),
                          const Text(
                            '99 store',
                            style: TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.w900,
                              color: Color(0xFFFFC000),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.blue.shade50,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.check,
                              color: Colors.blue.shade400,
                              size: 14,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              'Free delivery above ₹99',
                              style: TextStyle(
                                color: Colors.blue.shade800,
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(
                  _isExpanded
                      ? Icons.keyboard_arrow_up
                      : Icons.keyboard_arrow_down,
                  color: Colors.black,
                  size: 28,
                ),
              ],
            ),
          ),
        ),
        if (_isExpanded && widget.items.isNotEmpty)
          _buildCategoryGrid(widget.items),
        Divider(color: Colors.grey.shade200, height: 1, thickness: 1),
      ],
    );
  }

  Widget _buildCategoryGrid(List<dynamic> items) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final int crossCount = constraints.maxWidth > 500 ? 3 : 2;
        final double ratio = constraints.maxWidth > 500 ? 0.74 : 0.68;
        return GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: crossCount,
            mainAxisSpacing: 16,
            crossAxisSpacing: 16,
            childAspectRatio: ratio,
          ),
          itemCount: items.length,
          itemBuilder: (context, index) {
            final item = items[index];
            return CategoryItemCard(
              item: item,
              onItemTap: widget.onItemTap,
              isDeliverable: widget.isDeliverable,
            );
          },
        );
      },
    );
  }
}

class CategoryAccordion extends StatelessWidget {
  final String title;
  final String? subtitle;
  final bool hasNewBadge;
  final bool isExpanded;
  final List<dynamic> items;
  final VoidCallback onTap;
  final Function(int)? onItemTap;
  final bool isDeliverable;

  const CategoryAccordion({
    super.key,
    required this.title,
    this.subtitle,
    required this.hasNewBadge,
    required this.isExpanded,
    required this.items,
    required this.onTap,
    this.onItemTap,
    this.isDeliverable = true,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        GestureDetector(
          onTap: onTap,
          behavior: HitTestBehavior.opaque,
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: 16.0,
              vertical: 16.0,
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              title,
                              style: const TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          if (hasNewBadge) ...[
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(
                                  0xFFFC8019,
                                ).withValues(alpha: 0.1),
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: const Text(
                                'NEW',
                                style: TextStyle(
                                  color: Color(0xFFFC8019),
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                      if (subtitle != null) ...[
                        const SizedBox(height: 4),
                        Text(
                          subtitle!,
                          style: TextStyle(
                            fontSize: 13,
                            color: Colors.grey.shade600,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                Icon(
                  isExpanded
                      ? Icons.keyboard_arrow_up
                      : Icons.keyboard_arrow_down,
                  color: Colors.black,
                  size: 28,
                ),
              ],
            ),
          ),
        ),
        if (isExpanded && items.isNotEmpty) _buildCategoryGrid(items),
        Divider(color: Colors.grey.shade200, height: 1, thickness: 1),
      ],
    );
  }

  Widget _buildCategoryGrid(List<dynamic> items) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final int crossCount = constraints.maxWidth > 500 ? 3 : 2;
        final double ratio = constraints.maxWidth > 500 ? 0.74 : 0.68;
        return GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: crossCount,
            mainAxisSpacing: 16,
            crossAxisSpacing: 16,
            childAspectRatio: ratio,
          ),
          itemCount: items.length,
          itemBuilder: (context, index) {
            final item = items[index];
            return CategoryItemCard(
              item: item,
              onItemTap: onItemTap,
              isDeliverable: isDeliverable,
            );
          },
        );
      },
    );
  }
}

class CategoryItemCard extends StatefulWidget {
  final Map<String, dynamic> item;
  final Function(int)? onItemTap;
  final bool isDeliverable;

  const CategoryItemCard({
    super.key,
    required this.item,
    this.onItemTap,
    this.isDeliverable = true,
  });

  @override
  State<CategoryItemCard> createState() => _CategoryItemCardState();
}

class _CategoryItemCardState extends State<CategoryItemCard> {
  late int _qty;
  bool _isLoadingLocal = false;
  int _currentImageIndex = 0;
  late final PageController _pageController;

  @override
  void initState() {
    super.initState();
    _qty = widget.item['cart_quantity'] ?? 0;
    _pageController = PageController();
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(covariant CategoryItemCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.item['cart_quantity'] != oldWidget.item['cart_quantity']) {
      setState(() {
        _qty = widget.item['cart_quantity'] ?? 0;
      });
    }
    if (widget.item['id'] != oldWidget.item['id']) {
      _currentImageIndex = 0;
      if (_pageController.hasClients) {
        _pageController.jumpToPage(0);
      }
    }
  }

  List<String> _getAllImages() {
    final list = <String>[];

    void addUrl(dynamic raw) {
      if (raw == null) return;
      String? url;
      if (raw is String) {
        url = raw;
      } else if (raw is VendorImageModel) {
        url = raw.itemImage;
      } else if (raw is Map) {
        url = (raw['item_image'] ?? raw['itemImage'] ?? raw['image'] ?? raw['url'])?.toString();
      } else {
        final s = raw.toString();
        if (s.startsWith('http')) url = s;
      }
      if (url != null && url.isNotEmpty && !list.contains(url)) {
        list.add(url);
      }
    }

    // 1. Check widget.item['image'] and primaryImage first
    addUrl(widget.item['image']);
    addUrl(widget.item['primaryImage']);

    // 2. Check widget.item['images']
    final dynamic imagesData = widget.item['images'];
    if (imagesData is List) {
      for (final img in imagesData) {
        addUrl(img);
      }
    }

    // 3. Check widget.item['rawItem']
    final rawItem = widget.item['rawItem'];
    if (rawItem is VendorItemModel) {
      addUrl(rawItem.primaryImage);
      if (rawItem.images != null) {
        for (final img in rawItem.images!) {
          addUrl(img);
        }
      }
    }

    if (list.isEmpty) {
      list.add(NetworkImages.topPicksFallback);
    }

    return list;
  }

  double _calculateCustomizedPrice(double basePrice, List<dynamic> options) {
    double total = basePrice;
    for (var option in options) {
      total += (option.price ?? 0.0);
    }
    return total;
  }

  void _refreshCartBloc() {
    // Left empty for compatibility.
    // Real-time UI updates are handled by BlocBuilder<FoodCartBloc, CartState>
  }

  @override
  Widget build(BuildContext context) {
    final imageList = _getAllImages();
    final String name = widget.item['name'] ?? '';
    final String image = imageList.isNotEmpty ? imageList.first : NetworkImages.topPicksFallback;
    final String slug = widget.item['slug'] ?? '';
    final String cuisineType = widget.item['cuisineType'] ?? '';
    final String price = widget.item['price'] ?? '';
    final String? description = widget.item['description'];
    final dynamic prepTimeVal = widget.item['preparationTime'] ??
        widget.item['preparation_time'] ??
        widget.item['rawItem']?.preparationTime;
    final int? totalDeliveryTime = widget.item['totalDeliveryTime'];
    final dynamic rawTimeVal = prepTimeVal ?? totalDeliveryTime;
    String? displayTime;
    if (rawTimeVal != null) {
      final str = rawTimeVal.toString().trim();
      if (str.isNotEmpty && str != '0') {
        displayTime = str.toLowerCase().contains('min') ? str : '$str mins';
      }
    }

    double parsedPrice = 0.0;
    if (price.isNotEmpty) {
      final priceStr = price.toString().replaceAll(RegExp(r'[^\d.]'), '');
      parsedPrice = double.tryParse(priceStr) ?? 0.0;
    }

    final dynamic rawTags = widget.item['productTags'] ??
        (widget.item['rawItem'] is VendorItemModel
            ? (widget.item['rawItem'] as VendorItemModel).productTags
            : (widget.item['rawItem'] is VendorItemDetailsData
                ? (widget.item['rawItem'] as VendorItemDetailsData).productTags
                : null));

    final List<ProductTagModel> productTags = [];
    if (rawTags is List) {
      for (final t in rawTags) {
        if (t is ProductTagModel) {
          productTags.add(t);
        } else if (t is Map<String, dynamic>) {
          productTags.add(ProductTagModel.fromJson(t));
        }
      }
    }

    return GestureDetector(
      onTap: () {
        final itemId = int.tryParse(slug);
        if (itemId != null && widget.onItemTap != null) {
          widget.onItemTap!(itemId);
        } else {
          context.push(AppRoutePath.productDetails, extra: slug);
        }
      },
      child: BlocConsumer<FoodCartBloc, CartState>(
        listener: (context, state) {
          if (state is! CartLoading) {
            if (_isLoadingLocal) {
              setState(() {
                _isLoadingLocal = false;
              });
            }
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
          } else if (cartState is CartConflictError) {
            cartData = cartState.cartData;
          } else if (cartState is CartError) {
            cartData = cartState.cartData;
          }
          cartData ??= context.read<FoodCartBloc>().cachedCart;

          CartItem? cartItem;
          final itemId = widget.item['id'] as int?;
          if (cartData?.items != null && itemId != null) {
            for (final item in cartData!.items!) {
              if (item.productVariantId == itemId || item.vendorItemId == itemId.toString()) {
                cartItem = item;
                break;
              }
            }
          }

          // Use the bloc's currentQty if present, otherwise fallback to initial quantity from widget
          int currentQty = cartItem != null ? cartItem.quantity : 0;
          if (cartItem == null && _qty > 0 && cartData?.items == null) {
            // Cart might not have fully loaded yet, use initial value
            currentQty = _qty;
          }

          final bool isLoading = _isLoadingLocal;

          return Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.08),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Image Slider with Dots
            ClipRRect(
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(16),
              ),
              child: AspectRatio(
                aspectRatio: 1.48,
                child: Stack(
                  children: [
                    Positioned.fill(
                      child: imageList.isNotEmpty
                          ? PageView.builder(
                              controller: _pageController,
                              itemCount: imageList.length,
                              physics: const ClampingScrollPhysics(),
                              onPageChanged: (idx) {
                                setState(() => _currentImageIndex = idx);
                              },
                              itemBuilder: (context, index) {
                                final currentImg = imageList[index];
                                return currentImg.startsWith('http')
                                    ? Image.network(
                                        currentImg,
                                        width: double.infinity,
                                        fit: BoxFit.cover,
                                        errorBuilder: (context, error, stackTrace) => Container(
                                          color: Colors.grey.shade100,
                                          child: const Icon(
                                            Icons.fastfood,
                                            size: 40,
                                            color: Colors.grey,
                                          ),
                                        ),
                                      )
                                    : Image.network(
                                        NetworkImages.mapAssetToNetwork(currentImg),
                                        width: double.infinity,
                                        fit: BoxFit.cover,
                                        errorBuilder: (context, error, stackTrace) => Container(
                                          color: Colors.grey.shade100,
                                          child: const Icon(
                                            Icons.fastfood,
                                            size: 40,
                                            color: Colors.grey,
                                          ),
                                        ),
                                      );
                              },
                            )
                          : Container(
                              color: Colors.grey.shade100,
                              child: const Icon(
                                Icons.fastfood,
                                size: 40,
                                color: Colors.grey,
                              ),
                            ),
                    ),

                    // Indicator Dots at Bottom Left (matching GroceryProductCard)
                    if (imageList.length > 1)
                      Positioned(
                        bottom: 6.h,
                        left: 8.w,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: List.generate(imageList.length, (idx) {
                            final isActive = idx == _currentImageIndex;
                            return Container(
                              margin: EdgeInsets.symmetric(horizontal: 2.w),
                              width: isActive ? 5.5.w : 4.w,
                              height: isActive ? 5.5.w : 4.w,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: isActive
                                    ? const Color(0xFF334155)
                                    : const Color(0xFFCBD5E1).withValues(alpha: 0.8),
                              ),
                            );
                          }),
                        ),
                      ),

                    // Glowy Glassy Tags at Top Left
                    if (productTags.isNotEmpty)
                      Positioned(
                        top: 7.h,
                        left: 7.w,
                        right: 7.w,
                        child: Wrap(
                          spacing: 4.w,
                          runSpacing: 4.h,
                          children: productTags
                              .map((tag) => GlowyGlassyTag(tag: tag))
                              .toList(),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(10.0, 8.0, 10.0, 8.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Veg and Time
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            // Veg/NonVeg Icon
                            FoodTypeIcon(foodType: cuisineType),
                            if (displayTime != null) ...[
                              const SizedBox(width: 4),
                              // Time
                              Text(
                                '⏱ $displayTime',
                                style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.black87,
                                ),
                              ),
                            ],
                          ],
                        ),
                        if (widget.item['avgRating'] != null && (widget.item['avgRating'] as num) > 0)
                          Row(
                            children: [
                              Icon(
                                Icons.star,
                                color: Colors.amber.shade700,
                                size: 12,
                              ),
                              const SizedBox(width: 1),
                              Text(
                                (widget.item['avgRating'] as num).toStringAsFixed(1),
                                style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.black87,
                                ),
                              ),
                              if (widget.item['totalReviews'] != null && (widget.item['totalReviews'] as int) > 0)
                                Text(
                                  ' (${widget.item['totalReviews']})',
                                  style: TextStyle(
                                    fontSize: 10,
                                    color: Colors.grey.shade600,
                                  ),
                                ),
                            ],
                          ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    // Name
                    Text(
                      name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    if (description != null && description.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      // Description
                      Text(
                        description,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 11,
                          color: Colors.grey.shade500,
                        ),
                      ),
                    ],
                    const Spacer(),
                    // Price and Add button
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Expanded(
                          child: Text(
                            '₹$price',
                            style: const TextStyle(
                              color: Color(0xFF1E242B),
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            widget.item['itemStatus'] == false
                                ? _buildNotDeliverableButton()
                                : currentQty > 0
                                    ? _buildQuantitySelector(parsedPrice, image, name, currentQty, cartItem, isLoading)
                                    : _buildAddButton(parsedPrice, image, name, isLoading),
                          ],
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      );
        },
      ),
    );
  }

  Widget _buildAddButton(double parsedPrice, String image, String name, bool isLoading) {
    final isDeliverable = widget.isDeliverable;
    final isCustomize = widget.item['isCustomize'] == true;

    return GestureDetector(
      onTap: isDeliverable
          ? () async {
              final int? vendorId = widget.item['vendorId'] != null
                  ? int.tryParse(widget.item['vendorId'].toString())
                  : null;
              final int? itemId = widget.item['id'] != null
                  ? int.tryParse(widget.item['id'].toString())
                  : null;

              if (isCustomize) {
                // For customizable items, show customization sheet directly without conflict alert
                CustomizationBottomSheet.show(
                  context,
                  item: widget.item['rawItem'],
                  vendorId: vendorId,
                  onStartLoading: () {
                    if (mounted) {
                      setState(() {
                        _isLoadingLocal = true;
                      });
                    }
                  },
                  onAdd: (qty, addonIds, addonData) async {
                    if (itemId != null) {
                      final loc = locationService.locationNotifier.value;
                      context.read<FoodCartBloc>().add(
                            AddToCartEvent(
                              productVariantId: itemId,
                              quantity: qty,
                              lat: loc?.lat ?? 0.0,
                              lng: loc?.lng ?? 0.0,
                              addonIds: addonIds,
                              addonData: addonData,
                            ),
                          );
                    }
                  },
                );
              } else {
                // Standard add logic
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
                    if (itemId != null) {
                      final loc = locationService.locationNotifier.value;
                      context.read<FoodCartBloc>().add(
                        AddToCartEvent(
                          productVariantId: itemId,
                          quantity: 1,
                          lat: loc?.lat ?? 0.0,
                          lng: loc?.lng ?? 0.0,
                        ),
                      );
                    }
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
                width: 13.w,
                height: 13.w,
                child: const CircularProgressIndicator(
                  strokeWidth: 2,
                  color: Color(0xFFFF6600),
                ),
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

  Widget _buildNotDeliverableButton() {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 10,
        vertical: 8,
      ),
      decoration: BoxDecoration(
        color: const Color(0xFFFFEEF0),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: const Color(0xFFFFD2D7)),
      ),
      child: const Text(
        'Not Deliverable',
        style: TextStyle(
          color: Color(0xFF2C3E50),
          fontSize: 10,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  Widget _buildQuantitySelector(double parsedPrice, String image, String name, int currentQty, CartItem? cartItem, bool isLoading) {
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
                width: 13.w,
                height: 13.w,
                child: const CircularProgressIndicator(
                  strokeWidth: 2,
                  color: Colors.white,
                ),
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
                        setState(() {
                          _isLoadingLocal = true;
                        });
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
                        setState(() {
                          _isLoadingLocal = true;
                        });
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
}
