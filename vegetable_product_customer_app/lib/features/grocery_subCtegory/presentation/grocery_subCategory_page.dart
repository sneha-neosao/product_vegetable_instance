import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../core/utils/responsive_utils.dart';
import '../../../config/injector_conf.dart';
import 'package:vegetable_product_app/features/grocery_category/widget/grocery_product_card.dart';
import 'package:vegetable_product_app/remote/models/category_model/homePage_model.dart';
import 'package:vegetable_product_app/remote/models/category_model/category_filters_model.dart';
import '../bloc/categoryProducts/category_products_bloc.dart';
import '../bloc/categoryProducts/category_products_event.dart';
import '../bloc/categoryProducts/category_products_state.dart';
import '../../../routes/app_route_path.dart';
import '../../../core/utils/logger.dart';
import '../../../core/utils/location_service.dart';
import '../../../widgets/shimmer_placeholder.dart';
import '../../../widgets/floating_view_cart_bar.dart';
import 'package:vegetable_product_app/features/cart/bloc/cart_bloc.dart';
import 'package:vegetable_product_app/features/cart/bloc/cart_event.dart';
import 'package:vegetable_product_app/features/cart/bloc/cart_state.dart';
import 'package:vegetable_product_app/features/cart/presentation/widgets/cart_conflict_dialog.dart';
import 'package:vegetable_product_app/remote/models/cart_model/cart_model.dart';

class GrocerySubCategoryPage extends StatefulWidget {
  final HomeTabModel tabData;
  final Future<void> Function()? onRefresh;
  final String? initialCategorySlug;
  final String searchQuery;
  final String activeFilter;

  const GrocerySubCategoryPage({
    super.key,
    required this.tabData,
    this.onRefresh,
    this.initialCategorySlug,
    this.searchQuery = '',
    this.activeFilter = 'all',
  });

  @override
  State<GrocerySubCategoryPage> createState() => _GrocerySubCategoryPageState();
}

class _GrocerySubCategoryPageState extends State<GrocerySubCategoryPage>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _handleInitialCategory();
    });
  }

  void _handleInitialCategory() {
    if (widget.initialCategorySlug != null) {
      final categories =
          widget.tabData.homeSections
              ?.expand((sec) => sec.categories ?? <CategoryModel>[])
              .toList() ??
          [];
      final match = categories.firstWhere(
        (cat) => cat.slug == widget.initialCategorySlug,
        orElse: () => CategoryModel(),
      );
      if (match.id != null && match.slug != null) {
        _navigateToProductsPage(match);
      }
    }
  }

  void _navigateToProductsPage(CategoryModel cat) {
    final loc = locationService.locationNotifier.value;
    final lat = loc?.lat ?? 0.0;
    final lng = loc?.lng ?? 0.0;

    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => MultiBlocProvider(
          providers: [
            BlocProvider<CategoryProductsBloc>(
              create: (context) => getIt<CategoryProductsBloc>()
                ..add(
                  FetchProductsAndFiltersEvent(
                    categorySlug: cat.slug!,
                    lat: lat,
                    lng: lng,
                    resetFilters: true,
                  ),
                ),
            ),
          ],
          child: GrocerySubCategoryProductsPage(
            category: cat,
            tabData: widget.tabData,
            searchQuery: widget.searchQuery,
            activeFilter: widget.activeFilter,
            onRefresh: widget.onRefresh,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final sections = widget.tabData.homeSections ?? [];

    if (sections.isEmpty) {
      return const Center(
        child: Text(
          'No specific data for this tab',
          style: TextStyle(color: Colors.grey),
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: widget.onRefresh ?? () async {},
      child: CustomScrollView(
        key: PageStorageKey('grocery_scroll_${widget.tabData.id}'),
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: _buildSlivers(sections),
      ),
    );
  }

  List<Widget> _buildSlivers(List<HomeSectionModel> sections) {
    // This is for the main Category discovery page (when no category is selected)
    final slivers = <Widget>[];

    for (var section in sections) {
      if (section.sectionType == 'banner' &&
          section.banners != null &&
          section.banners!.isNotEmpty) {
        if (widget.searchQuery.isEmpty) {
          slivers.add(
            SliverToBoxAdapter(child: _buildBannerSection(section.banners!)),
          );
        }
      } else if (section.sectionType == 'category_list' &&
          section.categories != null &&
          section.categories!.isNotEmpty) {
        var filteredCats = section.categories!;
        if (widget.searchQuery.isNotEmpty) {
          filteredCats = filteredCats
              .where(
                (c) => (c.categoryName ?? '').toLowerCase().contains(
                  widget.searchQuery.toLowerCase(),
                ),
              )
              .toList();
        }
        if (filteredCats.isNotEmpty) {
          if (section.title != null) {
            slivers.add(_buildSectionHeader(section.title!));
          }
          slivers.add(_buildCategoryGrid(filteredCats));
        }
      } else if (section.sectionType == 'product_list' &&
          section.products != null &&
          section.products!.isNotEmpty) {
        var filteredProds = section.products!;
        if (widget.searchQuery.isNotEmpty) {
          filteredProds = filteredProds
              .where(
                (p) => (p.productName ?? '').toLowerCase().contains(
                  widget.searchQuery.toLowerCase(),
                ),
              )
              .toList();
        }
        if (widget.activeFilter == 'veg') {
          filteredProds = filteredProds
              .where((p) => _isGroceryProductVeg(p.productName ?? ''))
              .toList();
        } else if (widget.activeFilter == 'nonveg') {
          filteredProds = filteredProds
              .where((p) => !_isGroceryProductVeg(p.productName ?? ''))
              .toList();
        }
        if (filteredProds.isNotEmpty) {
          if (section.title != null) {
            slivers.add(_buildSectionHeader(section.title!));
          }
          slivers.add(_buildProductGrid(filteredProds));
        }
      }
    }

    if (slivers.isEmpty) {
      slivers.add(
        SliverFillRemaining(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 32.0),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.search_off_rounded,
                    size: 60,
                    color: Colors.grey.shade300,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    widget.searchQuery.isNotEmpty
                        ? 'No matches found'
                        : 'No items available',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Colors.grey.shade800,
                    ),
                  ),
                  const SizedBox(height: 8),
                  if (widget.searchQuery.isNotEmpty)
                    Text(
                      "We couldn't find anything matching '${widget.searchQuery}'.",
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontSize: 13, color: Colors.grey),
                    ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    return slivers;
  }

  Widget _buildBannerSection(List<BannerModel> banners) {
    return Container(
      height: 190,
      margin: const EdgeInsets.only(top: 8),
      child: PageView.builder(
        itemCount: banners.length,
        itemBuilder: (context, idx) {
          final banner = banners[idx];
          return GestureDetector(
            onTap: () {
              if (banner.product?.slug != null) {
                final product = banner.product!;
                context.push(
                  AppRoutePath.productDetails,
                  extra: {
                    'slug': product.slug,
                    'variantId': product.variants?.firstOrNull?.id,
                  },
                );
              }
            },
            child: Container(
              margin: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(18),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.08),
                    blurRadius: 15,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              clipBehavior: Clip.antiAlias,
              child: banner.image != null
                  ? Image.network(
                      banner.image!,
                      fit: BoxFit.fitHeight,
                      errorBuilder: (context, error, stackTrace) =>
                          const ColoredBox(color: Colors.grey),
                    )
                  : const ColoredBox(color: Colors.grey),
            ),
          );
        },
      ),
    );
  }

  Widget _buildSectionHeader(String title) {
    return SliverToBoxAdapter(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(18, 28, 18, 14),
        child: Text(
          title,
          style: const TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w900,
            letterSpacing: -0.6,
            height: 1.2,
          ),
        ),
      ),
    );
  }

  Widget _buildCategoryGrid(List<CategoryModel> categories) {
    return SliverPadding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      sliver: SliverGrid(
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 4,
          childAspectRatio: 0.60,
          crossAxisSpacing: 14,
          mainAxisSpacing: 18,
        ),
        delegate: SliverChildBuilderDelegate((context, index) {
          final cat = categories[index];
          return GestureDetector(
            onTap: () => _navigateToProductsPage(cat),
            child: Column(
              children: [
                AspectRatio(
                  aspectRatio: 1,
                  child: Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.05),
                          blurRadius: 8,
                          offset: const Offset(0, 4),
                        ),
                      ],
                      border: Border.all(
                        color: Colors.grey.shade100,
                        width: 1.5,
                      ),
                    ),
                    child: cat.categoryImage != null
                        ? Padding(
                            padding: const EdgeInsets.all(1.5),
                            child: ClipOval(
                              child: Image.network(
                                cat.categoryImage!,
                                fit: BoxFit.cover,
                              ),
                            ),
                          )
                        : null,
                  ),
                ),
                const SizedBox(height: 8),
                Flexible(
                  child: Text(
                    cat.categoryName ?? '',
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: Colors.grey.shade800,
                      height: 1.1,
                    ),
                  ),
                ),
              ],
            ),
          );
        }, childCount: categories.length),
      ),
    );
  }

  Widget _buildProductGrid(List<ProductModel> products) {
    if (products.isEmpty) {
      return const SliverFillRemaining(
        child: Center(child: Text('No products available')),
      );
    }
    return SliverPadding(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
      sliver: SliverGrid(
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          childAspectRatio: 0.68,
          crossAxisSpacing: 6,
          mainAxisSpacing: 6,
        ),
        delegate: SliverChildBuilderDelegate((context, index) {
          final product = products[index];
          final imagesList = (product.images != null && product.images!.isNotEmpty)
              ? product.images!
                  .map((img) => img.productImage ?? '')
                  .where((s) => s.isNotEmpty)
                  .toList()
              : (product.productImage != null && product.productImage!.isNotEmpty
                  ? [product.productImage!]
                  : <String>[]);

          return GroceryProductCard(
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
            productCartQuantity: product.cartQuantity ?? 0,
            tags: product.tags ?? [],
          );
        }, childCount: products.length),
      ),
    );
  }
}

// ── Private Top-level Helpers ──────────────────────────────────────────────────

bool _isGroceryProductVeg(String productName) {
  final name = productName.toLowerCase();
  final nonVegKeywords = [
    'chicken',
    'meat',
    'egg',
    'fish',
    'pork',
    'beef',
    'mutton',
    'lamb',
    'prawn',
    'crab',
    'shrimp',
    'seafood',
    'bacon',
    'sausage',
    'salami',
    'nonveg',
    'non-veg',
  ];
  for (final keyword in nonVegKeywords) {
    if (name.contains(keyword)) {
      return false;
    }
  }
  return true;
}

// ── GrocerySubCategoryProductsPage ─────────────────────────────────────────────

class GrocerySubCategoryProductsPage extends StatefulWidget {
  final CategoryModel category;
  final HomeTabModel? tabData;
  final String searchQuery;
  final String activeFilter;
  final Future<void> Function()? onRefresh;

  const GrocerySubCategoryProductsPage({
    super.key,
    required this.category,
    this.tabData,
    this.searchQuery = '',
    this.activeFilter = 'all',
    this.onRefresh,
  });

  @override
  State<GrocerySubCategoryProductsPage> createState() =>
      _GrocerySubCategoryProductsPageState();
}

class _GrocerySubCategoryProductsPageState
    extends State<GrocerySubCategoryProductsPage> {
  SubCategoryModel? selectedSubCategory;
  late final ScrollController _productsScrollController;

  @override
  void initState() {
    super.initState();
    _productsScrollController = ScrollController();
    _productsScrollController.addListener(_onScroll);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && widget.category.slug != null) {
        final bloc = context.read<CategoryProductsBloc>();
        if (bloc.state is! CategoryProductsLoaded) {
          final loc = locationService.locationNotifier.value;
          bloc.add(
            FetchProductsAndFiltersEvent(
              categorySlug: widget.category.slug!,
              lat: loc?.lat ?? 0.0,
              lng: loc?.lng ?? 0.0,
              resetFilters: true,
            ),
          );
        }
      }
    });
  }

  void _onScroll() {
    if (!_productsScrollController.hasClients) return;
    final maxScroll = _productsScrollController.position.maxScrollExtent;
    final currentScroll = _productsScrollController.position.pixels;
    if (currentScroll >= maxScroll - 150) {
      final bloc = context.read<CategoryProductsBloc>();
      final state = bloc.state;
      if (state is CategoryProductsLoaded) {
        if (state.currentPage < state.totalPages &&
            !state.isLoadingMore &&
            !state.isProductsLoading) {
          logger.d('📜 Scroll reached bottom: fetching page ${state.currentPage + 1} of ${state.totalPages}');
          bloc.add(LoadMoreCategoryProductsEvent());
        }
      }
    }
  }

  void _resetScrollToTop() {
    if (_productsScrollController.hasClients) {
      _productsScrollController.jumpTo(0.0);
    }
  }

  @override
  void dispose() {
    _productsScrollController.removeListener(_onScroll);
    _productsScrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<CartBloc, CartState>(
      listener: (context, state) {
        if (state is CartConflictError) {
          CartConflictDialog.showConflictDialog(
            context,
            message: state.message,
            isFood: false,
            onClearAndAdd: () {
              context.read<CartBloc>().add(
                    ClearCartAndRetryAddEvent(state.pendingEvent),
                  );
            },
            onKeepExisting: () {
              context.read<CartBloc>().add(RestoreExistingCartEvent());
            },
          );
        } else if (state is CartActionSuccess) {
          // Do not refresh the whole product list on cart action!
          // Individual GroceryProductCard widgets listen to CartBloc and update their buttons automatically.
          logger.d('🛒 GrocerySubCategoryProductsPage: CartActionSuccess handled locally by product card.');
        }
      },
      child: Scaffold(
        backgroundColor: Colors.white,
        appBar: AppBar(
          backgroundColor: Colors.white,
          elevation: 0,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_ios_new, color: Colors.black, size: 20),
            onPressed: () => Navigator.of(context).pop(),
          ),
          title: Text(
            widget.category.categoryName ?? '',
            style: const TextStyle(
              color: Colors.black,
              fontWeight: FontWeight.bold,
              fontSize: 16,
            ),
          ),
          centerTitle: false,
          actions: [
            IconButton(
              icon: const Icon(Icons.search, color: Colors.black, size: 24),
              onPressed: () {
                context.push(AppRoutePath.search, extra: false);
              },
            ),
            IconButton(
              icon: Image.asset(
                'assets/images/heart_icon.png',
                width: 28.w,
                height: 28.w,
                fit: BoxFit.contain,
              ),
              onPressed: () {
                context.push(AppRoutePath.wishlist);
              },
            ),
            const SizedBox(width: 8),
          ],
          bottom: PreferredSize(
            preferredSize: const Size.fromHeight(1),
            child: Container(
              color: Colors.grey.shade200,
              height: 1,
            ),
          ),
        ),
        body: SafeArea(
          bottom: true,
          top: false,
          child: Stack(
            children: [
              BlocBuilder<CategoryProductsBloc, CategoryProductsState>(
                builder: (context, state) {
                  if (state is CategoryProductsLoading) {
                    return _buildLoadingState();
                  } else if (state is CategoryProductsError) {
                    return _buildErrorState(state.message);
                  } else if (state is CategoryProductsLoaded) {
                    return Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildSubCategorySidebar(state),
                        Expanded(
                          child: Container(
                            color: Colors.white,
                            child: Column(
                              children: [
                                _buildFilterBar(state),
                                Expanded(child: _buildProductContent(state)),
                              ],
                            ),
                          ),
                        ),
                      ],
                    );
                  }
                  return const SizedBox.shrink();
                },
              ),
              Positioned(
                bottom: 20.h,
                left: 0,
                right: 0,
                child: const FloatingViewCartBar(isFood: false),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildLoadingState() {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 84.w,
          color: Colors.grey.shade50,
          child: ListView.builder(
            itemCount: 6,
            itemBuilder: (context, index) => Padding(
              padding: EdgeInsets.symmetric(
                vertical: 12.h,
                horizontal: 8.w,
              ),
              child: Column(
                children: [
                  ShimmerPlaceholder.circular(height: 54.w, width: 54.w),
                  SizedBox(height: 6.h),
                  ShimmerPlaceholder.rounded(height: 10.h, width: 52.w),
                ],
              ),
            ),
          ),
        ),
        Expanded(child: _buildShimmerProductsGrid()),
      ],
    );
  }

  Widget _buildErrorState(String message) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(message, style: const TextStyle(color: Colors.red)),
          const SizedBox(height: 16),
          ElevatedButton(
            onPressed: () {
              if (widget.category.slug != null) {
                final loc = locationService.locationNotifier.value;
                context.read<CategoryProductsBloc>().add(
                  FetchProductsAndFiltersEvent(
                    categorySlug: widget.category.slug!,
                    lat: loc?.lat ?? 0.0,
                    lng: loc?.lng ?? 0.0,
                    resetFilters: true,
                  ),
                );
              }
            },
            child: const Text('Retry'),
          ),
        ],
      ),
    );
  }

  Widget _buildSubCategorySidebar(CategoryProductsLoaded state) {
    final directSubCategories = state.subCategories;
    final bool useDirectSubCategories = directSubCategories.isNotEmpty;

    final filterSubCategories =
        state.categoryFiltersResponse.data?.subCategories ?? [];
    final productsSubCategories =
        state.categoryProductsResponse.data?.subCategories ?? [];

    final subCategoriesCount = useDirectSubCategories
        ? directSubCategories.length
        : filterSubCategories.length;
    final totalCount = 1 + subCategoriesCount;

    return Container(
      width: 84.w,
      decoration: BoxDecoration(
        color: Colors.grey.shade50,
        border: Border(right: BorderSide(color: Colors.grey.shade200)),
      ),
      child: ListView.builder(
        itemCount: totalCount,
        itemBuilder: (context, index) {
          if (index == 0) {
            // "All" option as 1st item always
            final bool isSelected = state.selectedSubCategoryUuId == null ||
                state.selectedSubCategoryUuId!.isEmpty;
            final String? parentImage = widget.category.categoryImage;

            return _buildSidebarItem(
              label: 'All',
              image: parentImage,
              isSelected: isSelected,
              onTap: () {
                _resetScrollToTop();
                context.read<CategoryProductsBloc>().add(
                      FilterSubCategoryChangedEvent(null),
                    );
              },
            );
          }

          final subIndex = index - 1;

          if (useDirectSubCategories) {
            final sub = directSubCategories[subIndex];
            final isSelected = state.selectedSubCategoryUuId == sub.uuId;

            return _buildSidebarItem(
              label: sub.subCategoryName ?? '',
              image: sub.subCategoryImage,
              isSelected: isSelected,
              onTap: () {
                _resetScrollToTop();
                context.read<CategoryProductsBloc>().add(
                      FilterSubCategoryChangedEvent(sub.uuId),
                    );
              },
            );
          }

          final sub = filterSubCategories[subIndex];
          final isSelected = state.selectedSubCategoryUuId == sub.key;

          final matchedSub = widget.category.subCategories?.firstWhere(
                (psub) => psub.uuId == sub.key,
                orElse: () => productsSubCategories.firstWhere(
                  (psub) => psub.uuId == sub.key,
                  orElse: () => SubCategoryModel(),
                ),
              ) ??
              SubCategoryModel();
          final image = matchedSub.subCategoryImage;

          return _buildSidebarItem(
            label: sub.label ?? '',
            image: image,
            isSelected: isSelected,
            onTap: () {
              _resetScrollToTop();
              context.read<CategoryProductsBloc>().add(
                    FilterSubCategoryChangedEvent(sub.key),
                  );
            },
          );
        },
      ),
    );
  }

  Widget _buildSidebarItem({
    required String label,
    required String? image,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      child: Container(
        height: 108.h,
        decoration: BoxDecoration(
          color: isSelected ? const Color(0xFFF0F7F4) : Colors.transparent,
        ),
        child: Stack(
          children: [
            if (isSelected)
              Positioned(
                left: 0,
                top: 0,
                bottom: 0,
                child: Container(
                  width: 4.w,
                  decoration: const BoxDecoration(
                    color: Color(0xFF03B875),
                    borderRadius: BorderRadius.only(
                      topRight: Radius.circular(8),
                      bottomRight: Radius.circular(8),
                    ),
                  ),
                ),
              ),
            Padding(
              padding: EdgeInsets.symmetric(
                horizontal: 6.w,
                vertical: 8.h,
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    width: 54.w,
                    height: 54.w,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.white,
                      border: Border.all(
                        color: isSelected ? const Color(0xFF03B875) : Colors.white,
                        width: isSelected ? 1.8 : 2,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: isSelected ? 0.05 : 0.08),
                          blurRadius: isSelected ? 4 : 6,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: ClipOval(
                      child: (image != null && image.isNotEmpty)
                          ? Image.network(
                              image,
                              width: 54.w,
                              height: 54.w,
                              fit: BoxFit.cover,
                              errorBuilder: (_, __, ___) => Container(
                                color: Colors.white,
                                child: Icon(
                                  Icons.category_outlined,
                                  size: 24.w,
                                  color: Colors.grey.shade400,
                                ),
                              ),
                            )
                          : Container(
                              color: Colors.white,
                              child: Icon(
                                Icons.category_outlined,
                                size: 24.w,
                                color: Colors.grey.shade400,
                              ),
                            ),
                    ),
                  ),
                  SizedBox(height: 6.h),
                  Text(
                    label,
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 10.5.sp,
                      fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                      color: isSelected ? const Color(0xFF028A58) : const Color(0xFF475569),
                      height: 1.15,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _sortLabel(String key, List<FilterOption> sortOptions) {
    for (final opt in sortOptions) {
      if (opt.key == key && opt.label != null && opt.label!.isNotEmpty) {
        return opt.label!;
      }
    }
    switch (key.toLowerCase()) {
      case 'price_asc':
      case 'cost_low_high':
      case 'price_low_to_high':
        return 'Price: Low to High';
      case 'price_desc':
      case 'cost_high_low':
      case 'price_high_to_low':
        return 'Price: High to Low';
      case 'rating_desc':
      case 'rating_high_to_low':
        return 'Rating: High to Low';
      case 'rating_asc':
      case 'rating_low_to_high':
        return 'Rating: Low to High';
      default:
        return key;
    }
  }

  Widget _buildSortButton(CategoryProductsLoaded state) {
    final activeSortBy = state.selectedSortBy;
    final sortOptions = state.categoryFiltersResponse.data?.sortOptions ?? [];

    return GestureDetector(
      onTap: () => _showSortOptionsBottomSheet(context, state),
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: 10,
          vertical: 6,
        ),
        decoration: BoxDecoration(
          color: activeSortBy != null
              ? const Color(0xFFE8F7F0)
              : Colors.grey.shade100,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: activeSortBy != null
                ? const Color(0xFF03B875)
                : Colors.grey.shade300,
            width: activeSortBy != null ? 1.2 : 1.0,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.sort_rounded,
              size: 16,
              color: activeSortBy != null
                  ? const Color(0xFF03B875)
                  : Colors.grey.shade700,
            ),
            const SizedBox(width: 4),
            Text(
              activeSortBy != null
                  ? _sortLabel(activeSortBy, sortOptions)
                  : 'Sort',
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
                color: activeSortBy != null
                    ? const Color(0xFF028A58)
                    : Colors.grey.shade800,
              ),
            ),
            const SizedBox(width: 4),
            if (activeSortBy != null) ...[
              GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () {
                  _resetScrollToTop();
                  context.read<CategoryProductsBloc>().add(
                    FilterSortChangedEvent(null),
                  );
                },
                child: const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 2),
                  child: Icon(
                    Icons.close_rounded,
                    size: 15,
                    color: Color(0xFF03B875),
                  ),
                ),
              ),
            ] else ...[
              Icon(
                Icons.keyboard_arrow_down_rounded,
                size: 16,
                color: Colors.grey.shade700,
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildFilterBar(CategoryProductsLoaded state) {
    final filters = state.categoryFiltersResponse.data?.tags ?? [];
    final activeFilter = state.selectedTagUuId;

    return Container(
      height: 48,
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border(bottom: BorderSide(color: Colors.grey.shade100)),
      ),
      child: Row(
        children: [
          _buildSortButton(state),
          if (filters.isNotEmpty) ...[
            const SizedBox(width: 8),
            Expanded(
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: filters.map((filter) {
                    final isSelected = activeFilter == filter.key;
                    return Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: GestureDetector(
                        onTap: () {
                          _resetScrollToTop();
                          context.read<CategoryProductsBloc>().add(
                            FilterTagChangedEvent(
                              isSelected ? null : filter.key,
                            ),
                          );
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: isSelected
                                ? const Color(0xFF03B875)
                                : Colors.white,
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: isSelected
                                  ? const Color(0xFF03B875)
                                  : Colors.grey.shade300,
                            ),
                          ),
                          child: Text(
                            filter.label ?? '',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: isSelected ? Colors.white : Colors.black87,
                            ),
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildShimmerProductsGrid() {
    return GridView.builder(
      padding: EdgeInsets.fromLTRB(8.w, 8.h, 8.w, 80.h),
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        childAspectRatio: 0.68,
        crossAxisSpacing: 8.w,
        mainAxisSpacing: 8.h,
      ),
      itemCount: 8,
      itemBuilder: (context, index) {
        return Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12.w),
            border: Border.all(color: Colors.grey.shade200),
          ),
          padding: EdgeInsets.all(6.w),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Container(
                  decoration: BoxDecoration(
                    color: Colors.grey.shade100,
                    borderRadius: BorderRadius.circular(8.w),
                  ),
                  width: double.infinity,
                  child: Center(
                    child: ShimmerPlaceholder.rounded(
                      height: 70.h,
                      width: 70.w,
                    ),
                  ),
                ),
              ),
              SizedBox(height: 6.h),
              ShimmerPlaceholder.rounded(height: 12.h, width: 80.w),
              SizedBox(height: 4.h),
              ShimmerPlaceholder.rounded(height: 10.h, width: 50.w),
            ],
          ),
        );
      },
    );
  }

  Widget _buildSingleShimmerCard() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12.w),
        border: Border.all(color: Colors.grey.shade200),
      ),
      padding: EdgeInsets.all(6.w),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Container(
              decoration: BoxDecoration(
                color: Colors.grey.shade100,
                borderRadius: BorderRadius.circular(8.w),
              ),
              width: double.infinity,
              child: Center(
                child: ShimmerPlaceholder.rounded(
                  height: 70.h,
                  width: 70.w,
                ),
              ),
            ),
          ),
          SizedBox(height: 6.h),
          ShimmerPlaceholder.rounded(height: 12.h, width: 80.w),
          SizedBox(height: 4.h),
          ShimmerPlaceholder.rounded(height: 10.h, width: 50.w),
        ],
      ),
    );
  }

  Widget _buildProductContent(CategoryProductsLoaded state) {
    if (state.isProductsLoading) {
      return _buildShimmerProductsGrid();
    }

    final activeSubUuid = state.selectedSubCategoryUuId;
    var products = (state.categoryProductsResponse.products ??
        state.categoryProductsResponse.data?.subCategories
            ?.where((sub) => activeSubUuid == null || sub.uuId == activeSubUuid)
            .expand((sub) => sub.products ?? <ProductModel>[])
            .toList() ??
        []);

    // Filter by subcategory client-side to ensure only products of selected subcategory are shown
    if (activeSubUuid != null) {
      products = products
          .where((p) => p.subCategoryUuId == activeSubUuid)
          .toList();
    }

    if (widget.searchQuery.isNotEmpty) {
      products = products
          .where(
            (p) => (p.productName ?? '').toLowerCase().contains(
              widget.searchQuery.toLowerCase(),
            ),
          )
          .toList();
    }

    if (widget.activeFilter == 'veg') {
      products = products
          .where((p) => _isGroceryProductVeg(p.productName ?? ''))
          .toList();
    } else if (widget.activeFilter == 'nonveg') {
      products = products
          .where((p) => !_isGroceryProductVeg(p.productName ?? ''))
          .toList();
    }

    if (state.selectedSortBy != null) {
      final sortKey = state.selectedSortBy!.toLowerCase();
      products.sort((a, b) {
        final priceA = a.variants?.firstOrNull?.sellingPrice ??
            a.variants?.firstOrNull?.actualPrice ??
            0.0;
        final priceB = b.variants?.firstOrNull?.sellingPrice ??
            b.variants?.firstOrNull?.actualPrice ??
            0.0;
        final ratingA = a.rating?.avgRating ?? 0.0;
        final ratingB = b.rating?.avgRating ?? 0.0;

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

    if (state.productsErrorMessage != null && state.productsErrorMessage!.isNotEmpty) {
      return _buildProductErrorState(state.productsErrorMessage!);
    }

    if (products.isEmpty) {
      return _buildEmptyState();
    }

    final bool showBottomShimmers = state.isLoadingMore;
    final int extraShimmerCount = showBottomShimmers ? 2 : 0;

    return GridView.builder(
      controller: _productsScrollController,
      padding: EdgeInsets.fromLTRB(6.w, 6.h, 6.w, 90.h),
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        childAspectRatio: 0.68,
        crossAxisSpacing: 6.w,
        mainAxisSpacing: 8.h,
      ),
      itemCount: products.length + extraShimmerCount,
      itemBuilder: (context, index) {
        if (index >= products.length) {
          return _buildSingleShimmerCard();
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

        return GroceryProductCard(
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
          productCartQuantity: product.cartQuantity ?? 0,
          tags: product.tags ?? [],
          siblingProducts: products
              .map((p) => {
                    'slug': p.slug ?? '',
                    'variantId': p.variants?.firstOrNull?.id,
                    'title': p.productName ?? '',
                    'image': p.productImage ?? '',
                  })
              .toList(),
          siblingIndex: index,
        );
      },
    );
  }

  Widget _buildProductErrorState(String message) {
    return Center(
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 30.h),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 56.w,
              height: 56.w,
              decoration: BoxDecoration(
                color: Colors.grey.shade100,
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.inventory_2_outlined,
                size: 28.w,
                color: Colors.grey.shade500,
              ),
            ),
            SizedBox(height: 14.h),
            Text(
              message.isNotEmpty ? message : 'No products found',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13.5.sp,
                fontWeight: FontWeight.w700,
                color: const Color(0xFF1E242B),
              ),
            ),
            SizedBox(height: 6.h),
            Text(
              'No items available in this section right now.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 11.sp,
                color: Colors.grey.shade600,
              ),
            ),
            SizedBox(height: 16.h),
            ElevatedButton.icon(
              onPressed: () {
                context.read<CategoryProductsBloc>().add(
                  RetryCategoryProductsEvent(),
                );
              },
              icon: Icon(Icons.refresh_rounded, size: 16.w, color: Colors.white),
              label: Text(
                'Retry',
                style: TextStyle(
                  fontSize: 12.sp,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                ),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF03B875),
                elevation: 0,
                padding: EdgeInsets.symmetric(horizontal: 18.w, vertical: 8.h),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20.w),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 30.h),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 56.w,
              height: 56.w,
              decoration: BoxDecoration(
                color: Colors.grey.shade100,
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.inventory_2_outlined,
                size: 28.w,
                color: Colors.grey.shade500,
              ),
            ),
            SizedBox(height: 14.h),
            Text(
              widget.searchQuery.isNotEmpty
                  ? 'No products matching your search'
                  : 'No products in this sub-category',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13.5.sp,
                fontWeight: FontWeight.w700,
                color: const Color(0xFF1E242B),
              ),
            ),
            SizedBox(height: 6.h),
            Text(
              'Try selecting another sub-category from the sidebar.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 11.sp,
                color: Colors.grey.shade600,
              ),
            ),
            SizedBox(height: 16.h),
            ElevatedButton.icon(
              onPressed: () {
                context.read<CategoryProductsBloc>().add(
                  RetryCategoryProductsEvent(),
                );
              },
              icon: Icon(Icons.refresh_rounded, size: 16.w, color: Colors.white),
              label: Text(
                'Retry',
                style: TextStyle(
                  fontSize: 12.sp,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                ),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF03B875),
                elevation: 0,
                padding: EdgeInsets.symmetric(horizontal: 18.w, vertical: 8.h),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20.w),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showSortOptionsBottomSheet(
    BuildContext context,
    CategoryProductsLoaded state,
  ) {
    final sortsFromApi = state.categoryFiltersResponse.data?.sortOptions ?? [];
    final sorts = sortsFromApi.isNotEmpty
        ? sortsFromApi
        : [
            FilterOption(key: 'price_asc', label: 'Price: Low to High'),
            FilterOption(key: 'price_desc', label: 'Price: High to Low'),
            FilterOption(key: 'rating_desc', label: 'Rating: High to Low'),
            FilterOption(key: 'rating_asc', label: 'Rating: Low to High'),
          ];

    final activeSort = state.selectedSortBy;
    final cartBloc = context.read<CartBloc>();

    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      backgroundColor: Colors.white,
      builder: (_) {
        return BlocProvider.value(
          value: cartBloc,
          child: BlocBuilder<CartBloc, CartState>(
            builder: (context, cartState) {
              CartData? cart;
              if (cartState is CartLoaded) {
                cart = cartState.cartData;
              } else if (cartState is CartActionSuccess && cartState.cartData != null) {
                cart = cartState.cartData;
              } else if (cartState is CartLoading && cartState.cartData != null) {
                cart = cartState.cartData;
              } else if (cartState is CartError && cartState.cartData != null) {
                cart = cartState.cartData;
              }

              final hasCartItems = cart != null &&
                  ((cart.items != null && cart.items!.isNotEmpty) ||
                      (cart.totalItems ?? 0) > 0);

              return SafeArea(
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 16),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'Sort by',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          IconButton(
                            icon: const Icon(Icons.close_rounded),
                            onPressed: () => Navigator.pop(context),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Column(
                        children: sorts.map((sort) {
                          final isSelected = activeSort == sort.key;
                          return InkWell(
                            onTap: () {
                              Navigator.pop(context);
                              _resetScrollToTop();
                              this.context.read<CategoryProductsBloc>().add(
                                    FilterSortChangedEvent(
                                      isSelected ? null : sort.key,
                                    ),
                                  );
                            },
                            child: Padding(
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    sort.label ?? '',
                                    style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: isSelected
                                          ? FontWeight.bold
                                          : FontWeight.w500,
                                      color: isSelected
                                          ? const Color(0xFF028A58)
                                          : Colors.black87,
                                    ),
                                  ),
                                  if (isSelected)
                                    const Icon(
                                      Icons.check_circle_rounded,
                                      color: Color(0xFF03B875),
                                      size: 20,
                                    ),
                                ],
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                      if (hasCartItems) ...[
                        const SizedBox(height: 16),
                        FloatingViewCartBar(
                          margin: EdgeInsets.zero,
                          isFood: false,
                          onTap: () {
                            Navigator.pop(context);
                            this.context.push(AppRoutePath.cart, extra: false);
                          },
                        ),
                      ],
                    ],
                  ),
                ),
              );
            },
          ),
        );
      },
    );
  }
}
