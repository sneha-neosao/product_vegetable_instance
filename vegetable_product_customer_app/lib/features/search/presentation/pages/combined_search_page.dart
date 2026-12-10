import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/storage/secure_storage.dart';
import '../../../../core/utils/distance_formatter.dart';
import '../../../../core/utils/location_service.dart';
import '../../../../core/utils/responsive_utils.dart';
import '../../../../core/utils/snackbar_utils.dart';
import '../../../../routes/app_route_path.dart';
import '../../../../widgets/custom_bottom_nav_bar.dart';
import '../../../../widgets/recent_searches_widget.dart';
import '../../../../widgets/shimmer_placeholder.dart';
import '../../../cart/bloc/cart_event.dart';
import '../../../cart/bloc/cart_state.dart';
import '../../../cart/bloc/food_cart_bloc.dart';
import 'package:vegetable_product_app/remote/models/cart_model/cart_model.dart';
import '../../../cart/presentation/widgets/cart_conflict_dialog.dart';
import '../../../restaurant_details/widget/customization_bottom_sheet.dart';
import '../../../food_category/bloc/food_search/food_search_bloc.dart';
import '../../../food_category/bloc/food_search/food_search_event.dart';
import '../../../food_category/bloc/food_search/food_search_state.dart';
import 'package:vegetable_product_app/remote/models/vendor_model/web_vendor_search_response_model.dart';
import '../../../food_category/widget/Vendor_Item_Details_Card.dart';
import '../../../food_category/widget/food_search_bar.dart';
import '../../../food_category/widget/veg_nonveg_filter.dart';
import '../../../grocery_category/widget/grocery_product_card.dart';
import '../../../mainCetegories/bloc/mainCategories_bloc.dart';
import '../../../mainCetegories/bloc/mainCategories_event.dart';
import '../../../mainCetegories/bloc/mainCategories_state.dart';
import 'package:vegetable_product_app/remote/models/category_model/mainCategory_model.dart';
import '../../bloc/search_bloc.dart';
import 'package:vegetable_product_app/config/injector_conf.dart';
import 'package:vegetable_product_app/core/utils/logger.dart';
import 'package:vegetable_product_app/remote/datasource/auth_remote_datasource.dart';
import 'package:vegetable_product_app/features/restaurant_details/domain/usecase/restaurant_details_usecases.dart';
import '../../bloc/search_event.dart';
import '../../bloc/search_state.dart';

class CombinedSearchPage extends StatefulWidget {
  final bool initialIsFood;

  const CombinedSearchPage({
    super.key,
    this.initialIsFood = false,
  });

  @override
  State<CombinedSearchPage> createState() => _CombinedSearchPageState();
}

class _CombinedSearchPageState extends State<CombinedSearchPage>
    with SingleTickerProviderStateMixin {
  final TextEditingController _searchController = TextEditingController();
  final FocusNode _focusNode = FocusNode();
  TabController? _tabController;
  Timer? _debounceTimer;
  int? _loadingItemId;

  List<String> _groceryRecentSearches = [];
  List<String> _foodRecentSearches = [];

  @override
  void initState() {
    super.initState();
    context.read<SearchBloc>().add(const SearchClearEvent());
    context.read<FoodSearchBloc>().add(const FoodSearchClearEvent());
    _loadRecentSearches();
    _ensureMainCategories();
  }

  void _ensureMainCategories() {
    final state = context.read<MainCategoriesBloc>().state;
    if (state is! MainCategoriesLoaded) {
      context.read<MainCategoriesBloc>().add(FetchMainCategories());
    }
  }

  Future<void> _loadRecentSearches() async {
    final gList = await SecureStorage.getRecentSearches(isFood: false);
    final fList = await SecureStorage.getRecentSearches(isFood: true);
    if (mounted) {
      setState(() {
        _groceryRecentSearches = gList;
        _foodRecentSearches = fList;
      });
    }
  }

  VoidCallback? _tabListener;
  bool _hasAppliedInitialTab = false;

  void _updateTabController(bool showTabs, {required bool hasFood, required bool hasGrocery}) {
    if (showTabs) {
      if (_tabController == null) {
        final initialIndex = (widget.initialIsFood && hasFood) ? 1 : 0;
        _tabController = TabController(
          length: 2,
          vsync: this,
          initialIndex: initialIndex,
        );
        _tabListener = () => _onTabChanged(hasFood, hasGrocery);
        _tabController!.addListener(_tabListener!);
        _hasAppliedInitialTab = true;
      } else if (!_hasAppliedInitialTab) {
        _hasAppliedInitialTab = true;
        final targetIndex = (widget.initialIsFood && hasFood) ? 1 : 0;
        if (_tabController!.index != targetIndex) {
          _tabController!.index = targetIndex;
        }
      }
    } else {
      _hasAppliedInitialTab = false;
      if (_tabController != null) {
        if (_tabListener != null) {
          _tabController!.removeListener(_tabListener!);
          _tabListener = null;
        }
        _tabController!.dispose();
        _tabController = null;
      }
    }
  }

  bool _isFoodCategory(Datum c) {
    final slug = c.slug.toLowerCase();
    final name = c.mainCategoryName.toLowerCase();
    return slug.contains('food') ||
        name.contains('food') ||
        slug.contains('restaurant') ||
        name.contains('restaurant') ||
        slug.contains('dine') ||
        name.contains('dine');
  }

  bool _isGroceryCategory(Datum c) {
    final slug = c.slug.toLowerCase();
    final name = c.mainCategoryName.toLowerCase();
    return slug.contains('veg') ||
        name.contains('veg') ||
        slug.contains('fruit') ||
        name.contains('fruit') ||
        slug.contains('grocery') ||
        name.contains('grocery') ||
        slug.contains('mart') ||
        name.contains('mart');
  }

  void _onTabChanged(bool hasFood, bool hasGrocery) {
    if (_tabController == null || _tabController!.indexIsChanging) return;
    setState(() {});
    _triggerSearchForCurrentTab(
      _searchController.text.trim(),
      hasFood: hasFood,
      hasGrocery: hasGrocery,
    );
  }

  void _triggerSearchForCurrentTab(
    String query, {
    required bool hasFood,
    required bool hasGrocery,
  }) {
    final loc = locationService.locationNotifier.value;

    final bool isFood = (hasFood && hasGrocery && _tabController != null)
        ? (_tabController!.index == 1)
        : hasFood;

    if (isFood) {
      if (query.isNotEmpty) {
        context.read<FoodSearchBloc>().add(
              FoodSearchQueryChangedEvent(
                query: query,
                lat: loc?.lat,
                lng: loc?.lng,
              ),
            );
      } else {
        context.read<FoodSearchBloc>().add(const FoodSearchClearEvent());
      }
    } else {
      if (query.isNotEmpty) {
        context.read<SearchBloc>().add(
              SearchQueryChangedEvent(
                query: query,
                lat: loc?.lat,
                lng: loc?.lng,
              ),
            );
      } else {
        context.read<SearchBloc>().add(const SearchClearEvent());
      }
    }
  }

  Future<void> _saveRecentSearchForCurrentTab(
    String query, {
    required bool hasFood,
    required bool hasGrocery,
  }) async {
    final trimmed = query.trim();
    if (trimmed.isEmpty) return;
    final bool isFood = (hasFood && hasGrocery && _tabController != null)
        ? (_tabController!.index == 1)
        : hasFood;
    await SecureStorage.saveRecentSearch(trimmed, isFood: isFood);
    await _loadRecentSearches();
  }

  void _onSearchChanged(
    String val, {
    required bool hasFood,
    required bool hasGrocery,
  }) {
    setState(() {});
    _debounceTimer?.cancel();
    final query = val.trim();

    _debounceTimer = Timer(const Duration(milliseconds: 300), () {
      if (!mounted) return;
      if (query.isNotEmpty) {
        _saveRecentSearchForCurrentTab(
          query,
          hasFood: hasFood,
          hasGrocery: hasGrocery,
        );
      }
      _triggerSearchForCurrentTab(
        query,
        hasFood: hasFood,
        hasGrocery: hasGrocery,
      );
    });
  }

  void _onClear() {
    _debounceTimer?.cancel();
    _searchController.clear();
    setState(() {});
    context.read<SearchBloc>().add(const SearchClearEvent());
    context.read<FoodSearchBloc>().add(const FoodSearchClearEvent());
    _loadRecentSearches();
  }

  void _handleBackNavigation() {
    context.read<SearchBloc>().add(const SearchClearEvent());
    context.read<FoodSearchBloc>().add(const FoodSearchClearEvent());
    if (context.canPop()) {
      context.pop();
    } else if (Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
    } else {
      context.go(AppRoutePath.home);
    }
  }

  @override
  void dispose() {
    _debounceTimer?.cancel();
    _searchController.dispose();
    _focusNode.dispose();
    if (_tabController != null) {
      if (_tabListener != null) {
        _tabController!.removeListener(_tabListener!);
      }
      _tabController!.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        _handleBackNavigation();
      },
      child: BlocBuilder<MainCategoriesBloc, MainCategoriesState>(
        builder: (context, mainCatState) {
          bool hasFood = true;
          bool hasGrocery = false;
          String groceryTabName = "Grocery & Vegetables";
          String foodTabName = "Food & Restaurants";

          if (mainCatState is MainCategoriesLoaded) {
            final categories = (mainCatState.data.data ?? [])
                .where((c) => c.isActive)
                .toList();

            if (categories.isNotEmpty) {
              final foodCount = categories.where(_isFoodCategory).length;
              final groceryCount = categories.where(_isGroceryCategory).length;

              if (foodCount > 0 || groceryCount > 0) {
                hasFood = foodCount > 0;
                hasGrocery = groceryCount > 0;
              } else {
                if (categories.length == 1) {
                  hasFood = true;
                  hasGrocery = false;
                } else {
                  hasFood = true;
                  hasGrocery = true;
                }
              }

              for (final c in categories) {
                if (_isGroceryCategory(c) && c.mainCategoryName.trim().isNotEmpty) {
                  groceryTabName = c.mainCategoryName.trim();
                  break;
                }
              }

              for (final c in categories) {
                if (_isFoodCategory(c) && c.mainCategoryName.trim().isNotEmpty) {
                  foodTabName = c.mainCategoryName.trim();
                  break;
                }
              }
            }
          }

          final bool showTabs = hasFood && hasGrocery;
          _updateTabController(showTabs, hasFood: hasFood, hasGrocery: hasGrocery);

          String hintText = 'Search vegetables, groceries, food...';
          String titleText = 'Search';
          if (!showTabs) {
            if (hasFood) {
              hintText = 'Search restaurants, dishes...';
              titleText = 'Search $foodTabName';
            } else {
              hintText = 'Search vegetables, groceries & products';
              titleText = 'Search $groceryTabName';
            }
          } else {
            if (_tabController != null && _tabController!.index == 1) {
              hintText = 'Search restaurants, dishes...';
            } else {
              hintText = 'Search vegetables, groceries & products';
            }
          }

          return Scaffold(
            resizeToAvoidBottomInset: false,
            backgroundColor: Colors.white,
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
                titleText,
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
            body: Column(
              children: [
                // ── Search Field Bar ──────────────────────────────────────────
                Container(
                  color: Colors.white,
                  child: FoodSearchBar(
                    controller: _searchController,
                    focusNode: _focusNode,
                    autofocus: true,
                    hintText: hintText,
                    onTap: _loadRecentSearches,
                    onChanged: (val) => _onSearchChanged(
                      val,
                      hasFood: hasFood,
                      hasGrocery: hasGrocery,
                    ),
                    onSubmitted: (val) {
                      _debounceTimer?.cancel();
                      final query = val.trim();
                      if (query.isNotEmpty) {
                        _saveRecentSearchForCurrentTab(
                          query,
                          hasFood: hasFood,
                          hasGrocery: hasGrocery,
                        );
                      }
                      _triggerSearchForCurrentTab(
                        query,
                        hasFood: hasFood,
                        hasGrocery: hasGrocery,
                      );
                    },
                    onClear: _onClear,
                  ),
                ),

                // ── Case 1: TabBar when both food & grocery exist ─────────────
                if (showTabs && _tabController != null)
                  Container(
                    width: double.infinity,
                    color: Colors.white,
                    child: TabBar(
                      controller: _tabController,
                      dividerColor: Colors.transparent,
                      isScrollable: true,
                      tabAlignment: TabAlignment.start,
                      padding: EdgeInsets.symmetric(horizontal: 12.w),
                      indicatorSize: TabBarIndicatorSize.label,
                      indicator: UnderlineTabIndicator(
                        borderSide: BorderSide(
                          width: 3.5.h,
                          color: const Color(0xFFFC8019),
                        ),
                        borderRadius: BorderRadius.circular(2.h),
                      ),
                      labelColor: const Color(0xFFFC8019),
                      unselectedLabelColor: const Color(0xFF64748B),
                      labelStyle: TextStyle(
                        fontSize: 15.sp,
                        fontWeight: FontWeight.w800,
                      ),
                      unselectedLabelStyle: TextStyle(
                        fontSize: 15.sp,
                        fontWeight: FontWeight.w500,
                      ),
                      tabs: [
                        Tab(text: groceryTabName),
                        Tab(text: foodTabName),
                      ],
                    ),
                  ),

                // ── Main Search Body ──────────────────────────────────────────
                Expanded(
                  child: showTabs && _tabController != null
                      ? TabBarView(
                          controller: _tabController,
                          children: [
                            _GrocerySearchView(
                              searchController: _searchController,
                              recentSearches: _groceryRecentSearches,
                              onSelectRecent: (item) {
                                _searchController.text = item;
                                _searchController.selection =
                                    TextSelection.fromPosition(
                                  TextPosition(offset: item.length),
                                );
                                _onSearchChanged(
                                  item,
                                  hasFood: hasFood,
                                  hasGrocery: hasGrocery,
                                );
                              },
                              onLoadRecent: _loadRecentSearches,
                            ),
                            _FoodSearchView(
                              searchController: _searchController,
                              recentSearches: _foodRecentSearches,
                              onSelectRecent: (item) {
                                _searchController.text = item;
                                _searchController.selection =
                                    TextSelection.fromPosition(
                                  TextPosition(offset: item.length),
                                );
                                _onSearchChanged(
                                  item,
                                  hasFood: hasFood,
                                  hasGrocery: hasGrocery,
                                );
                              },
                              onLoadRecent: _loadRecentSearches,
                            ),
                          ],
                        )
                      : (hasFood
                          ? _FoodSearchView(
                              searchController: _searchController,
                              recentSearches: _foodRecentSearches,
                              onSelectRecent: (item) {
                                _searchController.text = item;
                                _searchController.selection =
                                    TextSelection.fromPosition(
                                  TextPosition(offset: item.length),
                                );
                                _onSearchChanged(
                                  item,
                                  hasFood: hasFood,
                                  hasGrocery: hasGrocery,
                                );
                              },
                              onLoadRecent: _loadRecentSearches,
                            )
                          : _GrocerySearchView(
                              searchController: _searchController,
                              recentSearches: _groceryRecentSearches,
                              onSelectRecent: (item) {
                                _searchController.text = item;
                                _searchController.selection =
                                    TextSelection.fromPosition(
                                  TextPosition(offset: item.length),
                                );
                                _onSearchChanged(
                                  item,
                                  hasFood: hasFood,
                                  hasGrocery: hasGrocery,
                                );
                              },
                              onLoadRecent: _loadRecentSearches,
                            )),
                ),
              ],
            ),
            bottomNavigationBar: const CustomBottomNavBar(currentIndex: 1),
          );
        },
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// GROCERY SEARCH VIEW WIDGET
// ─────────────────────────────────────────────────────────────────────────────
class _GrocerySearchView extends StatefulWidget {
  final TextEditingController searchController;
  final List<String> recentSearches;
  final ValueChanged<String> onSelectRecent;
  final VoidCallback onLoadRecent;

  const _GrocerySearchView({
    required this.searchController,
    required this.recentSearches,
    required this.onSelectRecent,
    required this.onLoadRecent,
  });

  @override
  State<_GrocerySearchView> createState() => _GrocerySearchViewState();
}

class _GrocerySearchViewState extends State<_GrocerySearchView> {
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
  }

  void _onScroll() {
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 200) {
      final loc = locationService.locationNotifier.value;
      context.read<SearchBloc>().add(
            SearchLoadMoreEvent(lat: loc?.lat, lng: loc?.lng),
          );
    }
  }

  Future<void> _saveRecent(String query) async {
    final trimmed = query.trim();
    if (trimmed.isEmpty) return;
    await SecureStorage.saveRecentSearch(trimmed, isFood: false);
    widget.onLoadRecent();
  }

  Future<void> _clearAllRecent() async {
    await SecureStorage.clearRecentSearches(isFood: false);
    widget.onLoadRecent();
  }

  Future<void> _deleteRecentItem(String item) async {
    await SecureStorage.removeRecentSearch(item, isFood: false);
    widget.onLoadRecent();
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<SearchBloc, SearchState>(
      builder: (context, state) {
        final query = widget.searchController.text.trim();

        if (state is SearchLoading) {
          return _buildShimmerGrid();
        } else if (state is SearchError) {
          return _buildErrorState(state.message);
        } else if (state is SearchLoaded) {
          if (state.products.isEmpty) {
            return _buildEmptyState(state.query);
          }
          return _buildProductsGrid(state);
        }

        if (query.isEmpty && widget.recentSearches.isNotEmpty) {
          return SingleChildScrollView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            child: RecentSearchesWidget(
              recentSearches: widget.recentSearches,
              onSelect: (item) {
                _saveRecent(item);
                widget.onSelectRecent(item);
              },
              onClearAll: _clearAllRecent,
              onDeleteItem: _deleteRecentItem,
              primaryColor: const Color(0xFFFC8019),
            ),
          );
        }

        return _buildInitialPrompt();
      },
    );
  }

  Widget _buildProductsGrid(SearchLoaded state) {
    final products = state.products;
    final totalCount = products.length + (state.isPaginating ? 2 : 0);

    return GridView.builder(
      controller: _scrollController,
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      padding: EdgeInsets.fromLTRB(16.w, 6.h, 16.w, 80.h),
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        childAspectRatio: 0.74,
        crossAxisSpacing: 12.w,
        mainAxisSpacing: 10.h,
      ),
      itemCount: totalCount,
      itemBuilder: (context, index) {
        if (index >= products.length) {
          return const _GroceryCardShimmer();
        }
        final product = products[index];
        final imagesList = (product.images != null && product.images!.isNotEmpty)
            ? product.images!
                .map((img) => img.productImage ?? '')
                .where((s) => s.isNotEmpty)
                .toList()
            : (product.productImage != null && product.productImage!.isNotEmpty
                ? [product.productImage!]
                : <String>[]);

        return Listener(
          onPointerDown: (_) {
            final query = widget.searchController.text.trim();
            if (query.isNotEmpty) {
              _saveRecent(query);
            }
          },
          child: GroceryProductCard(
            isCompact: true,
            key: ValueKey(product.id),
            productId: product.id,
            image: product.productImage ?? '',
            images: imagesList,
            title: product.productName ?? 'Product',
            rating: product.rating?.avgRating ?? 0.0,
            totalReviews: product.rating?.totalReviews ?? 0,
            views: product.productViews ?? 0,
            price: product.variants?.firstOrNull?.sellingPrice ?? 0.0,
            originalPrice: product.variants?.firstOrNull?.actualPrice ?? 0.0,
            slug: product.slug ?? '',
            variantId: product.variants?.firstOrNull?.id,
            cartQuantity: product.variants?.firstOrNull?.cartQuantity ?? 0,
            variants: product.variants ?? [],
            isWishlisted: product.isWishlisted ?? false,
            isDeliverable: product.isDeliverable,
            productCartQuantity: product.cartQuantity ?? 0,
            tags: product.tags ?? [],
          ),
        );
      },
    );
  }

  Widget _buildShimmerGrid() {
    return GridView.builder(
      padding: EdgeInsets.fromLTRB(16.w, 6.h, 16.w, 80.h),
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        childAspectRatio: 0.74,
        crossAxisSpacing: 12.w,
        mainAxisSpacing: 10.h,
      ),
      itemCount: 6,
      itemBuilder: (context, index) {
        return const _GroceryCardShimmer();
      },
    );
  }

  Widget _buildInitialPrompt() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.search_rounded,
            size: 64.w,
            color: Colors.grey.shade300,
          ),
          SizedBox(height: 12.h),
          Text(
            'Search for grocery products & vegetables',
            style: TextStyle(
              fontSize: 15.sp,
              color: Colors.grey.shade500,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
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
              size: 64.w,
              color: Colors.grey.shade300,
            ),
            SizedBox(height: 16.h),
            Text(
              "No results found",
              style: TextStyle(
                fontSize: 16.sp,
                fontWeight: FontWeight.bold,
                color: Colors.black87,
              ),
            ),
            SizedBox(height: 8.h),
            Text(
              "We couldn't find anything matching '$query'.\nTry checking the spelling or searching for different keywords.",
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13.sp,
                color: Colors.grey.shade500,
                height: 1.3,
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
              size: 48.w,
              color: Colors.red.shade300,
            ),
            SizedBox(height: 12.h),
            Text(
              message,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 14.sp,
                color: Colors.grey.shade600,
              ),
            ),
            SizedBox(height: 16.h),
            ElevatedButton(
              onPressed: () {
                final loc = locationService.locationNotifier.value;
                final query = widget.searchController.text.trim();
                if (query.isNotEmpty) {
                  context.read<SearchBloc>().add(
                        SearchQueryChangedEvent(
                          query: query,
                          lat: loc?.lat,
                          lng: loc?.lng,
                        ),
                      );
                }
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFFC8019),
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8.w),
                ),
              ),
              child: const Text('Retry'),
            ),
          ],
        ),
      ),
    );
  }
}

class _GroceryCardShimmer extends StatelessWidget {
  const _GroceryCardShimmer();

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16.w),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16.w),
                border: Border.all(color: const Color(0xFFE2E8F0), width: 1),
              ),
              child: Column(
                children: [
                  Expanded(
                    child: Stack(
                      children: [
                        Positioned.fill(
                          child: ClipRRect(
                            borderRadius: BorderRadius.vertical(
                              top: Radius.circular(15.w),
                            ),
                            child: ShimmerPlaceholder.rounded(
                              height: double.infinity,
                              borderRadius: 0,
                            ),
                          ),
                        ),
                        Positioned(
                          top: 6.h,
                          right: 6.w,
                          child: ShimmerPlaceholder.circular(
                            width: 24.w,
                            height: 24.w,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    height: 38.h,
                    padding: EdgeInsets.symmetric(horizontal: 6.w, vertical: 4.h),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF0F5FA),
                      borderRadius: BorderRadius.vertical(
                        bottom: Radius.circular(15.w),
                      ),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        ShimmerPlaceholder.rounded(
                          width: 38.w,
                          height: 12.h,
                          borderRadius: 3.w,
                        ),
                        ShimmerPlaceholder.rounded(
                          width: 52.w,
                          height: 28.h,
                          borderRadius: 8.w,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(4.w, 6.h, 4.w, 4.h),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    ShimmerPlaceholder.rounded(
                      width: 44.w,
                      height: 15.h,
                      borderRadius: 3.w,
                    ),
                    SizedBox(width: 6.w),
                    ShimmerPlaceholder.rounded(
                      width: 30.w,
                      height: 12.h,
                      borderRadius: 3.w,
                    ),
                  ],
                ),
                SizedBox(height: 5.h),
                ShimmerPlaceholder.rounded(
                  width: double.infinity,
                  height: 12.h,
                  borderRadius: 3.w,
                ),
                SizedBox(height: 4.h),
                ShimmerPlaceholder.rounded(
                  width: 80.w,
                  height: 12.h,
                  borderRadius: 3.w,
                ),
                SizedBox(height: 6.h),
                Row(
                  children: [
                    ShimmerPlaceholder.rounded(
                      width: 45.w,
                      height: 11.h,
                      borderRadius: 3.w,
                    ),
                    SizedBox(width: 8.w),
                    ShimmerPlaceholder.rounded(
                      width: 35.w,
                      height: 11.h,
                      borderRadius: 3.w,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// FOOD SEARCH VIEW WIDGET
// ─────────────────────────────────────────────────────────────────────────────
class _FoodSearchView extends StatefulWidget {
  final TextEditingController searchController;
  final List<String> recentSearches;
  final ValueChanged<String> onSelectRecent;
  final VoidCallback onLoadRecent;

  const _FoodSearchView({
    required this.searchController,
    required this.recentSearches,
    required this.onSelectRecent,
    required this.onLoadRecent,
  });

  @override
  State<_FoodSearchView> createState() => _FoodSearchViewState();
}

class _FoodSearchViewState extends State<_FoodSearchView> {
  final ScrollController _scrollController = ScrollController();
  int? _loadingItemId;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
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

  Future<void> _saveRecent(String query) async {
    final trimmed = query.trim();
    if (trimmed.isEmpty) return;
    await SecureStorage.saveRecentSearch(trimmed, isFood: true);
    widget.onLoadRecent();
  }

  Future<void> _clearAllRecent() async {
    await SecureStorage.clearRecentSearches(isFood: true);
    widget.onLoadRecent();
  }

  Future<void> _deleteRecentItem(String item) async {
    await SecureStorage.removeRecentSearch(item, isFood: true);
    widget.onLoadRecent();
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

  Future<void> _addItemToCart(WebVendorData vendor, WebVendorItem item) async {
    if (item.id == null) return;
    final currentQuery = widget.searchController.text.trim();
    if (currentQuery.isNotEmpty) {
      _saveRecent(currentQuery);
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
    final currentQuery = widget.searchController.text.trim();
    if (currentQuery.isNotEmpty) {
      _saveRecent(currentQuery);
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

  void _navigateToRestaurant(WebVendorData vendor) {
    if (!vendor.isServiceable) {
      SnackbarUtils.showSuccessSnackbar(
        context,
        "restaurant is unavailable",
      );
      return;
    }
    final currentQuery = widget.searchController.text.trim();
    if (currentQuery.isNotEmpty) {
      _saveRecent(currentQuery);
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

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<FoodCartBloc, CartState>(
      listener: (context, state) {
        if (state is CartLoaded ||
            state is CartActionSuccess ||
            state is CartError ||
            state is CartConflictError) {
          if (mounted && _loadingItemId != null) {
            setState(() {
              _loadingItemId = null;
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
      child: BlocBuilder<FoodSearchBloc, FoodSearchState>(
        builder: (context, state) {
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

          if (widget.recentSearches.isNotEmpty) {
            return SingleChildScrollView(
              keyboardDismissBehavior:
                  ScrollViewKeyboardDismissBehavior.onDrag,
              child: RecentSearchesWidget(
                recentSearches: widget.recentSearches,
                onSelect: (item) {
                  _saveRecent(item);
                  widget.onSelectRecent(item);
                },
                onClearAll: _clearAllRecent,
                onDeleteItem: _deleteRecentItem,
                primaryColor: const Color(0xFFFC8019),
              ),
            );
          }
          return _buildInitialPrompt();
        },
      ),
    );
  }
  Widget _buildShimmerLoading() {
    return ListView.builder(
      padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 10.h),
      itemCount: 2,
      physics: const NeverScrollableScrollPhysics(),
      itemBuilder: (context, _) => const _FoodRestaurantCardShimmer(),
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
                final query = widget.searchController.text.trim();
                if (query.isNotEmpty) {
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
                backgroundColor: const Color(0xFFFC8019),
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
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      padding: EdgeInsets.fromLTRB(14.w, 10.h, 14.w, 90.h),
      itemCount: vendors.length + (state.isPaginating ? 1 : 0),
      itemBuilder: (context, index) {
        if (index == vendors.length) {
          return Padding(
            padding: EdgeInsets.symmetric(vertical: 16.h),
            child: const Center(
              child: CircularProgressIndicator(
                strokeWidth: 2.5,
                color: Color(0xFFFC8019),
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
    final double rating = vendor.rating ?? vendor.avgRating ?? 0.0;
    final int? reviewCount = vendor.totalRatingsCount ?? vendor.totalReviews;
    final int? totalProductsCount = vendor.totalProductsCount;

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
          GestureDetector(
            onTap: () => _navigateToRestaurant(vendor),
            behavior: HitTestBehavior.opaque,
            child: Padding(
              padding: EdgeInsets.all(12.w),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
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
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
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
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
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
              height: 175.h,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                padding: EdgeInsets.symmetric(horizontal: 10.w),
                itemCount: matchingItems.length,
                itemBuilder: (context, itemIdx) {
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

  Widget _buildItemCard(
    WebVendorData vendor,
    WebVendorItem item,
    bool isDeliverable,
  ) {
    final String prepTime = item.preparationTime != null
        ? '${item.preparationTime} mins'
        : (item.totalDeliveryTime != null
            ? '${item.totalDeliveryTime} mins'
            : ((vendor.deliveryTime != null && vendor.deliveryTime!.isNotEmpty)
                ? vendor.deliveryTime!
                : '25 mins'));

    final double price = item.salePrice ?? 0.0;
    final String foodType = item.cuisineType ?? vendor.foodType ?? 'both';

    return Container(
      width: 152.w,
      margin: EdgeInsets.symmetric(horizontal: 4.w, vertical: 2.h),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12.w),
        border: Border.all(color: Colors.grey.shade300, width: 0.9),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 6,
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
              fallbackRating:
                  item.avgRating ?? vendor.avgRating ?? vendor.rating,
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
            ClipRRect(
              borderRadius:
                  BorderRadius.vertical(top: Radius.circular(12.w)),
              child: Container(
                height: 72.h,
                width: double.infinity,
                color: Colors.grey.shade100,
                child: item.primaryImage != null &&
                        item.primaryImage!.isNotEmpty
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
            ),
            Expanded(
              child: Padding(
                padding: EdgeInsets.all(6.w),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        FoodTypeIcon(
                          foodType: foodType,
                        ),
                        SizedBox(width: 4.w),
                        Icon(
                          Icons.access_time_rounded,
                          size: 10.w,
                          color: Colors.grey.shade700,
                        ),
                        SizedBox(width: 2.w),
                        Expanded(
                          child: Text(
                            prepTime,
                            style: TextStyle(
                              fontSize: 10.sp,
                              fontWeight: FontWeight.w600,
                              color: Colors.grey.shade800,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: 3.h),
                    Text(
                      item.itemName ?? 'Dish',
                      style: TextStyle(
                        fontSize: 11.5.sp,
                        fontWeight: FontWeight.bold,
                        color: Colors.black87,
                        height: 1.15,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const Spacer(),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Text(
                          '₹${price.toInt()}',
                          style: TextStyle(
                            fontSize: 13.5.sp,
                            fontWeight: FontWeight.w900,
                            color: Colors.black,
                          ),
                        ),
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
                          BlocBuilder<FoodCartBloc, CartState>(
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
                              cartData ??=
                                  context.read<FoodCartBloc>().cachedCart;

                              CartItem? cartItem;
                              if (cartData?.items != null && item.id != null) {
                                for (final ci in cartData!.items!) {
                                  if (ci.productVariantId == item.id ||
                                      ci.vendorItemId == item.id.toString() ||
                                      ci.vendorItem?.id == item.id ||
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
                                    borderRadius: BorderRadius.circular(6.w),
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
                                            width: 12.w,
                                            height: 12.w,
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
                                                  final bloc = context.read<FoodCartBloc>();
                                                  final loc =
                                                      await _getEffectiveCoordinates();
                                                  if (!mounted) return;
                                                  if (currentQty > 1) {
                                                    bloc.add(
                                                      UpdateCartEvent(
                                                        cartItemId: cartItemId,
                                                        quantity: currentQty - 1,
                                                        lat: loc['lat'] ?? 0.0,
                                                        lng: loc['lng'] ?? 0.0,
                                                      ),
                                                    );
                                                  } else {
                                                    bloc.add(
                                                      RemoveCartItemEvent(
                                                          cartItemId),
                                                    );
                                                  }
                                                }
                                              },
                                              child: Padding(
                                                padding: EdgeInsets.symmetric(
                                                    horizontal: 5.w,
                                                    vertical: 8.h),
                                                child: Icon(Icons.remove,
                                                    color: Colors.white, size: 12.w),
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
                                                  final loc =
                                                      await _getEffectiveCoordinates();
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
                                                    horizontal: 5.w,
                                                    vertical: 8.h),
                                                child: Icon(Icons.add,
                                                    color: Colors.white, size: 12.w),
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
                                    _addItemToCart(vendor, item);
                                  }
                                },
                                child: Container(
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    borderRadius: BorderRadius.circular(6.w),
                                    border: Border.all(
                                      color: const Color(0xFFFC8019),
                                      width: 1.1,
                                    ),
                                  ),
                                  child: isItemLoading
                                      ? SizedBox(
                                          width: 54.w,
                                          height: 34.h,
                                          child: Center(
                                            child: SizedBox(
                                              width: 12.w,
                                              height: 12.w,
                                              child: const CircularProgressIndicator(
                                                strokeWidth: 2,
                                                color: Color(0xFFFC8019),
                                              ),
                                            ),
                                          ),
                                        )
                                      : ((item.isCustomize == true)
                                          ? ClipRRect(
                                              borderRadius: BorderRadius.circular(6.w),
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
                                                            fontSize: 10.sp,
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
                                                            fontSize: 7.sp,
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
                                                    fontSize: 10.5.sp,
                                                    fontWeight: FontWeight.w900,
                                                    color: const Color(0xFFFC8019),
                                                  ),
                                                ),
                                              ),
                                            )),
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

class _FoodRestaurantCardShimmer extends StatelessWidget {
  const _FoodRestaurantCardShimmer();

  @override
  Widget build(BuildContext context) {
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
          Padding(
            padding: EdgeInsets.all(12.w),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ShimmerPlaceholder.rounded(
                  width: 95.w,
                  height: 95.w,
                  borderRadius: 10.w,
                ),
                SizedBox(width: 12.w),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      ShimmerPlaceholder.rounded(
                        width: double.infinity,
                        height: 15.h,
                        borderRadius: 4.w,
                      ),
                      SizedBox(height: 6.h),
                      ShimmerPlaceholder.rounded(
                        width: 48.w,
                        height: 16.h,
                        borderRadius: 4.w,
                      ),
                      SizedBox(height: 6.h),
                      ShimmerPlaceholder.rounded(
                        width: 110.w,
                        height: 12.h,
                        borderRadius: 4.w,
                      ),
                      SizedBox(height: 5.h),
                      ShimmerPlaceholder.rounded(
                        width: 90.w,
                        height: 11.h,
                        borderRadius: 4.w,
                      ),
                      SizedBox(height: 8.h),
                      Row(
                        children: [
                          ShimmerPlaceholder.rounded(
                            width: 55.w,
                            height: 18.h,
                            borderRadius: 6.w,
                          ),
                          SizedBox(width: 6.w),
                          ShimmerPlaceholder.rounded(
                            width: 65.w,
                            height: 18.h,
                            borderRadius: 6.w,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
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
                ShimmerPlaceholder.rounded(
                  width: 130.w,
                  height: 12.h,
                  borderRadius: 3.w,
                ),
                const Spacer(),
                ShimmerPlaceholder.rounded(
                  width: 42.w,
                  height: 12.h,
                  borderRadius: 3.w,
                ),
              ],
            ),
          ),
          SizedBox(height: 8.h),
          SizedBox(
            height: 175.h,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              padding: EdgeInsets.symmetric(horizontal: 10.w),
              itemCount: 3,
              physics: const NeverScrollableScrollPhysics(),
              itemBuilder: (context, _) => Container(
                width: 152.w,
                margin: EdgeInsets.symmetric(horizontal: 4.w, vertical: 2.h),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12.w),
                  border: Border.all(color: Colors.grey.shade300, width: 0.9),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.vertical(
                        top: Radius.circular(12.w),
                      ),
                      child: ShimmerPlaceholder.rounded(
                        width: double.infinity,
                        height: 72.h,
                        borderRadius: 0,
                      ),
                    ),
                    Padding(
                      padding: EdgeInsets.all(8.w),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              ShimmerPlaceholder.rounded(
                                width: 12.w,
                                height: 12.w,
                                borderRadius: 2.w,
                              ),
                              SizedBox(width: 4.w),
                              ShimmerPlaceholder.rounded(
                                width: 50.w,
                                height: 11.h,
                                borderRadius: 3.w,
                              ),
                            ],
                          ),
                          SizedBox(height: 6.h),
                          ShimmerPlaceholder.rounded(
                            width: double.infinity,
                            height: 12.h,
                            borderRadius: 3.w,
                          ),
                          SizedBox(height: 10.h),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              ShimmerPlaceholder.rounded(
                                width: 40.w,
                                height: 15.h,
                                borderRadius: 3.w,
                              ),
                              ShimmerPlaceholder.rounded(
                                width: 45.w,
                                height: 24.h,
                                borderRadius: 6.w,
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
}
