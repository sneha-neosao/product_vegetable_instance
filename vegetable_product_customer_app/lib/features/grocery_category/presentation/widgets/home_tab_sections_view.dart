import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../../config/injector_conf.dart';
import '../../../../core/utils/location_service.dart';
import '../../../../core/utils/responsive_utils.dart';
import '../../../../remote/models/category_model/homePage_model.dart';
import '../../../../routes/app_route_path.dart';
import '../../../../widgets/shimmer_placeholder.dart';
import '../../bloc/home_sections/home_sections_bloc.dart';
import '../../bloc/home_sections/home_sections_event.dart';
import '../../bloc/home_sections/home_sections_state.dart';
import '../../widget/grocery_product_card.dart';

class HomeTabSectionsView extends StatelessWidget {
  final HomeTabModel homeTab;
  final bool fromCart;
  final bool isFood;

  const HomeTabSectionsView({
    super.key,
    required this.homeTab,
    this.fromCart = false,
    this.isFood = false,
  });

  @override
  Widget build(BuildContext context) {
    final slug = homeTab.slug ?? '';
    final loc = locationService.locationNotifier.value;
    return BlocProvider<HomeSectionsBloc>(
      create: (context) => getIt<HomeSectionsBloc>()
        ..add(
          FetchHomeSectionsEvent(
            homeTabSlug: slug,
            page: 1,
            limit: 10,
            includeEmpty: false,
            lat: loc?.lat,
            lng: loc?.lng,
            latitude: loc?.lat,
            longitude: loc?.lng,
          ),
        ),
      child: _HomeTabSectionsContent(
        homeTab: homeTab,
        fromCart: fromCart,
        isFood: isFood,
      ),
    );
  }
}

class _HomeTabSectionsContent extends StatefulWidget {
  final HomeTabModel homeTab;
  final bool fromCart;
  final bool isFood;

  const _HomeTabSectionsContent({
    required this.homeTab,
    required this.fromCart,
    required this.isFood,
  });

  @override
  State<_HomeTabSectionsContent> createState() => _HomeTabSectionsContentState();
}

class _HomeTabSectionsContentState extends State<_HomeTabSectionsContent>
    with AutomaticKeepAliveClientMixin {
  final ScrollController _scrollController = ScrollController();

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
    locationService.locationNotifier.addListener(_onLocationChanged);

    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (locationService.locationNotifier.value == null) {
        final loc = await locationService.loadSavedLocation();
        if (loc != null && mounted) {
          final slug = widget.homeTab.slug ?? '';
          context.read<HomeSectionsBloc>().add(
                FetchHomeSectionsEvent(
                  homeTabSlug: slug,
                  page: 1,
                  limit: 10,
                  includeEmpty: false,
                  lat: loc.lat,
                  lng: loc.lng,
                  latitude: loc.lat,
                  longitude: loc.lng,
                ),
              );
        }
      }
    });
  }

  void _onLocationChanged() {
    if (!mounted) return;
    final loc = locationService.locationNotifier.value;
    final slug = widget.homeTab.slug ?? '';
    context.read<HomeSectionsBloc>().add(
          FetchHomeSectionsEvent(
            homeTabSlug: slug,
            page: 1,
            limit: 10,
            includeEmpty: false,
            lat: loc?.lat,
            lng: loc?.lng,
            latitude: loc?.lat,
            longitude: loc?.lng,
          ),
        );
  }

  @override
  void dispose() {
    locationService.locationNotifier.removeListener(_onLocationChanged);
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!_scrollController.hasClients) return;
    final maxScroll = _scrollController.position.maxScrollExtent;
    final currentScroll = _scrollController.position.pixels;
    if (currentScroll >= maxScroll - 200) {
      final slug = widget.homeTab.slug ?? '';
      final loc = locationService.locationNotifier.value;
      context.read<HomeSectionsBloc>().add(
            LoadMoreHomeSectionsEvent(
              homeTabSlug: slug,
              lat: loc?.lat,
              lng: loc?.lng,
              latitude: loc?.lat,
              longitude: loc?.lng,
            ),
          );
    }
  }

  Future<void> _onRefresh() async {
    final slug = widget.homeTab.slug ?? '';
    final loc = locationService.locationNotifier.value;
    context.read<HomeSectionsBloc>().add(
          RefreshHomeSectionsEvent(
            homeTabSlug: slug,
            lat: loc?.lat,
            lng: loc?.lng,
            latitude: loc?.lat,
            longitude: loc?.lng,
          ),
        );
    await Future.delayed(const Duration(milliseconds: 500));
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);

    return BlocBuilder<HomeSectionsBloc, HomeSectionsState>(
      builder: (context, state) {
        if (state is HomeSectionsLoading || state is HomeSectionsInitial) {
          return _buildShimmerLoading();
        }

        if (state is HomeSectionsError) {
          return _buildErrorState(context, state.message);
        }

        if (state is HomeSectionsLoaded) {
          final sections = state.sections;
          if (sections.isEmpty) {
            return _buildEmptyState(context);
          }

          return RefreshIndicator(
            onRefresh: _onRefresh,
            color: Theme.of(context).primaryColor,
            child: ListView.separated(
              controller: _scrollController,
              physics: const AlwaysScrollableScrollPhysics(
                parent: BouncingScrollPhysics(),
              ),
              padding: EdgeInsets.only(top: 14.h, bottom: 80.h),
              itemCount: sections.length + (state.isLoadingMore ? 1 : 0),
              separatorBuilder: (context, index) => SizedBox(height: 24.h),
              itemBuilder: (context, index) {
                if (index >= sections.length) {
                  return Padding(
                    padding: EdgeInsets.symmetric(vertical: 16.h),
                    child: const Center(
                      child: SizedBox(
                        width: 24,
                        height: 24,
                        child: CircularProgressIndicator(strokeWidth: 2.2),
                      ),
                    ),
                  );
                }

                final section = sections[index];
                return _buildSectionItem(context, section);
              },
            ),
          );
        }

        return const SizedBox.shrink();
      },
    );
  }

  Widget _buildSectionItem(BuildContext context, HomeSectionModel section) {
    final type = (section.sectionType ?? '').toLowerCase().trim();

    if (type.contains('banner')) {
      final banners = section.banners ?? [];
      if (banners.isEmpty) return const SizedBox.shrink();
      return _HomeBannerCarousel(banners: banners);
    } else if (type.contains('category')) {
      final categories = section.categories ?? [];
      if (categories.isEmpty) return const SizedBox.shrink();
      return _buildCategorySection(context, section, categories);
    } else if (type.contains('product')) {
      final products = section.products ?? [];
      if (products.isEmpty) return const SizedBox.shrink();
      return _buildProductSection(context, section, products);
    }

    return const SizedBox.shrink();
  }

  Widget _buildCategorySection(
    BuildContext context,
    HomeSectionModel section,
    List<CategoryModel> categories,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: EdgeInsets.symmetric(horizontal: 16.w),
          child: Text(
            section.title ?? 'Categories',
            style: TextStyle(
              fontSize: 17.sp,
              fontWeight: FontWeight.w700,
              color: const Color(0xFF1E293B),
              letterSpacing: -0.2,
            ),
          ),
        ),
        SizedBox(height: 12.h),
        SizedBox(
          height: 108.h,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: EdgeInsets.symmetric(horizontal: 16.w),
            itemCount: categories.length,
            separatorBuilder: (context, index) => SizedBox(width: 14.w),
            itemBuilder: (context, index) {
              final cat = categories[index];
              return _buildCategoryCircleItem(context, cat);
            },
          ),
        ),
      ],
    );
  }

  Widget _buildCategoryCircleItem(BuildContext context, CategoryModel cat) {
    final imageUrl = cat.categoryImage ?? '';
    final name = cat.categoryName ?? '';

    return GestureDetector(
      onTap: () {
        context.push(
          AppRoutePath.grocerySubCategory,
          extra: cat,
        );
      },
      child: SizedBox(
        width: 78.w,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 74.w,
              height: 74.w,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.grey.shade100,
                border: Border.all(
                  color: Colors.grey.shade200,
                  width: 1,
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.04),
                    blurRadius: 6,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              child: ClipOval(
                child: imageUrl.isNotEmpty
                    ? Image.network(
                        imageUrl,
                        width: 74.w,
                        height: 74.w,
                        fit: BoxFit.cover,
                        loadingBuilder: (context, child, progress) {
                          if (progress == null) return child;
                          return ShimmerPlaceholder.circular(
                            width: 74.w,
                            height: 74.w,
                          );
                        },
                        errorBuilder: (context, error, stackTrace) => Container(
                          color: Colors.grey.shade100,
                          child: Icon(
                            Icons.category_rounded,
                            color: Colors.grey.shade400,
                            size: 32.w,
                          ),
                        ),
                      )
                    : Container(
                        color: Colors.grey.shade100,
                        child: Icon(
                          Icons.category_rounded,
                          color: Colors.grey.shade400,
                          size: 32.w,
                        ),
                      ),
              ),
            ),
            SizedBox(height: 6.h),
            Text(
              name,
              maxLines: 2,
              textAlign: TextAlign.center,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11.5.sp,
                fontWeight: FontWeight.w600,
                color: const Color(0xFF1E293B),
                height: 1.15,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildProductSection(
    BuildContext context,
    HomeSectionModel section,
    List<ProductModel> products,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: EdgeInsets.symmetric(horizontal: 16.w),
          child: Text(
            section.title ?? 'Products',
            style: TextStyle(
              fontSize: 17.sp,
              fontWeight: FontWeight.w700,
              color: const Color(0xFF1E293B),
              letterSpacing: -0.2,
            ),
          ),
        ),
        SizedBox(height: 12.h),
        SizedBox(
          height: 235.h,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: EdgeInsets.symmetric(horizontal: 16.w),
            itemCount: products.length,
            separatorBuilder: (context, index) => SizedBox(width: 10.w),
            itemBuilder: (context, index) {
              final product = products[index];
              final List<String> imagesList = (product.images != null &&
                      product.images!.isNotEmpty)
                  ? product.images!
                      .map((img) => img.productImage ?? '')
                      .where((s) => s.isNotEmpty)
                      .toList()
                  : (product.productImage != null &&
                          product.productImage!.isNotEmpty
                      ? [product.productImage!]
                      : <String>[]);

              return SizedBox(
                width: 135.w,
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
                  originalPrice:
                      product.variants?.firstOrNull?.actualPrice ?? 0.0,
                  slug: product.slug ?? '',
                  variantId: product.variants?.firstOrNull?.id,
                  cartQuantity:
                      product.variants?.firstOrNull?.cartQuantity ?? 0,
                  variants: product.variants ?? [],
                  isWishlisted: product.isWishlisted ?? false,
                  productCartQuantity: product.cartQuantity ?? 0,
                  tags: product.tags ?? [],
                  siblingProducts: products,
                  siblingIndex: index,
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildEmptyState(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.storefront_outlined,
            size: 54.w,
            color: Colors.grey.shade400,
          ),
          SizedBox(height: 12.h),
          Text(
            'No sections available',
            style: TextStyle(
              fontSize: 15.sp,
              fontWeight: FontWeight.w600,
              color: Colors.grey.shade700,
            ),
          ),
          SizedBox(height: 4.h),
          Text(
            'Check back soon for new offers and categories',
            style: TextStyle(
              fontSize: 12.sp,
              color: Colors.grey.shade500,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorState(BuildContext context, String message) {
    return Center(
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: 24.w),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.error_outline_rounded,
              size: 48.w,
              color: Colors.red.shade400,
            ),
            SizedBox(height: 12.h),
            Text(
              'Failed to load sections',
              style: TextStyle(
                fontSize: 15.sp,
                fontWeight: FontWeight.w600,
                color: Colors.grey.shade800,
              ),
            ),
            SizedBox(height: 4.h),
            Text(
              message,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 12.sp,
                color: Colors.grey.shade600,
              ),
            ),
            SizedBox(height: 16.h),
            ElevatedButton.icon(
              onPressed: () {
                final slug = widget.homeTab.slug ?? '';
                final loc = locationService.locationNotifier.value;
                context.read<HomeSectionsBloc>().add(
                      FetchHomeSectionsEvent(
                        homeTabSlug: slug,
                        page: 1,
                        limit: 10,
                        includeEmpty: false,
                        lat: loc?.lat,
                        lng: loc?.lng,
                        latitude: loc?.lat,
                        longitude: loc?.lng,
                      ),
                    );
              },
              icon: const Icon(Icons.refresh_rounded, size: 18),
              label: const Text('Try Again'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Theme.of(context).primaryColor,
                foregroundColor: Colors.white,
                elevation: 0,
                padding: EdgeInsets.symmetric(horizontal: 18.w, vertical: 10.h),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10.w),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildShimmerLoading() {
    return ListView(
      physics: const NeverScrollableScrollPhysics(),
      padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 14.h),
      children: [
        // Category Section Header Shimmer
        ShimmerPlaceholder.rounded(
          height: 18.h,
          width: 150.w,
          borderRadius: 4.w,
        ),
        SizedBox(height: 12.h),

        // Circular Categories Shimmer
        SizedBox(
          height: 106.h,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: List.generate(
              4,
              (index) => Column(
                children: [
                  ShimmerPlaceholder.circular(
                    width: 74.w,
                    height: 74.w,
                  ),
                  SizedBox(height: 6.h),
                  ShimmerPlaceholder.rounded(
                    height: 10.h,
                    width: 58.w,
                    borderRadius: 4.w,
                  ),
                ],
              ),
            ),
          ),
        ),
        SizedBox(height: 24.h),

        // Product Section Header Shimmer
        ShimmerPlaceholder.rounded(
          height: 18.h,
          width: 180.w,
          borderRadius: 4.w,
        ),
        SizedBox(height: 12.h),

        // 3-Column Product Cards Shimmer
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          padding: EdgeInsets.zero,
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 3,
            childAspectRatio: 0.65,
            crossAxisSpacing: 6.w,
            mainAxisSpacing: 8.h,
          ),
          itemCount: 6,
          itemBuilder: (context, index) {
            return ShimmerPlaceholder.rounded(
              height: 180.h,
              borderRadius: 12.w,
            );
          },
        ),
      ],
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Banner Carousel (matching food entity banner styling with auto-slide & dots)
// ─────────────────────────────────────────────────────────────────────────────
class _HomeBannerCarousel extends StatefulWidget {
  final List<BannerModel> banners;

  const _HomeBannerCarousel({required this.banners});

  @override
  State<_HomeBannerCarousel> createState() => _HomeBannerCarouselState();
}

class _HomeBannerCarouselState extends State<_HomeBannerCarousel> {
  late final PageController _pageController;
  Timer? _timer;
  int _currentPage = 0;

  @override
  void initState() {
    super.initState();
    _pageController = PageController();
    _startTimer();
  }

  void _startTimer() {
    _timer?.cancel();
    if (widget.banners.length > 1) {
      _timer = Timer.periodic(const Duration(seconds: 4), (timer) {
        if (_pageController.hasClients) {
          final int nextPage = (_currentPage + 1) % widget.banners.length;
          _pageController.animateToPage(
            nextPage,
            duration: const Duration(milliseconds: 600),
            curve: Curves.easeInOut,
          );
        }
      });
    }
  }

  @override
  void didUpdateWidget(covariant _HomeBannerCarousel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.banners.length != widget.banners.length) {
      if (_currentPage >= widget.banners.length) {
        _currentPage = 0;
      }
      _startTimer();
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.banners.isEmpty) return const SizedBox.shrink();

    if (_currentPage >= widget.banners.length) {
      _currentPage = 0;
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          height: 156.h,
          width: double.infinity,
          child: PageView.builder(
            controller: _pageController,
            onPageChanged: (index) {
              setState(() {
                _currentPage = index;
              });
            },
            itemCount: widget.banners.length,
            itemBuilder: (context, index) {
              final banner = widget.banners[index];
              return _buildBannerCard(context, banner);
            },
          ),
        ),
        if (widget.banners.length > 1) ...[
          SizedBox(height: 6.h),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(widget.banners.length, (index) {
              final bool isActive = index == _currentPage;
              return GestureDetector(
                onTap: () {
                  _pageController.animateToPage(
                    index,
                    duration: const Duration(milliseconds: 400),
                    curve: Curves.easeInOut,
                  );
                },
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 250),
                  margin: EdgeInsets.symmetric(horizontal: 3.w),
                  width: isActive ? 16.w : 6.w,
                  height: 6.w,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(3.w),
                    color: isActive
                        ? Theme.of(context).primaryColor
                        : Colors.grey.shade300,
                  ),
                ),
              );
            }),
          ),
        ],
      ],
    );
  }

  Widget _buildBannerCard(BuildContext context, BannerModel banner) {
    final title = banner.title ?? '';
    final imageUrl = banner.image ?? '';

    return GestureDetector(
      onTap: () {
        if (banner.product != null && banner.product?.slug != null) {
          context.push(
            AppRoutePath.productDetails,
            extra: {
              'product_slug': banner.product!.slug,
            },
          );
        }
      },
      child: Container(
        margin: EdgeInsets.symmetric(horizontal: 16.w),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16.w),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.06),
              blurRadius: 8,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        clipBehavior: Clip.antiAlias,
        child: Stack(
          fit: StackFit.expand,
          children: [
            imageUrl.isNotEmpty
                ? Image.network(
                    imageUrl,
                    fit: BoxFit.cover,
                    loadingBuilder: (context, child, progress) {
                      if (progress == null) return child;
                      return ShimmerPlaceholder.rounded(
                        height: 156.h,
                        width: double.infinity,
                        borderRadius: 16.w,
                      );
                    },
                    errorBuilder: (context, error, stackTrace) => Container(
                      color: Colors.grey.shade200,
                      child: Icon(
                        Icons.image_outlined,
                        color: Colors.grey.shade400,
                        size: 36.w,
                      ),
                    ),
                  )
                : Container(
                    color: Colors.grey.shade200,
                    child: Icon(
                      Icons.image_outlined,
                      color: Colors.grey.shade400,
                      size: 36.w,
                    ),
                  ),
            if (title.isNotEmpty) ...[
              Positioned(
                bottom: 0,
                left: 0,
                right: 0,
                child: Container(
                  height: 65.h,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.bottomCenter,
                      end: Alignment.topCenter,
                      colors: [
                        Colors.black.withValues(alpha: 0.75),
                        Colors.black.withValues(alpha: 0.2),
                        Colors.transparent,
                      ],
                    ),
                  ),
                ),
              ),
              Positioned(
                bottom: 12.h,
                left: 14.w,
                right: 14.w,
                child: Text(
                  title,
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 14.sp,
                    fontWeight: FontWeight.w700,
                    shadows: [
                      Shadow(
                        color: Colors.black.withValues(alpha: 0.6),
                        blurRadius: 4,
                        offset: const Offset(0, 1),
                      ),
                    ],
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
