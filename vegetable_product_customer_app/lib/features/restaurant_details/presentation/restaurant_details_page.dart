import 'package:vegetable_product_app/core/storage/secure_storage.dart';
import 'package:vegetable_product_app/core/utils/location_service.dart';
import 'package:vegetable_product_app/remote/models/vendor_model/vendor_list_model.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:vegetable_product_app/core/utils/responsive_utils.dart';
import 'package:vegetable_product_app/features/cart/bloc/food_cart_bloc.dart';
import 'package:vegetable_product_app/features/cart/bloc/cart_state.dart';
import 'package:vegetable_product_app/features/cart/bloc/cart_event.dart';
import 'package:vegetable_product_app/features/cart/presentation/widgets/cart_conflict_dialog.dart';
import 'package:vegetable_product_app/core/utils/snackbar_utils.dart';
import '../../../routes/app_route_path.dart';
import '../bloc/restaurant_details_bloc.dart';
import '../bloc/restaurant_details_event.dart';
import '../bloc/restaurant_details_state.dart';
import '../widget/filters_list.dart';
import '../widget/menu_accordion.dart';
import '../widget/restaurant_dark_header.dart';
import 'package:vegetable_product_app/remote/models/vendor_model/vendor_details_model.dart';
import '../widget/restaurant_details_shimmer.dart';
import '../../food_category/widget/Vendor_Item_Details_Card.dart';
import '../../../core/utils/network_images.dart';
import '../../../widgets/floating_view_cart_bar.dart';


class RestaurantDetailsPage extends StatefulWidget {
  final Map<String, dynamic>? item;

  const RestaurantDetailsPage({super.key, this.item});

  @override
  State<RestaurantDetailsPage> createState() => _RestaurantDetailsPageState();
}

class _RestaurantDetailsPageState extends State<RestaurantDetailsPage> {
  late ScrollController _scrollController;
  bool _isScrolledToTop = false;
  String _activeFilter = 'all'; // 'all', 'veg', 'nonveg'
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';

  // Filter selections that drive API calls
  String? _activeSortBy;
  String? _activeFoodType;
  bool _isLocationUnserviceable = false;

  final GlobalKey _store99Key = GlobalKey();
  List<GlobalKey> _categoryKeys = [];

  List<Map<String, dynamic>> _apiCategories = [];
  List<Map<String, dynamic>> _topPicks = [];

  @override
  void initState() {
    super.initState();
    _scrollController = ScrollController();
    _scrollController.addListener(_onScroll);

    _categoryKeys = [];

    // Call Vendor List API and Details API if id is provided
    final vendorId = widget.item?["id"] ?? widget.item?["vendorId"];
    if (vendorId != null) {
      final parsedId = int.tryParse(vendorId.toString()) ?? vendorId;
      if (parsedId is int) {
        final loc = locationService.locationNotifier.value;
        context.read<RestaurantDetailsBloc>().add(
          FetchVendorListEvent(
            vendorId: parsedId,
            lat: loc?.lat,
            lng: loc?.lng,
          ),
        );
        context.read<RestaurantDetailsBloc>().add(
          FetchVendorDetailsEvent(
            vendorId: parsedId,
            lat: loc?.lat,
            lng: loc?.lng,
          ),
        );
        context.read<RestaurantDetailsBloc>().add(
          FetchVendorFiltersEvent(vendorId: parsedId),
        );
      }
    }
  }

  /// Re-fetches the vendor details and list using current filter selections.
  void _refetchVendorList() {
    final vendorId = widget.item?["id"] ?? widget.item?["vendorId"];
    if (vendorId == null) return;
    final parsedId = int.tryParse(vendorId.toString()) ?? vendorId;
    if (parsedId is! int) return;
    final loc = locationService.locationNotifier.value;
    context.read<RestaurantDetailsBloc>().add(
      FetchVendorDetailsEvent(
        vendorId: parsedId,
        lat: loc?.lat,
        lng: loc?.lng,
        sortBy: _activeSortBy,
      ),
    );
    context.read<RestaurantDetailsBloc>().add(
      FetchVendorListEvent(
        vendorId: parsedId,
        lat: loc?.lat,
        lng: loc?.lng,
        sortBy: _activeSortBy,
        foodType: _activeFoodType,
      ),
    );
  }

  void _onScroll() {
    if (_scrollController.hasClients) {
      bool isScrolled = _scrollController.offset > 180;
      if (isScrolled != _isScrolledToTop) {
        setState(() {
          _isScrolledToTop = isScrolled;
        });
      }
    }
  }

  @override
  void dispose() {
    SystemChrome.setSystemUIOverlayStyle(
      const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.dark,
        statusBarBrightness: Brightness.light,
      ),
    );
    _searchController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _scrollTo(GlobalKey key) {
    Navigator.pop(context); // close bottom sheet
    if (key.currentContext != null) {
      final RenderObject? renderObject = key.currentContext!.findRenderObject();
      if (renderObject != null) {
        final RenderAbstractViewport viewport = RenderAbstractViewport.of(
          renderObject,
        );
        if (viewport != null) {
          final targetOffset = viewport
              .getOffsetToReveal(renderObject, 0.0)
              .offset;
          // Subtract 138 to account for the sticky header (collapsed bar 48 + filters 50 + status bar ~40)
          final finalOffset = (targetOffset - 138).clamp(
            0.0,
            _scrollController.position.maxScrollExtent,
          );
          _scrollController.animateTo(
            finalOffset,
            duration: const Duration(milliseconds: 600),
            curve: Curves.easeInOut,
          );
        }
      }
    }
  }

  void _showMenuBottomSheet() {
    final categoriesToRender = _apiCategories;
    if (categoriesToRender.isEmpty) {
      return;
    }
    showDialog(
      context: context,
      barrierColor: Colors.black54,
      builder: (context) {
        return Align(
          alignment: Alignment.bottomCenter,
          child: Container(
            margin: const EdgeInsets.only(bottom: 80, left: 16, right: 16),
            padding: const EdgeInsets.symmetric(vertical: 8),
            decoration: BoxDecoration(
              color: const Color(0xFF101014),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Material(
              color: Colors.transparent,
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  maxHeight: MediaQuery.of(context).size.height * 0.45,
                ),
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      ...categoriesToRender.asMap().entries.map((entry) {
                        final index = entry.key;
                        final category = entry.value;
                        String name = category['title'].toString();
                        int itemCount = 0;
                        if (category['items'] != null) {
                          itemCount = (category['items'] as List).length;
                        }
                        return _buildMenuBottomSheetItem(
                          title: name,
                          count: itemCount.toString(),
                          isNew: category['hasNewBadge'] == true,
                          onTap: () => _scrollTo(_categoryKeys[index]),
                        );
                      }),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildMenuBottomSheetItem({
    required String title,
    required String count,
    bool isNew = false,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
        child: Row(
          children: [
            Expanded(
              child: Row(
                children: [
                  Flexible(
                    child: Text(
                      title,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  if (isNew) ...[
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: const Text(
                        'NEW',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 16),
            Text(
              count,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 14,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showItemDetailsBottomSheet(int itemId) {
    final state = context.read<RestaurantDetailsBloc>().state;
    final vendor = (state.vendorResponse?.data != null &&
            state.vendorResponse!.data!.isNotEmpty)
        ? state.vendorResponse!.data!.first
        : null;
    final details = state.vendorDetailsResponse?.data;
    final bool isDeliverable = details?.isDeliverable ??
        vendor?.isDeliverable ??
        widget.item?["isDeliverable"] ??
        widget.item?["isServiceable"] ??
        true;

    // Find item rating and reviews count if present
    double? itemRating;
    int? itemReviews;
    if (vendor?.menuCategories != null) {
      for (final cat in vendor!.menuCategories!) {
        if (cat.vendorItems != null) {
          for (final vi in cat.vendorItems!) {
            if (vi.id == itemId) {
              itemRating = vi.avgRating;
              itemReviews = vi.totalReviews;
              break;
            }
          }
        }
        if (itemRating != null) break;
      }
    }

    VenderItemDetailsCard.show(
      context,
      itemId,
      isDeliverable,
      fallbackRating: itemRating ?? vendor?.avgRating ?? details?.avgRating,
      fallbackTotalReviews: itemReviews ?? vendor?.totalReviews ?? details?.totalReviews,
    );
  }

  void _showUnserviceableLocationDialog(String message) {
    final currentLoc = locationService.locationNotifier.value;
    final addressText = currentLoc?.label ?? currentLoc?.address ?? 'your current location';

    showDialog(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        title: Row(
          children: [
            Icon(
              Icons.location_off_rounded,
              color: Colors.red.shade600,
              size: 24,
            ),
            const SizedBox(width: 8),
            const Expanded(
              child: Text(
                'Location Not Deliverable',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
        content: Text(
          'This restaurant cannot deliver to "$addressText". Would you like to select a different delivery address?',
          style: TextStyle(
            fontSize: 13.5,
            color: Colors.grey.shade700,
            height: 1.4,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogCtx),
            child: Text(
              'Cancel',
              style: TextStyle(
                color: Colors.grey.shade600,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(dialogCtx);
              context.push(AppRoutePath.selectLocation).then((res) {
                if (mounted) {
                  setState(() {
                    _isLocationUnserviceable = false;
                  });
                  _refetchVendorList();
                }
              });
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFFF6600),
              foregroundColor: Colors.white,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            child: const Text(
              'Change Address',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
  }

  void _mapMenuCategories(List<MenuCategoryModel> categories, int? vendorId) {
    List<Map<String, dynamic>> mappedCategories = [];
    List<Map<String, dynamic>> mappedTopPicks = [];

    for (var cat in categories) {
      List<Map<String, dynamic>> itemsList = [];
      final items = cat.vendorItems ?? [];

      for (var item in items) {
        final List<String> itemImages = [];
        if (item.primaryImage != null && item.primaryImage!.isNotEmpty) {
          itemImages.add(item.primaryImage!);
        }
        if (item.images != null && item.images!.isNotEmpty) {
          for (var img in item.images!) {
            final url = img.itemImage;
            if (url != null && url.isNotEmpty && !itemImages.contains(url)) {
              itemImages.add(url);
            }
          }
        }

        final Map<String, dynamic> itemMap = {
          'id': item.id,
          'vendorId': vendorId,
          'name': item.itemName ?? '',
          'slug': item.id?.toString() ?? '',
          'image': (item.primaryImage != null && item.primaryImage!.isNotEmpty)
              ? item.primaryImage!
              : (itemImages.isNotEmpty ? itemImages.first : NetworkImages.topPicksFallback),
          'images': itemImages,
          'isVeg': item.cuisineType?.toLowerCase() == 'veg',
          'cuisineType': item.cuisineType,
          'price': (item.salePrice ?? 0.0).toStringAsFixed(0),
          'description': item.description,
          'preparationTime': item.preparationTime,
          'preparation_time': item.preparationTime,
          'totalDeliveryTime': item.totalDeliveryTime,
          'avgRating': item.avgRating,
          'totalReviews': item.totalReviews,
          'cart_quantity': item.cartQuantity ?? 0,
          'isCustomize': item.isCustomize,
          'itemStatus': item.itemStatus ?? true,
          'customizedCategories': item.customizedCategories,
          'rawItem': item, // Store the raw item for customization sheet
          'productTags': item.productTags,
          'tags': item.tags,
        };
        itemsList.add(itemMap);

        // Treat popular/serviceable items as Top Picks
        if (itemMap['isVeg'] == true && mappedTopPicks.length < 5) {
          mappedTopPicks.add(itemMap);
        }
      }

      if (itemsList.isNotEmpty) {
        mappedCategories.add({
          'title': cat.menuCategoryName ?? '',
          'isExpanded': mappedCategories.isEmpty, // Expand first by default
          'items': itemsList,
        });
      }
    }

    setState(() {
      _apiCategories = mappedCategories;
      _topPicks = mappedTopPicks.isNotEmpty ? mappedTopPicks : _topPicks;
      _categoryKeys = List.generate(_apiCategories.length, (_) => GlobalKey());
    });
  }

  void _mapResponseToUI(VendorListResponse response) {
    if (response.data == null || response.data!.isEmpty) {
      setState(() {
        _apiCategories = [];
        _topPicks = [];
        _categoryKeys = [];
      });
      return;
    }
    final vendor = response.data!.first;
    if (vendor.uuId != null && vendor.uuId!.isNotEmpty) {
      SecureStorage.saveSelectedVendorUuid(vendor.uuId!);
      if (vendor.entityName != null) {
        SecureStorage.saveSelectedVendorName(vendor.entityName!);
      }
      if (vendor.entityImage != null) {
        SecureStorage.saveSelectedVendorImage(vendor.entityImage!);
      }
    }
    final categories = vendor.menuCategories ?? [];
    _mapMenuCategories(categories, vendor.id);
  }

  void _mapDetailsResponseToUI(VendorDetailsResponse response) {
    final details = response.data;
    if (details == null) return;
    if (details.uuId != null && details.uuId!.isNotEmpty) {
      SecureStorage.saveSelectedVendorUuid(details.uuId!);
      if (details.entityName != null) {
        SecureStorage.saveSelectedVendorName(details.entityName!);
      }
      if (details.entityImage != null) {
        SecureStorage.saveSelectedVendorImage(details.entityImage!);
      }
    }
    if (details.menuCategories != null && details.menuCategories!.isNotEmpty) {
      _mapMenuCategories(details.menuCategories!, details.id);
    }
  }

  double _calculateDarkHeaderHeight(
    BuildContext context, {
    Map<String, dynamic>? item,
  }) {
    final double safeArea = MediaQuery.of(context).padding.top;
    final double screenHeight = MediaQuery.of(context).size.height;
    final bool isSmallScreen = screenHeight < 680;
    final bool isLandscape =
        MediaQuery.of(context).orientation == Orientation.landscape;
    final bool isCompact = isSmallScreen || isLandscape;

    final double spacing12 = isCompact ? 4.0 : 8.0;

    // Check restaurant name length to accurately budget 1 or 2 lines
    final String name = item?["entity_name"] ?? item?["name"] ?? "";
    final bool isTwoLineName = name.length > 22;

    // Check address length to accurately budget 1 or 2 lines
    final String address = item?["address"]?.toString() ?? item?["area"]?.toString() ?? "";
    final bool isTwoLineAddress = address.length > 24;

    // Calculate required height for RestaurantDarkHeader Card layout
    double whiteCardHeight = 24.0; // vertical padding 12 * 2
    whiteCardHeight += isTwoLineName ? 38.0 : 20.0; // Restaurant name
    whiteCardHeight += 5.0;  // spacing
    whiteCardHeight += 18.0; // Rating & review count
    whiteCardHeight += 5.0;  // spacing
    whiteCardHeight += isTwoLineAddress ? 26.0 : 16.0; // Address text
    whiteCardHeight += 5.0;  // spacing
    whiteCardHeight += 16.0; // Food type icons & contact row
    whiteCardHeight += 2.0;  // layout safety buffer

    final double darkCardBottomPadding = isCompact ? 2.0 : 4.0;
    final double topBarHeight = 38.0;
    return safeArea + topBarHeight + spacing12 + whiteCardHeight + darkCardBottomPadding;
  }

  bool _doesRestaurantServeBoth({
    required String? foodType,
    List<VendorFilterOption>? filterFoodTypes,
    List<Map<String, dynamic>>? apiCategories,
  }) {
    final ft = foodType?.toLowerCase().trim();
    if (ft == 'both' || ft == 'all') {
      return true;
    }
    if (ft == 'veg' ||
        ft == 'pure-veg' ||
        ft == 'pure_veg' ||
        ft == 'pure veg' ||
        ft == 'nonveg' ||
        ft == 'non-veg' ||
        ft == 'non_veg' ||
        ft == 'non veg') {
      return false;
    }

    // Check filter options from API
    if (filterFoodTypes != null && filterFoodTypes.isNotEmpty) {
      bool hasVeg = false;
      bool hasNonVeg = false;
      for (final opt in filterFoodTypes) {
        final key = (opt.key ?? '').toLowerCase().trim();
        if (key.contains('non')) {
          hasNonVeg = true;
        } else if (key.contains('veg')) {
          hasVeg = true;
        }
      }
      if (hasVeg && hasNonVeg) return true;
      if (hasVeg || hasNonVeg) return false;
    }

    // Fallback: check actual menu items in _apiCategories
    if (apiCategories != null && apiCategories.isNotEmpty) {
      bool hasVeg = false;
      bool hasNonVeg = false;
      for (final cat in apiCategories) {
        final items = cat['items'] as List<dynamic>? ?? [];
        for (final item in items) {
          if (item is Map) {
            final isVeg = item['isVeg'] == true;
            final cType = (item['cuisineType'] ?? '').toString().toLowerCase().trim();
            if (isVeg || (cType.contains('veg') && !cType.contains('non'))) {
              hasVeg = true;
            }
            if (!isVeg && (cType.contains('non') || item['isVeg'] == false)) {
              hasNonVeg = true;
            }
          }
          if (hasVeg && hasNonVeg) return true;
        }
      }
      if (hasVeg && hasNonVeg) return true;
      return false;
    }

    return false;
  }

  double _calculateExpandedHeight(
    BuildContext context,
    bool isDeliverable,
    bool showVegNonVegFilter, {
    required double darkHeaderHeight,
  }) {
    // Search bar is removed, only filter chips height remains if active
    // Filter chips row (either Veg+NonVeg+Sort or just Sort) has height 46.0
    const double bottomHeight = 46.0;
    final double expandedHeight = darkHeaderHeight + bottomHeight;

    final bool isLandscape =
        MediaQuery.of(context).orientation == Orientation.landscape;
    if (isLandscape) {
      return expandedHeight.clamp(240.0, 440.0);
    }
    return expandedHeight;
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<RestaurantDetailsBloc, RestaurantDetailsState>(
      listener: (context, state) {
        if (state.isVendorDetailsLoading || state.isVendorListLoading) {
          return;
        }
        if (state.vendorDetailsResponse != null &&
            state.vendorDetailsResponse!.data?.menuCategories != null &&
            state.vendorDetailsResponse!.data!.menuCategories!.isNotEmpty) {
          _mapDetailsResponseToUI(state.vendorDetailsResponse!);
        } else if (state.vendorResponse != null) {
          _mapResponseToUI(state.vendorResponse!);
        }
      },
      child: BlocBuilder<RestaurantDetailsBloc, RestaurantDetailsState>(
        builder: (context, state) {
          if (state.isVendorListLoading && _apiCategories.isEmpty) {
            return const RestaurantDetailsShimmer();
          }

          final vendor = (state.vendorResponse?.data != null && state.vendorResponse!.data!.isNotEmpty)
              ? state.vendorResponse!.data!.first
              : null;
          final details = state.vendorDetailsResponse?.data;

          final bool isDeliverable = !_isLocationUnserviceable && (
              details?.isDeliverable ??
              vendor?.isDeliverable ??
              widget.item?["isDeliverable"] ??
              widget.item?["isServiceable"] ??
              true);

          final Map<String, dynamic> mergedHeaderItem = {
            ...?widget.item,
            if (vendor != null) ...{
              "name": vendor.entityName,
              "image": vendor.entityImage,
              "isVeg": vendor.foodType?.toLowerCase() == 'veg',
              "isPopular": vendor.isPopular,
              "isServiceable": vendor.isServiceable,
              "foodType": vendor.foodType,
              "food_type": vendor.foodType,
              "entity_contact": vendor.entityContact,
              "isDeliverable": vendor.isDeliverable,
              "distanceKm": vendor.distanceKm,
              "lat": vendor.lat,
              "lng": vendor.lng,
              "address": vendor.address,
              "area": vendor.area,
              "city": vendor.city,
              "avgRating": vendor.avgRating,
              "totalReviews": vendor.totalReviews,
            },
            if (details != null) ...{
              "id": details.id,
              "name": details.entityName,
              "image": details.entityImage,
              "entity_name": details.entityName,
              "entity_image": details.entityImage,
              "entity_contact": details.entityContact,
              "entity_category_name": details.entityCategoryName,
              "email": details.email,
              "city": details.city,
              "area": details.area,
              "address": details.address,
              "lat": details.lat,
              "lng": details.lng,
              "cuisines": details.cuisines,
              "delivery_packaging_type": details.deliveryPackagingType,
              "delivery_packaging_price": details.deliveryPackagingPrice,
              "is_serviceable": details.isServiceable,
              "isServiceable": details.isServiceable,
              "is_popular": details.isPopular,
              "food_type": details.foodType,
              "isDeliverable": details.isDeliverable,
              "distanceKm": details.distanceKm,
              "first_name": details.firstName,
              "middle_name": details.middleName,
              "last_name": details.lastName,
              "avgRating": details.avgRating,
              "totalReviews": details.totalReviews,
            },
            "isServiceable": isDeliverable,
            "isDeliverable": isDeliverable,
          };

          final String? rawFoodType = details?.foodType ??
              vendor?.foodType ??
              widget.item?["food_type"] ??
              widget.item?["foodType"] ??
              mergedHeaderItem["food_type"] ??
              mergedHeaderItem["foodType"];

          final bool showVegNonVegFilter = _doesRestaurantServeBoth(
            foodType: rawFoodType,
            filterFoodTypes: state.filtersData?.foodTypes,
            apiCategories: _apiCategories,
          );

          final double collapsedBarHeight = _isScrolledToTop ? 48.0 : 0.0;
          final double bottomDividerHeight = _isScrolledToTop ? 1.0 : 0.0;
          final double filterTopMargin = 4.0;
          final double filterChipsHeight = 38.0;
          final double filterBottomPadding = 4.0;

          final double filtersHeight =
              filterTopMargin + filterChipsHeight + filterBottomPadding;

          final double totalBottomHeight =
              collapsedBarHeight + filtersHeight + bottomDividerHeight;

          final double darkHeaderHeight = _calculateDarkHeaderHeight(
            context,
            item: mergedHeaderItem,
          );
          final double expandedHeight = _calculateExpandedHeight(
            context,
            isDeliverable,
            showVegNonVegFilter,
            darkHeaderHeight: darkHeaderHeight,
          );

          return BlocListener<FoodCartBloc, CartState>(
            listener: (context, cartState) {
              if (cartState is CartConflictError) {
                CartConflictDialog.showConflictDialog(
                  context,
                  message: cartState.message,
                  isFood: true,
                  onClearAndAdd: () {
                    context.read<FoodCartBloc>().add(
                          ClearCartAndRetryAddEvent(cartState.pendingEvent),
                        );
                  },
                  onKeepExisting: () {
                    context.read<FoodCartBloc>().add(RestoreExistingCartEvent());
                  },
                );
              } else if (cartState is CartActionSuccess) {
                SnackbarUtils.showSuccessSnackbar(context, cartState.message);
              } else if (cartState is CartError) {
                final isServiceabilityError = cartState.message.toLowerCase().contains('serviceable') ||
                    cartState.message.toLowerCase().contains('deliver');
                if (isServiceabilityError) {
                  setState(() {
                    _isLocationUnserviceable = true;
                  });
                  _showUnserviceableLocationDialog(cartState.message);
                } else {
                  SnackbarUtils.showErrorSnackbar(context, cartState.message);
                }
              }
            },
            child: PopScope(
              canPop: true,
              onPopInvokedWithResult: (didPop, result) {
                SystemChrome.setSystemUIOverlayStyle(
                  const SystemUiOverlayStyle(
                    statusBarColor: Colors.transparent,
                    statusBarIconBrightness: Brightness.dark,
                    statusBarBrightness: Brightness.light,
                  ),
                );
              },
              child: Scaffold(
                backgroundColor: Colors.white,
              body: Stack(
              children: [
                Column(
                  children: [
                    Expanded(
                      child: CustomScrollView(
                        controller: _scrollController,
                        slivers: [
                          SliverAppBar(
                            systemOverlayStyle: _isScrolledToTop
                                ? SystemUiOverlayStyle.dark.copyWith(
                                    statusBarColor: Colors.transparent,
                                  )
                                : SystemUiOverlayStyle.light.copyWith(
                                    statusBarColor: Colors.transparent,
                                  ),
                            backgroundColor: Colors.white,
                            expandedHeight: expandedHeight,
                            floating: false,
                            pinned: true,
                            elevation: 0,
                            toolbarHeight: 0,
                            scrolledUnderElevation: 0,
                            automaticallyImplyLeading: true,
                            flexibleSpace: FlexibleSpaceBar(
                              background: RestaurantDarkHeader(
                                item: mergedHeaderItem,
                                headerHeight: darkHeaderHeight,
                              ),
                            ),
                            bottom: PreferredSize(
                              preferredSize: Size.fromHeight(totalBottomHeight),
                              child: Container(
                                height: totalBottomHeight,
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  boxShadow: _isScrolledToTop
                                      ? [
                                          BoxShadow(
                                            color: Colors.black.withValues(
                                              alpha: 0.06,
                                            ),
                                            blurRadius: 4,
                                            offset: const Offset(0, 2),
                                          ),
                                        ]
                                      : null,
                                ),
                                child: ClipRect(
                                  child: SingleChildScrollView(
                                    physics: const NeverScrollableScrollPhysics(),
                                    child: SizedBox(
                                      height: totalBottomHeight,
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.stretch,
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          if (_isScrolledToTop)
                                            SizedBox(
                                              height: 48.0,
                                              child: Padding(
                                                padding: EdgeInsets.symmetric(
                                                  horizontal: 16.w,
                                                ),
                                                child: Row(
                                                  children: [
                                                    GestureDetector(
                                                      behavior: HitTestBehavior.opaque,
                                                      onTap: () {
                                                        SystemChrome.setSystemUIOverlayStyle(
                                                          const SystemUiOverlayStyle(
                                                            statusBarColor: Colors.transparent,
                                                            statusBarIconBrightness: Brightness.dark,
                                                            statusBarBrightness: Brightness.light,
                                                          ),
                                                        );
                                                        Navigator.pop(context);
                                                      },
                                                      child: Padding(
                                                        padding: EdgeInsets.all(4.w),
                                                        child: Icon(
                                                          Icons.arrow_back_ios_new,
                                                          color: Colors.black,
                                                          size: 20.w,
                                                        ),
                                                      ),
                                                    ),
                                                    SizedBox(width: 8.w),
                                                    Expanded(
                                                      child: Text(
                                                        mergedHeaderItem["name"] ??
                                                            'Restaurant Details',
                                                        style: TextStyle(
                                                          fontSize: 16.sp,
                                                          fontWeight: FontWeight.bold,
                                                          color: Colors.black87,
                                                        ),
                                                        maxLines: 1,
                                                        overflow:
                                                            TextOverflow.ellipsis,
                                                      ),
                                                    ),
                                                    GestureDetector(
                                                      behavior: HitTestBehavior.opaque,
                                                      onTap: () => context.push(
                                                        AppRoutePath.search,
                                                        extra: true,
                                                      ),
                                                      child: Padding(
                                                        padding: EdgeInsets.all(4.w),
                                                        child: Icon(
                                                          Icons.search,
                                                          color: Colors.black,
                                                          size: 22.w,
                                                        ),
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              ),
                                            ),
                                          SizedBox(height: filterTopMargin),
                                            SizedBox(
                                              height: filterChipsHeight,
                                              child: FiltersList(
                                                activeFilter: _activeFilter,
                                                showVegNonVegFilter: showVegNonVegFilter,
                                                activeSortBy: _activeSortBy,
                                                activeFoodType: _activeFoodType,
                                                sortOptions: state.filtersData?.sortOptions ?? [],
                                                foodTypes: state.filtersData?.foodTypes ?? [],
                                                onFilterChanged: (newFilter) {
                                                  setState(() {
                                                    _activeFilter = newFilter;
                                                    if (newFilter == 'veg') {
                                                      _activeFoodType = 'veg';
                                                    } else if (newFilter == 'nonveg') {
                                                      _activeFoodType = 'non-veg';
                                                    } else {
                                                      _activeFoodType = null;
                                                    }
                                                  });
                                                  _refetchVendorList();
                                                },
                                                onSortChanged: (sortKey) {
                                                  setState(() {
                                                    _activeSortBy = sortKey;
                                                  });
                                                  _refetchVendorList();
                                                },
                                                onFoodTypeChanged: (foodTypeKey) {
                                                  setState(() {
                                                    _activeFoodType = foodTypeKey;
                                                    if (foodTypeKey == 'veg') {
                                                      _activeFilter = 'veg';
                                                    } else if (foodTypeKey == 'non-veg' || foodTypeKey == 'nonveg') {
                                                      _activeFilter = 'nonveg';
                                                    } else {
                                                      _activeFilter = 'all';
                                                    }
                                                  });
                                                  _refetchVendorList();
                                                },
                                              ),
                                            ),
                                            SizedBox(height: filterBottomPadding),
                                          if (_isScrolledToTop)
                                            Container(
                                              height: 1.0,
                                              color: Colors.grey.shade200,
                                            ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        SliverToBoxAdapter(
                          child: _buildMenuList(
                            isDeliverable,
                            isLoading: state.isVendorDetailsLoading || state.isVendorListLoading,
                          ),
                        ),
                        ],
                      ),
                    ),
                    if (!isDeliverable)
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(
                          vertical: 12,
                          horizontal: 16,
                        ),
                        decoration: const BoxDecoration(
                          color: Color(0xFFFFF3F3),
                          border: Border(
                            top: BorderSide(color: Color(0xFFFFBDBD), width: 1),
                          ),
                        ),
                        child: SafeArea(
                          top: false,
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.location_off,
                                color: Colors.red.shade400,
                                size: 18,
                              ),
                              const SizedBox(width: 8),
                              const Expanded(
                                child: Text(
                                  'Delivery is not available in your area',
                                  style: TextStyle(
                                    color: Color(0xFFD32F2F),
                                    fontWeight: FontWeight.bold,
                                    fontSize: 13,
                                  ),
                                ),
                              ),
                              TextButton(
                                onPressed: () {
                                  context.push(AppRoutePath.selectLocation).then((res) {
                                    if (mounted) {
                                      setState(() {
                                        _isLocationUnserviceable = false;
                                      });
                                      _refetchVendorList();
                                    }
                                  });
                                },
                                style: TextButton.styleFrom(
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                  visualDensity: VisualDensity.compact,
                                  backgroundColor: const Color(0xFFFF6600),
                                  foregroundColor: Colors.white,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                ),
                                child: const Text(
                                  'Change',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 12,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
                Positioned(
                  bottom: 20.h,
                  left: 0,
                  right: 0,
                  child: const SafeArea(
                    top: false,
                    bottom: true,
                    child: FloatingViewCartBar(isFood: true),
                  ),
                ),
                Positioned(
                  bottom: 20.h,
                  right: 16.w,
                  child: SafeArea(
                    top: false,
                    bottom: true,
                    child: _buildMenuButton(),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    },
  ),
);
  }

  Widget _buildMenuButton() {
    return Container(
      width: 58.w,
      height: 58.w,
      decoration: BoxDecoration(
        color: const Color(0xFF0C1014),
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.35),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        shape: const CircleBorder(),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: _showMenuBottomSheet,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.menu_book_rounded,
                color: Colors.white,
                size: 20.w,
              ),
              SizedBox(height: 2.h),
              Text(
                'MENU',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 9.5.sp,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.8,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMenuList(bool isDeliverable, {bool isLoading = false}) {
    if (isLoading) {
      return const RestaurantMenuListShimmer();
    }
    if (_apiCategories.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 32.0, vertical: 80.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.restaurant_menu_outlined,
                size: 56,
                color: Colors.grey.shade400,
              ),
              const SizedBox(height: 16),
              const Text(
                'Menu not available',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Colors.black87,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'This restaurant does not have any active menu items currently.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 13, color: Colors.grey),
              ),
            ],
          ),
        ),
      );
    }

    // Filter categories dynamically based on active filter and search query
    final categoriesToRender = _apiCategories
        .map((cat) {
          final items = cat['items'] as List;
          final filteredItems = items.where((item) {
            // 1. Veg/NonVeg filter
            final isVeg = item['isVeg'] == true;
            if (_activeFilter == 'veg' && !isVeg) return false;
            if (_activeFilter == 'nonveg' && isVeg) return false;

            // 2. Search query filter
            if (_searchQuery.isNotEmpty) {
              final name = (item['name'] as String? ?? '').toLowerCase();
              if (!name.contains(_searchQuery.toLowerCase())) return false;
            }
            return true;
          }).toList();

          if (_activeSortBy != null) {
            filteredItems.sort((a, b) {
              final double priceA = double.tryParse(a['price']?.toString() ?? '0') ?? 0.0;
              final double priceB = double.tryParse(b['price']?.toString() ?? '0') ?? 0.0;
              final double ratingA = double.tryParse(a['avgRating']?.toString() ?? '0') ?? 0.0;
              final double ratingB = double.tryParse(b['avgRating']?.toString() ?? '0') ?? 0.0;

              final sortKey = _activeSortBy!.toLowerCase();
              if (sortKey.contains('price') || sortKey.contains('cost')) {
                if (sortKey.contains('desc') || sortKey.contains('high')) {
                  return priceB.compareTo(priceA);
                } else {
                  return priceA.compareTo(priceB);
                }
              } else if (sortKey.contains('rating')) {
                if (sortKey.contains('asc') || sortKey.contains('low')) {
                  return ratingA.compareTo(ratingB);
                } else {
                  return ratingB.compareTo(ratingA);
                }
              }
              return 0;
            });
          }

          return {...cat, 'filteredItems': filteredItems};
        })
        .where((cat) => (cat['filteredItems'] as List).isNotEmpty)
        .toList();

    if (categoriesToRender.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 32.0, vertical: 80.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.search_off_rounded,
                size: 56,
                color: Colors.grey.shade400,
              ),
              const SizedBox(height: 16),
              Text(
                'No dishes found',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Colors.grey.shade800,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                "We couldn't find any dishes matching '${_searchQuery}' or current filters.",
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 13, color: Colors.grey),
              ),
            ],
          ),
        ),
      );
    }

    // Guard: ensure _categoryKeys always matches current categoriesToRender length
    if (_categoryKeys.length != categoriesToRender.length) {
      _categoryKeys = List.generate(
        categoriesToRender.length,
        (_) => GlobalKey(),
      );
    }

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 0.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ...categoriesToRender.asMap().entries.map((entry) {
            final index = entry.key;
            final category = entry.value;
            final itemsToRender = category['filteredItems'] as List;

            return Container(
              key: _categoryKeys[index],
              child: CategoryAccordion(
                title: '${category['title']} (${itemsToRender.length})',
                subtitle: category['subtitle'],
                hasNewBadge: category['hasNewBadge'] ?? false,
                isExpanded: category['isExpanded'] ?? false,
                items: itemsToRender,
                onItemTap: _showItemDetailsBottomSheet,
                isDeliverable: isDeliverable,
                onTap: () {
                  setState(() {
                    for (var mainCat in _apiCategories) {
                      if (mainCat['title'] == category['title']) {
                        mainCat['isExpanded'] =
                            !(mainCat['isExpanded'] as bool);
                        break;
                      }
                    }
                  });
                },
              ),
            );
          }),
          SizedBox(height: 120.h),
        ],
      ),
    );
  }
}
