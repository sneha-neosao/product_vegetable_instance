import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/utils/location_service.dart';
import '../../../../core/utils/responsive_utils.dart';
import '../../../../routes/app_route_path.dart';
import '../../../../widgets/custom_bottom_nav_bar.dart';
import '../../../../widgets/shimmer_placeholder.dart';
import '../../../grocery_category/widget/grocery_product_card.dart';
import '../../../../core/storage/secure_storage.dart';
import '../../../../widgets/recent_searches_widget.dart';
import '../../bloc/search_bloc.dart';
import '../../bloc/search_event.dart';
import '../../bloc/search_state.dart';

class SearchPage extends StatefulWidget {
  const SearchPage({super.key});

  @override
  State<SearchPage> createState() => _SearchPageState();
}

class _SearchPageState extends State<SearchPage> {
  final TextEditingController _searchController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final FocusNode _focusNode = FocusNode();
  List<String> _recentSearches = [];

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
  }

  Future<void> _loadRecentSearches() async {
    final list = await SecureStorage.getRecentSearches(isFood: false);
    if (mounted) {
      setState(() {
        _recentSearches = list;
      });
    }
  }

  Future<void> _saveRecentSearch(String query) async {
    final trimmed = query.trim();
    if (trimmed.isEmpty) return;
    await SecureStorage.saveRecentSearch(trimmed, isFood: false);
    await _loadRecentSearches();
  }

  Future<void> _clearAllRecentSearches() async {
    await SecureStorage.clearRecentSearches(isFood: false);
    if (mounted) {
      setState(() {
        _recentSearches = [];
      });
    }
  }

  Future<void> _deleteRecentSearchItem(String item) async {
    await SecureStorage.removeRecentSearch(item, isFood: false);
    if (mounted) {
      setState(() {
        _recentSearches.remove(item);
      });
    }
  }

  void _onSelectRecentSearch(String item) {
    _searchController.text = item;
    _searchController.selection = TextSelection.fromPosition(
      TextPosition(offset: item.length),
    );
    _saveRecentSearch(item);
    _onSearchChanged(item);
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

  void _onSearchChanged(String val) {
    setState(() {});
    final trimmed = val.trim();
    if (trimmed.isNotEmpty) {
      final loc = locationService.locationNotifier.value;
      context.read<SearchBloc>().add(
            SearchQueryChangedEvent(
              query: trimmed,
              lat: loc?.lat,
              lng: loc?.lng,
            ),
          );
    } else {
      context.read<SearchBloc>().add(const SearchClearEvent());
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    _scrollController.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        if (Navigator.of(context).canPop()) {
          context.pop();
        } else {
          context.go(AppRoutePath.home);
        }
      },
      child: Scaffold(
        backgroundColor: Colors.white,
        appBar: AppBar(
          backgroundColor: Colors.white,
          title: Text(
            'Search',
            style: TextStyle(
              color: Colors.black,
              fontWeight: FontWeight.bold,
              fontSize: 18.sp,
            ),
          ),
          centerTitle: true,
          elevation: 0,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_ios_new, color: Colors.black),
            onPressed: () {
              if (Navigator.of(context).canPop()) {
                context.pop();
              } else {
                context.go(AppRoutePath.home);
              }
            },
          ),
        ),
        body: Column(
          children: [
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 8.h),
              child: Container(
                height: 48.h,
                decoration: BoxDecoration(
                  color: Colors.grey.shade50,
                  borderRadius: BorderRadius.circular(12.w),
                  border: Border.all(
                    color: Colors.grey.shade300,
                    width: 1.w,
                  ),
                ),
                child: TextField(
                  controller: _searchController,
                  focusNode: _focusNode,
                  autofocus: true,
                  textInputAction: TextInputAction.search,
                  onTap: () {
                    _loadRecentSearches();
                  },
                  onChanged: _onSearchChanged,
                  onSubmitted: (val) {
                    final trimmed = val.trim();
                    if (trimmed.isNotEmpty) {
                      _saveRecentSearch(trimmed);
                    }
                  },
                  decoration: InputDecoration(
                    hintText: 'Search vegetables, groceries & products',
                    hintStyle: TextStyle(
                      color: Colors.grey.shade500,
                      fontSize: 14.sp,
                    ),
                    prefixIcon: Icon(
                      Icons.search,
                      color: Colors.grey.shade500,
                      size: 20.w,
                    ),
                    suffixIcon: _searchController.text.isNotEmpty
                        ? GestureDetector(
                            onTap: () {
                              _searchController.clear();
                              _onSearchChanged('');
                              _loadRecentSearches();
                            },
                            child: Icon(
                              Icons.clear,
                              color: Colors.grey.shade500,
                              size: 18.w,
                            ),
                          )
                        : null,
                    border: InputBorder.none,
                    contentPadding: EdgeInsets.symmetric(
                      horizontal: 12.w,
                      vertical: 12.h,
                    ),
                  ),
                ),
              ),
            ),
            Expanded(
              child: BlocBuilder<SearchBloc, SearchState>(
                builder: (context, state) {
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
                  if (_searchController.text.trim().isEmpty &&
                      _recentSearches.isNotEmpty) {
                    return SingleChildScrollView(
                      keyboardDismissBehavior:
                          ScrollViewKeyboardDismissBehavior.onDrag,
                      child: RecentSearchesWidget(
                        recentSearches: _recentSearches,
                        onSelect: _onSelectRecentSearch,
                        onClearAll: _clearAllRecentSearches,
                        onDeleteItem: _deleteRecentSearchItem,
                        primaryColor: const Color(0xFF03B875),
                      ),
                    );
                  }
                  return _buildInitialPrompt();
                },
              ),
            ),
          ],
        ),
        bottomNavigationBar: const CustomBottomNavBar(currentIndex: 1),
      ),
    );
  }

  Widget _buildProductsGrid(SearchLoaded state) {
    final products = state.products;
    final totalCount = products.length + (state.isPaginating ? 2 : 0);

    return GridView.builder(
      controller: _scrollController,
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
          return ShimmerPlaceholder.rounded(
            height: 200.h,
            borderRadius: 12.w,
          );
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
            final query = _searchController.text.trim();
            if (query.isNotEmpty) {
              _saveRecentSearch(query);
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
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        childAspectRatio: 0.74,
        crossAxisSpacing: 12.w,
        mainAxisSpacing: 10.h,
      ),
      itemCount: 6,
      itemBuilder: (context, index) {
        return ShimmerPlaceholder.rounded(
          height: 200.h,
          borderRadius: 12.w,
        );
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
            'Search for grocery products',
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
              onPressed: () => _onSearchChanged(_searchController.text),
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
