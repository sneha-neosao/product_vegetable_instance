import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/utils/distance_formatter.dart';
import '../../../../core/utils/location_service.dart';
import '../../../../core/utils/responsive_utils.dart';
import '../../../../core/utils/snackbar_utils.dart';
import '../../../../widgets/floating_view_cart_bar.dart';
import '../../../../routes/app_route_path.dart';
import '../bloc/food_search/food_search_bloc.dart';
import '../bloc/food_search/food_search_event.dart';
import '../bloc/food_search/food_search_state.dart';
import 'package:vegetable_product_app/remote/models/vendor_model/web_vendor_search_response_model.dart';
import '../widget/food_search_bar.dart';
import '../widget/veg_nonveg_filter.dart';
import '../widget/Vendor_Item_Details_Card.dart';
import '../../cart/bloc/food_cart_bloc.dart';
import '../../cart/bloc/cart_event.dart';
import '../../cart/bloc/cart_state.dart';
import 'package:vegetable_product_app/remote/models/cart_model/cart_model.dart';
import '../../cart/presentation/widgets/cart_conflict_dialog.dart';
import '../../restaurant_details/widget/customization_bottom_sheet.dart';
import '../../../../widgets/shimmer_placeholder.dart';
import '../../../../widgets/recent_searches_widget.dart';
import '../../../../core/storage/secure_storage.dart';
import 'package:vegetable_product_app/config/injector_conf.dart';
import 'package:vegetable_product_app/core/utils/logger.dart';
import 'package:vegetable_product_app/remote/datasource/auth_remote_datasource.dart';
import 'package:vegetable_product_app/features/restaurant_details/domain/usecase/restaurant_details_usecases.dart';

class FoodSearchPage extends StatefulWidget {
  const FoodSearchPage({super.key});

  @override
  State<FoodSearchPage> createState() => _FoodSearchPageState();
}

class _FoodSearchPageState extends State<FoodSearchPage> {
  final TextEditingController _searchController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final FocusNode _focusNode = FocusNode();
  Timer? _debounceTimer;
  List<String> _recentSearches = [];
  int? _loadingItemId;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
    _focusNode.addListener(() {
      if (_focusNode.hasFocus) {
        _loadRecentSearches();
      }
    });
    _loadRecentSearches();
    _refreshCart();
  }

  Future<Map<String, double>> _getEffectiveCoordinates() async {
    double lat = locationService.locationNotifier.value?.lat ?? 0.0;
    double lng = locationService.locationNotifier.value?.lng ?? 0.0;
    if (lat == 0.0 || lng == 0.0) {
      try {
        final savedJson = await SecureStorage.getActiveLocationJson();
        if (savedJson != null && savedJson.isNotEmpty) {
          final decoded = jsonDecode(savedJson);
          lat = (decoded['lat'] as num?)?.toDouble() ?? 0.0;
          lng = (decoded['lng'] as num?)?.toDouble() ?? 0.0;
        }
      } catch (_) {}
    }
    return {'lat': lat, 'lng': lng};
  }

  void _refreshCart() {
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      final loc = await _getEffectiveCoordinates();
      if (!mounted) return;
      context.read<FoodCartBloc>().add(
            GetCartListEvent(
              lat: loc['lat'] ?? 0.0,
              lng: loc['lng'] ?? 0.0,
            ),
          );
    });
  }

  Future<void> _loadRecentSearches() async {
    final list = await SecureStorage.getRecentSearches(isFood: true);
    if (mounted) {
      setState(() {
        _recentSearches = list;
      });
    }
  }

  Future<void> _saveRecentSearch(String query) async {
    final trimmed = query.trim();
    if (trimmed.isEmpty) return;
    await SecureStorage.saveRecentSearch(trimmed, isFood: true);
    await _loadRecentSearches();
  }

  Future<void> _clearAllRecentSearches() async {
    await SecureStorage.clearRecentSearches(isFood: true);
    if (mounted) {
      setState(() {
        _recentSearches = [];
      });
    }
  }

  Future<void> _deleteRecentSearchItem(String item) async {
    await SecureStorage.removeRecentSearch(item, isFood: true);
    if (mounted) {
      setState(() {
        _recentSearches.remove(item);
      });
    }
  }

  void _onSelectRecentSearch(String item) {
    _debounceTimer?.cancel();
    _searchController.text = item;
    _searchController.selection = TextSelection.fromPosition(
      TextPosition(offset: item.length),
    );
    _saveRecentSearch(item);

    final loc = locationService.locationNotifier.value;
    context.read<FoodSearchBloc>().add(
          FoodSearchQueryChangedEvent(
            query: item,
            lat: loc?.lat,
            lng: loc?.lng,
          ),
        );
    setState(() {});
  }

  void _onScroll() {
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 200) {
      final loc = locationService.locationNotifier.value;
      context.read<FoodSearchBloc>().add(
            FoodSearchLoadMoreEvent(lat: loc?.lat, lng: loc?.lng),
          );
    }
  }

  void _onSearchChanged(String val) {
    setState(() {});
    _debounceTimer?.cancel();
    final query = val.trim();

    if (query.isNotEmpty) {
      _debounceTimer = Timer(const Duration(milliseconds: 300), () {
        final loc = locationService.locationNotifier.value;
        context.read<FoodSearchBloc>().add(
              FoodSearchQueryChangedEvent(
                query: query,
                lat: loc?.lat,
                lng: loc?.lng,
              ),
            );
      });
    } else {
      context.read<FoodSearchBloc>().add(const FoodSearchClearEvent());
    }
  }

  void _onClear() {
    _debounceTimer?.cancel();
    _searchController.clear();
    setState(() {});
    context.read<FoodSearchBloc>().add(const FoodSearchClearEvent());
    _loadRecentSearches();
  }

  @override
  void dispose() {
    _debounceTimer?.cancel();
    _searchController.dispose();
    _scrollController.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _navigateToRestaurant(WebVendorData vendor) {
    if (!vendor.isServiceable) {
      SnackbarUtils.showSuccessSnackbar(
        context,
        "restaurant is unavailable",
      );
      return;
    }
    final currentQuery = _searchController.text.trim();
    if (currentQuery.length >= 3) {
      _saveRecentSearch(currentQuery);
    }
    context.push(
      AppRoutePath.restaurantDetails,
      extra: {
        "id": vendor.id,
        "name": vendor.entityName ?? "Restaurant",
        "image": vendor.entityImage ?? "",
        "location": [
          if (vendor.area != null && vendor.area!.isNotEmpty) vendor.area,
          if (vendor.city != null && vendor.city!.isNotEmpty) vendor.city,
        ].join(', '),
        "foodType": vendor.foodType ?? "both",
        "isServiceable": vendor.isServiceable,
        "isDeliverable": vendor.isDeliverable == true,
        "distanceKm": vendor.distanceKm,
      },
    );
  }

  Future<void> _addItemToCart(WebVendorData vendor, WebVendorItem item) async {
    if (item.id == null) return;
    final currentQuery = _searchController.text.trim();
    if (currentQuery.length >= 3) {
      _saveRecentSearch(currentQuery);
    }
    await CartValidationHelper.checkAndShowConflictDialog(
      context,
      isAddingFood: true,
      newVendorId: vendor.id,
      onStartLoading: () {
        if (mounted) {
          setState(() => _loadingItemId = item.id);
        }
      },
      onKeepExisting: () {
        context.read<FoodCartBloc>().add(RestoreExistingCartEvent());
      },
      onClearAndAdd: () async {
        final loc = await _getEffectiveCoordinates();
        if (!mounted) return;
        context.read<FoodCartBloc>().add(
              AddToCartEvent(
                productVariantId: item.id!,
                quantity: 1,
                lat: loc['lat'] ?? 0.0,
                lng: loc['lng'] ?? 0.0,
              ),
            );
      },
    );
  }

  Future<void> _openCustomizationSheet(WebVendorData vendor, WebVendorItem item) async {
    if (item.id == null) return;
    final currentQuery = _searchController.text.trim();
    if (currentQuery.length >= 3) {
      _saveRecentSearch(currentQuery);
    }

    if (!mounted) return;
    CustomizationBottomSheet.show(
      context,
      item: item,
      vendorId: vendor.id,
      onStartLoading: () {
        if (mounted) {
          setState(() => _loadingItemId = item.id);
        }
      },
      onAdd: (qty, addonIds, addonData) async {
        if (mounted) {
          setState(() => _loadingItemId = item.id);
        }
        final loc = await _getEffectiveCoordinates();
        if (!mounted) return;
        context.read<FoodCartBloc>().add(
              AddToCartEvent(
                productVariantId: item.id!,
                quantity: qty,
                lat: loc['lat'] ?? 0.0,
                lng: loc['lng'] ?? 0.0,
                addonIds: addonIds,
                addonData: addonData,
              ),
            );
      },
    );
  }

  void _handleBackNavigation() {
    if (context.canPop()) {
      context.pop();
    } else if (Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
    } else {
      context.go(AppRoutePath.home);
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        _handleBackNavigation();
      },
      child: Scaffold(
        backgroundColor: const Color(0xFFF8F9FA),
        appBar: AppBar(
          systemOverlayStyle: const SystemUiOverlayStyle(
            statusBarColor: Colors.transparent,
            statusBarIconBrightness: Brightness.dark,
            statusBarBrightness: Brightness.light,
          ),
          backgroundColor: Colors.white,
          elevation: 0,
          centerTitle: true,
          title: Text(
            'Search Food & Restaurants',
            style: TextStyle(
              color: Colors.black87,
              fontWeight: FontWeight.bold,
              fontSize: 17.sp,
            ),
          ),
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_ios_new, color: Colors.black87),
            onPressed: _handleBackNavigation,
          ),
        ),
        body: BlocListener<FoodCartBloc, CartState>(
          listener: (context, state) {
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
          child: Stack(
            children: [
              Column(
                children: [
                  Container(
                    color: Colors.white,
                    padding: EdgeInsets.only(bottom: 8.h),
                    child: FoodSearchBar(
                      controller: _searchController,
                      focusNode: _focusNode,
                      autofocus: true,
                      hintText: 'Search restaurants, dishes...',
                      onTap: () {
                        _loadRecentSearches();
                      },
                      onChanged: _onSearchChanged,
                      onSubmitted: (val) {
                        _debounceTimer?.cancel();
                        final query = val.trim();
                        if (query.isNotEmpty) {
                          _saveRecentSearch(query);
                          final loc = locationService.locationNotifier.value;
                          context.read<FoodSearchBloc>().add(
                                FoodSearchQueryChangedEvent(
                                  query: query,
                                  lat: loc?.lat,
                                  lng: loc?.lng,
                                ),
                              );
                        }
                      },
                      onClear: _onClear,
                    ),
                  ),
                  Expanded(
                    child: BlocBuilder<FoodSearchBloc, FoodSearchState>(
                      builder: (context, state) {
                        final query = _searchController.text.trim();

                        if (state is FoodSearchLoading) {
                          return _buildShimmerLoading();
                        } else if (state is FoodSearchError) {
                          return _buildErrorState(state.message);
                        } else if (state is FoodSearchLoaded) {
                          if (state.vendors.isEmpty) {
                            return _buildEmptyState(state.query);
                          }
                          return _buildResultsList(state);
                        }

                        if (_recentSearches.isNotEmpty) {
                          return SingleChildScrollView(
                            keyboardDismissBehavior:
                                ScrollViewKeyboardDismissBehavior.onDrag,
                            child: RecentSearchesWidget(
                              recentSearches: _recentSearches,
                              onSelect: _onSelectRecentSearch,
                              onClearAll: _clearAllRecentSearches,
                              onDeleteItem: _deleteRecentSearchItem,
                              primaryColor: const Color(0xFFFC8019),
                            ),
                          );
                        }
                        return _buildInitialPrompt();
                      },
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
                  child: FloatingViewCartBar(isFood: true),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildShimmerLoading() {
    return ListView.builder(
      padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 10.h),
      itemCount: 3,
      physics: const NeverScrollableScrollPhysics(),
      itemBuilder: (context, _) => _buildShimmerCard(),
    );
  }

  Widget _buildShimmerCard() {
    return Container(
      margin: EdgeInsets.symmetric(vertical: 8.h),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16.w),
        border: Border.all(color: Colors.grey.shade200, width: 1),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Restaurant info row ──────────────────────────────────────────
          Padding(
            padding: EdgeInsets.all(12.w),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Restaurant image
                ShimmerPlaceholder.rounded(
                  width: 95.w,
                  height: 95.w,
                  borderRadius: 10,
                ),
                SizedBox(width: 12.w),
                // Info lines
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      ShimmerPlaceholder.rounded(height: 14.h, borderRadius: 4),
                      SizedBox(height: 8.h),
                      ShimmerPlaceholder.rounded(
                        width: 80.w,
                        height: 12.h,
                        borderRadius: 4,
                      ),
                      SizedBox(height: 8.h),
                      ShimmerPlaceholder.rounded(
                        width: 120.w,
                        height: 11.h,
                        borderRadius: 4,
                      ),
                      SizedBox(height: 8.h),
                      ShimmerPlaceholder.rounded(
                        width: 90.w,
                        height: 11.h,
                        borderRadius: 4,
                      ),
                      SizedBox(height: 10.h),
                      ShimmerPlaceholder.rounded(
                        width: 70.w,
                        height: 18.h,
                        borderRadius: 6,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // ── Divider ─────────────────────────────────────────────────────
          Padding(
            padding: EdgeInsets.symmetric(horizontal: 12.w),
            child: Divider(height: 1, thickness: 0.8, color: Colors.grey.shade200),
          ),
          SizedBox(height: 10.h),

          // ── Dishes label row ─────────────────────────────────────────────
          Padding(
            padding: EdgeInsets.symmetric(horizontal: 12.w),
            child: Row(
              children: [
                ShimmerPlaceholder.rounded(
                  width: 140.w,
                  height: 11.h,
                  borderRadius: 4,
                ),
                const Spacer(),
                ShimmerPlaceholder.rounded(
                  width: 45.w,
                  height: 11.h,
                  borderRadius: 4,
                ),
              ],
            ),
          ),
          SizedBox(height: 10.h),

          // ── Horizontal item card shimmers ────────────────────────────────
          SizedBox(
            height: 160.h,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              padding: EdgeInsets.symmetric(horizontal: 10.w),
              itemCount: 3,
              physics: const NeverScrollableScrollPhysics(),
              itemBuilder: (context, _) => Container(
                width: 135.w,
                margin: EdgeInsets.symmetric(horizontal: 4.w, vertical: 2.h),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12.w),
                  border: Border.all(color: Colors.grey.shade200, width: 0.9),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Dish image
                    ShimmerPlaceholder.rounded(
                      width: double.infinity,
                      height: 70.h,
                      borderRadius: 12,
                    ),
                    Padding(
                      padding: EdgeInsets.fromLTRB(7.w, 6.h, 7.w, 0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          ShimmerPlaceholder.rounded(
                            width: 60.w,
                            height: 10.h,
                            borderRadius: 3,
                          ),
                          SizedBox(height: 5.h),
                          ShimmerPlaceholder.rounded(
                            height: 11.h,
                            borderRadius: 3,
                          ),
                          SizedBox(height: 8.h),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              ShimmerPlaceholder.rounded(
                                width: 40.w,
                                height: 13.h,
                                borderRadius: 3,
                              ),
                              ShimmerPlaceholder.rounded(
                                width: 32.w,
                                height: 20.h,
                                borderRadius: 4,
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
          ),
          SizedBox(height: 10.h),
        ],
      ),
    );
  }

  Widget _buildUnderMinCharsPrompt(String query) {
    return Center(
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: 32.w),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 60.w,
              height: 60.w,
              decoration: BoxDecoration(
                color: Colors.orange.shade50,
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.search,
                size: 30.w,
                color: const Color(0xFFFC8019),
              ),
            ),
            SizedBox(height: 14.h),
            Text(
              'Keep typing...',
              style: TextStyle(
                fontSize: 15.sp,
                fontWeight: FontWeight.bold,
                color: Colors.black87,
              ),
            ),
            SizedBox(height: 6.h),
            Text(
              'Enter at least 3 characters to search (${query.length}/3)',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13.sp,
                color: Colors.grey.shade600,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInitialPrompt() {
    return Center(
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: 32.w),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 80.w,
              height: 80.w,
              decoration: BoxDecoration(
                color: Colors.orange.shade50,
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.restaurant_menu_rounded,
                size: 40.w,
                color: const Color(0xFFFC8019),
              ),
            ),
            SizedBox(height: 16.h),
            Text(
              'Search for food & restaurants',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 16.sp,
                color: Colors.grey.shade800,
                fontWeight: FontWeight.w600,
              ),
            ),
            SizedBox(height: 8.h),
            Text(
              'Find your favorite dishes, cuisines, or restaurants nearby',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13.sp,
                color: Colors.grey.shade500,
                height: 1.4,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState(String query) {
    return Center(
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: 32.w),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.search_off_rounded,
              size: 56.w,
              color: Colors.grey.shade400,
            ),
            SizedBox(height: 16.h),
            Text(
              'No results found for "$query"',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 16.sp,
                color: Colors.grey.shade800,
                fontWeight: FontWeight.w600,
              ),
            ),
            SizedBox(height: 8.h),
            Text(
              'Try searching with a different keyword or dish name',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13.sp,
                color: Colors.grey.shade500,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildErrorState(String message) {
    return Center(
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: 32.w),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.error_outline_rounded,
              size: 56.w,
              color: Colors.red.shade400,
            ),
            SizedBox(height: 16.h),
            Text(
              'Oops! Something went wrong',
              style: TextStyle(
                fontSize: 16.sp,
                color: Colors.grey.shade800,
                fontWeight: FontWeight.w600,
              ),
            ),
            SizedBox(height: 8.h),
            Text(
              message,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13.sp,
                color: Colors.grey.shade500,
              ),
            ),
            SizedBox(height: 16.h),
            ElevatedButton(
              onPressed: () {
                final query = _searchController.text.trim();
                if (query.length >= 3) {
                  final loc = locationService.locationNotifier.value;
                  context.read<FoodSearchBloc>().add(
                        FoodSearchQueryChangedEvent(
                          query: query,
                          lat: loc?.lat,
                          lng: loc?.lng,
                        ),
                      );
                }
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF138808),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8.w),
                ),
              ),
              child: const Text('Try Again', style: TextStyle(color: Colors.white)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildResultsList(FoodSearchLoaded state) {
    final vendors = state.vendors;

    return ListView.builder(
      controller: _scrollController,
      padding: EdgeInsets.fromLTRB(14.w, 10.h, 14.w, 90.h),
      itemCount: vendors.length + (state.isPaginating ? 1 : 0),
      itemBuilder: (context, index) {
        if (index == vendors.length) {
          return Padding(
            padding: EdgeInsets.symmetric(vertical: 16.h),
            child: const Center(
              child: CircularProgressIndicator(
                strokeWidth: 2.5,
                color: Color(0xFF138808),
              ),
            ),
          );
        }

        final vendor = vendors[index];
        return _buildRestaurantCardWithItems(vendor);
      },
    );
  }

  Widget _buildRestaurantCardWithItems(WebVendorData vendor) {
    final bool isDeliverable = vendor.isServiceable;
    // Use rating from search API (rating), fall back to avgRating
    final double rating = vendor.rating ?? vendor.avgRating ?? 0.0;
    final int? reviewCount = vendor.totalRatingsCount ?? vendor.totalReviews;
    final int? totalProductsCount = vendor.totalProductsCount;
    final bool showViewAll = (totalProductsCount != null && totalProductsCount > 5);

    // Use productList (new search API) first, fall back to menuCategories items
    final List<WebVendorItem> matchingItems = [];
    final Set<String> categories = {};

    if (vendor.productList != null && vendor.productList!.isNotEmpty) {
      matchingItems.addAll(vendor.productList!);
    } else if (vendor.menuCategories != null) {
      for (final cat in vendor.menuCategories!) {
        if (cat.menuCategoryName != null && cat.menuCategoryName!.trim().isNotEmpty) {
          categories.add(cat.menuCategoryName!.trim());
        }
        if (cat.vendorItems != null) {
          matchingItems.addAll(cat.vendorItems!);
        }
      }
    }

    // Collect categories from menuCategories for cuisine display
    if (vendor.menuCategories != null && categories.isEmpty) {
      for (final cat in vendor.menuCategories!) {
        if (cat.menuCategoryName != null && cat.menuCategoryName!.trim().isNotEmpty) {
          categories.add(cat.menuCategoryName!.trim());
        }
      }
    }

    final String cuisinesString = categories.isNotEmpty
        ? categories.join(', ')
        : (vendor.foodType ?? '');

    final String locationString = [
      if (vendor.area != null && vendor.area!.isNotEmpty) vendor.area,
      if (vendor.city != null && vendor.city!.isNotEmpty) vendor.city,
    ].join(', ');

    return Container(
      margin: EdgeInsets.symmetric(vertical: 8.h),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16.w),
        border: Border.all(color: Colors.grey.shade200, width: 1),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── 1. Top Restaurant Info Section ──────────────────────────────
          GestureDetector(
            onTap: () => _navigateToRestaurant(vendor),
            behavior: HitTestBehavior.opaque,
            child: Padding(
              padding: EdgeInsets.all(12.w),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Restaurant Image
                  Stack(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(10.w),
                        child: Image.network(
                          vendor.entityImage ?? '',
                          width: 95.w,
                          height: 95.w,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => Container(
                            width: 95.w,
                            height: 95.w,
                            color: Colors.orange.shade50,
                            child: Icon(
                              Icons.restaurant,
                              color: Colors.orange.shade200,
                              size: 28.w,
                            ),
                          ),
                        ),
                      ),
                      if (!isDeliverable)
                        Positioned(
                          bottom: 0,
                          left: 0,
                          right: 0,
                          child: Container(
                            padding: EdgeInsets.symmetric(
                              horizontal: 4.w,
                              vertical: 2.h,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.black.withValues(alpha: 0.75),
                              borderRadius: BorderRadius.only(
                                bottomLeft: Radius.circular(10.w),
                                bottomRight: Radius.circular(10.w),
                              ),
                            ),
                            child: Text(
                              'Out of Delivery Area',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 7.sp,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                  SizedBox(width: 12.w),

                  // Details
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Food type dot indicator + Name
                        Row(
                          children: [
                            FoodTypeIcon(foodType: vendor.foodType),
                            SizedBox(width: 6.w),
                            Expanded(
                              child: Text(
                                vendor.entityName ?? 'Restaurant',
                                style: TextStyle(
                                  fontSize: 15.sp,
                                  fontWeight: FontWeight.w900,
                                  color: isDeliverable
                                      ? Colors.black87
                                      : Colors.grey.shade600,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                        SizedBox(height: 5.h),

                        // Rating pill
                        Container(
                          padding: EdgeInsets.symmetric(
                            horizontal: 6.w,
                            vertical: 2.h,
                          ),
                          decoration: BoxDecoration(
                            color: isDeliverable
                                ? (rating >= 4.0 || rating == 0.0
                                    ? const Color(0xFFE8F5E9)
                                    : const Color(0xFFFFF8E1))
                                : Colors.grey.shade100,
                            borderRadius: BorderRadius.circular(4.w),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.star,
                                color: isDeliverable
                                    ? (rating >= 4.0 || rating == 0.0
                                        ? const Color(0xFF0F8A5F)
                                        : Colors.amber.shade800)
                                    : Colors.grey.shade400,
                                size: 11.w,
                              ),
                              SizedBox(width: 2.w),
                              Text(
                                rating == 0.0 ? "0" : rating.toStringAsFixed(1),
                                style: TextStyle(
                                  fontSize: 10.5.sp,
                                  fontWeight: FontWeight.w900,
                                  color: isDeliverable
                                      ? (rating >= 4.0 || rating == 0.0
                                          ? const Color(0xFF0F8A5F)
                                          : Colors.amber.shade800)
                                      : Colors.grey.shade500,
                                ),
                              ),
                              if (reviewCount != null && reviewCount > 0) ...[
                                SizedBox(width: 3.w),
                                Text(
                                  "($reviewCount)",
                                  style: TextStyle(
                                    fontSize: 9.5.sp,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.grey.shade600,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                        SizedBox(height: 4.h),

                        // Cuisines / Category
                        if (cuisinesString.isNotEmpty)
                          Text(
                            cuisinesString,
                            style: TextStyle(
                              color: Colors.grey.shade600,
                              fontSize: 11.sp,
                              fontWeight: FontWeight.w500,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        SizedBox(height: 3.h),

                        // Location
                        if (locationString.isNotEmpty)
                          Row(
                            children: [
                              Icon(
                                Icons.location_on_outlined,
                                color: Colors.grey.shade400,
                                size: 12.w,
                              ),
                              SizedBox(width: 2.w),
                              Expanded(
                                child: Text(
                                  locationString,
                                  style: TextStyle(
                                    color: Colors.grey.shade500,
                                    fontSize: 11.sp,
                                    fontWeight: FontWeight.w500,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),

                        // Distance + Delivery time or Unavailable badge
                        Row(
                          children: [
                            if (vendor.distanceKm != null)
                              Container(
                                margin: EdgeInsets.only(top: 6.h),
                                padding: EdgeInsets.symmetric(
                                  horizontal: 7.w,
                                  vertical: 3.h,
                                ),
                                decoration: BoxDecoration(
                                  color: isDeliverable
                                      ? const Color(0xFFF0FAF4)
                                      : Colors.grey.shade100,
                                  borderRadius: BorderRadius.circular(6.w),
                                  border: Border.all(
                                    color: isDeliverable
                                        ? const Color(0xFFB2DFCC)
                                        : Colors.grey.shade300,
                                  ),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      Icons.location_on,
                                      color: isDeliverable
                                          ? const Color(0xFF0F8A5F)
                                          : Colors.grey.shade400,
                                      size: 11.w,
                                    ),
                                    SizedBox(width: 3.w),
                                    Text(
                                      formatDistance(vendor.distanceKm!),
                                      style: TextStyle(
                                        fontSize: 10.sp,
                                        fontWeight: FontWeight.w800,
                                        color: isDeliverable
                                            ? const Color(0xFF0F8A5F)
                                            : Colors.grey.shade500,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            if (vendor.deliveryTime != null &&
                                vendor.deliveryTime!.isNotEmpty) ...[
                              SizedBox(width: 6.w),
                              Container(
                                margin: EdgeInsets.only(top: 6.h),
                                padding: EdgeInsets.symmetric(
                                  horizontal: 7.w,
                                  vertical: 3.h,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.orange.shade50,
                                  borderRadius: BorderRadius.circular(6.w),
                                  border: Border.all(
                                    color: Colors.orange.shade200,
                                  ),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      Icons.access_time_rounded,
                                      color: Colors.orange.shade700,
                                      size: 11.w,
                                    ),
                                    SizedBox(width: 3.w),
                                    Text(
                                      vendor.deliveryTime!,
                                      style: TextStyle(
                                        fontSize: 10.sp,
                                        fontWeight: FontWeight.w700,
                                        color: Colors.orange.shade700,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                            if (!isDeliverable) ...[
                              SizedBox(width: 6.w),
                              Container(
                                margin: EdgeInsets.only(top: 6.h),
                                padding: EdgeInsets.symmetric(
                                  horizontal: 7.w,
                                  vertical: 3.h,
                                ),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFFFF3F3),
                                  borderRadius: BorderRadius.circular(6.w),
                                  border: Border.all(
                                    color: const Color(0xFFFFBDBD),
                                    width: 0.8,
                                  ),
                                ),
                                child: Text(
                                  "Unavailable",
                                  style: TextStyle(
                                    fontSize: 10.sp,
                                    fontWeight: FontWeight.w600,
                                    color: Colors.red.shade400,
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),

          // ── 2. Horizontally Scrollable Items Cards Row ──────────────────
          if (matchingItems.isNotEmpty && isDeliverable) ...[
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 12.w),
              child: Divider(
                height: 1,
                thickness: 0.8,
                color: Colors.grey.shade200,
              ),
            ),
            SizedBox(height: 10.h),
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 12.w),
              child: Row(
                children: [
                  Text(
                    'DISHES MATCHING SEARCH',
                    style: TextStyle(
                      fontSize: 10.5.sp,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.7,
                      color: Colors.grey.shade600,
                    ),
                  ),
                  const Spacer(),
                  Text(
                    '${totalProductsCount ?? matchingItems.length} items',
                    style: TextStyle(
                      fontSize: 10.5.sp,
                      fontWeight: FontWeight.w600,
                      color: Colors.grey.shade500,
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(height: 8.h),
            SizedBox(
              height: 160.h,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                padding: EdgeInsets.symmetric(horizontal: 10.w),
                itemCount: matchingItems.length + (showViewAll ? 1 : 0),
                itemBuilder: (context, itemIdx) {
                  if (showViewAll && itemIdx == matchingItems.length) {
                    return _buildViewAllCard(vendor, totalProductsCount);
                  }
                  final item = matchingItems[itemIdx];
                  return _buildItemCard(vendor, item, isDeliverable);
                },
              ),
            ),
            SizedBox(height: 10.h),
          ],
        ],
      ),
    );
  }

  Widget _buildViewAllCard(WebVendorData vendor, int totalCount) {
    return GestureDetector(
      onTap: () => _navigateToRestaurant(vendor),
      child: Container(
        width: 110.w,
        margin: EdgeInsets.symmetric(horizontal: 4.w, vertical: 2.h),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              const Color(0xFFFC8019).withValues(alpha: 0.08),
              const Color(0xFFFC8019).withValues(alpha: 0.15),
            ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(12.w),
          border: Border.all(
            color: const Color(0xFFFC8019).withValues(alpha: 0.4),
            width: 1.2,
          ),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 42.w,
              height: 42.w,
              decoration: BoxDecoration(
                color: const Color(0xFFFC8019).withValues(alpha: 0.15),
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.restaurant_menu_rounded,
                color: const Color(0xFFFC8019),
                size: 22.w,
              ),
            ),
            SizedBox(height: 8.h),
            Text(
              'View All',
              style: TextStyle(
                fontSize: 12.sp,
                fontWeight: FontWeight.w900,
                color: const Color(0xFFFC8019),
              ),
            ),
            SizedBox(height: 2.h),
            Text(
              '$totalCount dishes',
              style: TextStyle(
                fontSize: 10.sp,
                fontWeight: FontWeight.w500,
                color: Colors.grey.shade600,
              ),
            ),
            SizedBox(height: 6.h),
            Container(
              padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 3.h),
              decoration: BoxDecoration(
                color: const Color(0xFFFC8019),
                borderRadius: BorderRadius.circular(20.w),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'See More',
                    style: TextStyle(
                      fontSize: 9.sp,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                    ),
                  ),
                  SizedBox(width: 3.w),
                  Icon(
                    Icons.arrow_forward_rounded,
                    color: Colors.white,
                    size: 10.w,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildItemCard(
    WebVendorData vendor,
    WebVendorItem item,
    bool isDeliverable,
  ) {
    final prepTime = item.preparationTime ?? item.totalDeliveryTime;
    final price = item.salePrice?.toStringAsFixed(0) ?? '0';

    return Container(
      width: 135.w,
      margin: EdgeInsets.symmetric(horizontal: 4.w, vertical: 2.h),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12.w),
        border: Border.all(color: Colors.grey.shade200, width: 0.9),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 5,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: InkWell(
        onTap: () {
          if (item.id != null) {
            VenderItemDetailsCard.show(
              context,
              item.id!,
              isDeliverable,
              fallbackRating: item.avgRating ?? vendor.avgRating ?? vendor.rating,
              fallbackTotalReviews: item.totalReviews ?? vendor.totalReviews,
            );
          } else {
            _navigateToRestaurant(vendor);
          }
        },
        borderRadius: BorderRadius.circular(12.w),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Compact Image
            ClipRRect(
              borderRadius: BorderRadius.vertical(top: Radius.circular(12.w)),
              child: Stack(
                children: [
                  Container(
                    height: 70.h,
                    width: double.infinity,
                    color: Colors.grey.shade100,
                    child: item.primaryImage != null && item.primaryImage!.isNotEmpty
                        ? Image.network(
                            item.primaryImage!,
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) => Center(
                              child: Icon(
                                Icons.fastfood,
                                color: Colors.grey.shade300,
                                size: 22.w,
                              ),
                            ),
                          )
                        : Center(
                            child: Icon(
                              Icons.fastfood,
                              color: Colors.grey.shade300,
                              size: 22.w,
                            ),
                          ),
                  ),
                  if (!isDeliverable)
                    Positioned(
                      bottom: 0,
                      left: 0,
                      right: 0,
                      child: Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: 4.w,
                          vertical: 2.h,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.72),
                          borderRadius: BorderRadius.only(
                            bottomLeft: Radius.circular(12.w),
                            bottomRight: Radius.circular(12.w),
                          ),
                        ),
                        child: Text(
                          'Unavailable',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 7.sp,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),

            // Content
            Expanded(
              child: Padding(
                padding: EdgeInsets.fromLTRB(7.w, 4.h, 7.w, 5.h),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Veg/Non-Veg icon + preparation time
                    Row(
                      children: [
                        FoodTypeIcon(foodType: item.cuisineType),
                        if (prepTime != null && prepTime > 0) ...[
                          SizedBox(width: 3.w),
                          Icon(
                            Icons.access_time_rounded,
                            size: 10.w,
                            color: Colors.grey.shade700,
                          ),
                          SizedBox(width: 2.w),
                          Expanded(
                            child: Text(
                              '$prepTime mins',
                              style: TextStyle(
                                fontSize: 9.sp,
                                fontWeight: FontWeight.bold,
                                color: Colors.black87,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ],
                    ),
                    SizedBox(height: 3.h),

                    // Item Name
                    Text(
                      item.itemName ?? '',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 11.5.sp,
                        fontWeight: FontWeight.bold,
                        color: Colors.black87,
                      ),
                    ),

                    const Spacer(),

                    // Price and ADD button
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        // Price (bold text, no bg color)
                        Expanded(
                          child: Text(
                            '₹$price',
                            style: TextStyle(
                              color: const Color(0xFF1E242B),
                              fontSize: 12.5.sp,
                              fontWeight: FontWeight.w900,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        SizedBox(width: 3.w),

                        // ADD button or Not Available label
                        if (!isDeliverable)
                          Container(
                            padding: EdgeInsets.symmetric(
                              horizontal: 6.w,
                              vertical: 3.h,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.grey.shade100,
                              borderRadius: BorderRadius.circular(5.w),
                              border: Border.all(
                                color: Colors.grey.shade300,
                                width: 1,
                              ),
                            ),
                            child: Text(
                              'Not Available',
                              style: TextStyle(
                                color: Colors.grey.shade500,
                                fontSize: 8.5.sp,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          )
                        else
                        BlocConsumer<FoodCartBloc, CartState>(
                          listener: (context, cartState) {
                            if (cartState is CartLoaded ||
                                cartState is CartActionSuccess ||
                                cartState is CartError ||
                                cartState is CartConflictError) {
                              if (mounted && _loadingItemId != null) {
                                setState(() {
                                  _loadingItemId = null;
                                });
                              }
                            }
                          },
                          builder: (_, cartState) {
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
                                if (ci.productVariantId == item.id ||
                                    ci.vendorItemId == item.id.toString() ||
                                    ci.id == item.id) {
                                  cartItem = ci;
                                  break;
                                }
                              }
                            }

                            final int currentQty = cartItem?.quantity ?? 0;
                            final bool isItemLoading =
                                (_loadingItemId == item.id) ||
                                (cartState is CartLoading && _loadingItemId == item.id);

                            if (currentQty > 0) {
                              return Container(
                                width: 54.w,
                                height: 34.h,
                                decoration: BoxDecoration(
                                  gradient: const LinearGradient(
                                    colors: [
                                      Color(0xFFFF9933),
                                      Color(0xFFFF6600),
                                    ],
                                    begin: Alignment.topLeft,
                                    end: Alignment.bottomRight,
                                  ),
                                  borderRadius: BorderRadius.circular(5.w),
                                  boxShadow: [
                                    BoxShadow(
                                      color: const Color(0xFFFF6600)
                                          .withValues(alpha: 0.25),
                                      blurRadius: 3,
                                      offset: const Offset(0, 1),
                                    ),
                                  ],
                                ),
                                child: isItemLoading
                                    ? Center(
                                        child: SizedBox(
                                          width: 10.w,
                                          height: 10.w,
                                          child: const CircularProgressIndicator(
                                            strokeWidth: 2,
                                            color: Colors.white,
                                          ),
                                        ),
                                      )
                                    : Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.spaceBetween,
                                        children: [
                                          GestureDetector(
                                            behavior: HitTestBehavior.opaque,
                                            onTap: () async {
                                              if (cartItem != null) {
                                                setState(() => _loadingItemId = item.id);
                                                final int cartItemId = cartItem.id;
                                                final loc = await _getEffectiveCoordinates();
                                                if (!mounted) return;
                                                if (currentQty > 1) {
                                                  context.read<FoodCartBloc>().add(
                                                        UpdateCartEvent(
                                                          cartItemId: cartItemId,
                                                          quantity: currentQty - 1,
                                                          lat: loc['lat'] ?? 0.0,
                                                          lng: loc['lng'] ?? 0.0,
                                                        ),
                                                      );
                                                } else {
                                                  context.read<FoodCartBloc>().add(
                                                        RemoveCartItemEvent(cartItemId),
                                                      );
                                                }
                                              }
                                            },
                                            child: Padding(
                                              padding: EdgeInsets.symmetric(
                                                  horizontal: 5.w, vertical: 8.h),
                                              child: Icon(Icons.remove, color: Colors.white, size: 12.w),
                                            ),
                                          ),
                                          Text(
                                            '$currentQty',
                                            style: TextStyle(
                                              color: Colors.white,
                                              fontWeight: FontWeight.w900,
                                              fontSize: 10.sp,
                                            ),
                                          ),
                                          GestureDetector(
                                            behavior: HitTestBehavior.opaque,
                                            onTap: () async {
                                              if (cartItem != null) {
                                                setState(() => _loadingItemId = item.id);
                                                final int cartItemId = cartItem.id;
                                                final loc = await _getEffectiveCoordinates();
                                                if (!mounted) return;
                                                context.read<FoodCartBloc>().add(
                                                      UpdateCartEvent(
                                                        cartItemId: cartItemId,
                                                        quantity: currentQty + 1,
                                                        lat: loc['lat'] ?? 0.0,
                                                        lng: loc['lng'] ?? 0.0,
                                                      ),
                                                    );
                                              }
                                            },
                                            child: Padding(
                                              padding: EdgeInsets.symmetric(
                                                  horizontal: 5.w, vertical: 8.h),
                                              child: Icon(Icons.add, color: Colors.white, size: 12.w),
                                            ),
                                          ),
                                        ],
                                      ),
                              );
                            }

                            return GestureDetector(
                              onTap: () {
                                if (item.id == null) {
                                  _navigateToRestaurant(vendor);
                                  return;
                                }
                                if (item.isCustomize == true) {
                                  _openCustomizationSheet(vendor, item);
                                } else {
                                  // Non-customizable: add directly to cart
                                  _addItemToCart(vendor, item);
                                }
                              },
                              child: Container(
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(5.w),
                                  border: Border.all(
                                    color: const Color(0xFFFC8019),
                                    width: 1.1,
                                  ),
                                  boxShadow: [
                                    BoxShadow(
                                      color: const Color(0xFFFC8019)
                                          .withValues(alpha: 0.1),
                                      blurRadius: 3,
                                      offset: const Offset(0, 1),
                                    ),
                                  ],
                                ),
                                child: isItemLoading
                                    ? SizedBox(
                                        width: 54.w,
                                        height: 34.h,
                                        child: Center(
                                          child: SizedBox(
                                            width: 10.w,
                                            height: 10.w,
                                            child: const CircularProgressIndicator(
                                              strokeWidth: 2,
                                              color: Color(0xFFFC8019),
                                            ),
                                          ),
                                        ),
                                      )
                                    : (item.isCustomize == true)
                                        ? ClipRRect(
                                            borderRadius: BorderRadius.circular(5.w),
                                            child: SizedBox(
                                              width: 54.w,
                                              height: 34.h,
                                              child: Column(
                                                children: [
                                                  Expanded(
                                                    child: Center(
                                                      child: Text(
                                                        'ADD',
                                                        style: TextStyle(
                                                          color: const Color(0xFFFC8019),
                                                          fontSize: 9.5.sp,
                                                          fontWeight: FontWeight.w900,
                                                          height: 1.0,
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
                                                          color: const Color(0xFFFC8019),
                                                          fontSize: 6.5.sp,
                                                          fontWeight: FontWeight.w700,
                                                          height: 1.0,
                                                        ),
                                                      ),
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                          )
                                        : SizedBox(
                                            width: 54.w,
                                            height: 34.h,
                                            child: Center(
                                              child: Text(
                                                'ADD',
                                                style: TextStyle(
                                                  color: const Color(0xFFFC8019),
                                                  fontSize: 9.5.sp,
                                                  fontWeight: FontWeight.w900,
                                                ),
                                              ),
                                            ),
                                          ),
                              ),
                            );
                          },
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
