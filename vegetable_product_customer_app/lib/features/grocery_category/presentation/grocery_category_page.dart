import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../core/utils/location_service.dart';
import '../../../core/utils/responsive_utils.dart';
import '../../../core/utils/logger.dart';
import '../../../core/utils/color_utils.dart';
import '../../../widgets/floating_view_cart_bar.dart';
import '../../../widgets/shimmer_placeholder.dart';
import '../../../remote/models/category_model/homePage_model.dart';
import '../../cart/bloc/cart_bloc.dart';
import '../../cart/bloc/cart_event.dart';
import '../../cart/bloc/food_cart_bloc.dart';
import '../bloc/home_tabs_bloc.dart';
import '../bloc/home_tabs_event.dart';
import '../bloc/home_tabs_state.dart';
import '../widget/pill_tab_bar.dart';
import 'widgets/home_tab_sections_view.dart';

class GroceryCategoryPage extends StatefulWidget {
  final String? initialTabSlug;
  final String? initialCategorySlug;
  final String? mainCategorySlug;
  final bool isHomeTab;
  final bool fromCart;
  final bool isFood;

  const GroceryCategoryPage({
    super.key,
    this.initialTabSlug,
    this.initialCategorySlug,
    this.mainCategorySlug,
    this.isHomeTab = false,
    this.fromCart = false,
    this.isFood = false,
  });

  @override
  State<GroceryCategoryPage> createState() => _GroceryCategoryPageState();
}

class _GroceryCategoryPageState extends State<GroceryCategoryPage> {
  @override
  void initState() {
    super.initState();
    _fetchTabs();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final loc = locationService.locationNotifier.value;
      final lat = loc?.lat ?? 0.0;
      final lng = loc?.lng ?? 0.0;
      if (widget.isFood) {
        context.read<FoodCartBloc>().add(GetCartListEvent(lat: lat, lng: lng));
      } else {
        context.read<CartBloc>().add(GetCartListEvent(lat: lat, lng: lng));
      }
    });
  }

  void _fetchTabs() {
    final slug = (widget.mainCategorySlug != null && widget.mainCategorySlug!.isNotEmpty)
        ? widget.mainCategorySlug!
        : 'mart';

    logger.i('🥦 GroceryCategoryPage: Requesting home_tabs for slug=$slug');
    context.read<HomeTabsBloc>().add(
          FetchHomeTabsEvent(
            mainCategorySlug: slug,
            page: 1,
            limit: 10,
          ),
        );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: BlocBuilder<HomeTabsBloc, HomeTabsState>(
        builder: (context, state) {
          if (state is HomeTabsLoading || state is HomeTabsInitial) {
            return _buildShimmer(context);
          } else if (state is HomeTabsError) {
            return _buildError(context, state.message);
          } else if (state is HomeTabsLoaded) {
            return _buildTabsContent(context, state.tabs);
          }
          return const SizedBox();
        },
      ),
    );
  }

  Widget _buildTabsContent(BuildContext context, List<HomeTabModel> tabs) {
    if (tabs.isEmpty) {
      return Scaffold(
        backgroundColor: Colors.white,
        appBar: _buildAppBar(context),
        body: Center(
          child: Text(
            'No tabs found',
            style: TextStyle(
              fontSize: 14.sp,
              color: Colors.grey.shade600,
            ),
          ),
        ),
      );
    }

    int initialIndex = 0;
    if (widget.initialTabSlug != null && widget.initialTabSlug!.isNotEmpty) {
      final found = tabs.indexWhere((t) => t.slug == widget.initialTabSlug);
      if (found != -1) {
        initialIndex = found;
      }
    }

    return DefaultTabController(
      length: tabs.length,
      initialIndex: initialIndex,
      child: Builder(
        builder: (context) {
          final tabController = DefaultTabController.of(context);

          return AnimatedBuilder(
            animation: tabController,
            child: Scaffold(
              backgroundColor: Colors.transparent,
              appBar: AppBar(
                systemOverlayStyle: const SystemUiOverlayStyle(
                  statusBarColor: Colors.transparent,
                  statusBarIconBrightness: Brightness.dark,
                  statusBarBrightness: Brightness.light,
                ),
                backgroundColor: Colors.transparent,
                elevation: 0,
                scrolledUnderElevation: 0,
                surfaceTintColor: Colors.transparent,
                automaticallyImplyLeading: false,
                toolbarHeight: 54.h,
                titleSpacing: 0,
                title: PillTabBar(
                  tabController: tabController,
                  tabs: tabs,
                  height: 54.h,
                  onTabChanged: (index) {
                    final selected = tabs[index];
                    logger.d('🥦 GroceryCategoryPage: Selected tab "${selected.tabName}" (slug="${selected.slug}")');
                  },
                ),
              ),
              body: Stack(
                children: [
                  TabBarView(
                    controller: tabController,
                    children: tabs.map((tab) {
                      return HomeTabSectionsView(
                        key: ValueKey(tab.slug ?? tab.id ?? tab.tabName),
                        homeTab: tab,
                        fromCart: widget.fromCart,
                        isFood: widget.isFood,
                      );
                    }).toList(),
                  ),
                  Positioned(
                    bottom: 20.h,
                    left: 0,
                    right: 0,
                    child: FloatingViewCartBar(isFood: widget.isFood),
                  ),
                ],
              ),
            ),
            builder: (context, child) {
              final currentTab = tabs[tabController.index];
              final color =
                  parseHexColor(currentTab.colorCode) ??
                  const Color(0xFF45A51F);
              return AnimatedContainer(
                duration: const Duration(milliseconds: 350),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      color.withValues(alpha: 0.20),
                      color.withValues(alpha: 0.15),
                      color.withValues(alpha: 0.09),
                      color.withValues(alpha: 0.04),
                      Colors.white,
                    ],
                    stops: const [0.0, 0.05, 0.1, 0.16, 0.22],
                  ),
                ),
                child: child,
              );
            },
          );
        },
      ),
    );
  }

  PreferredSizeWidget _buildAppBar(BuildContext context) {
    return AppBar(
      systemOverlayStyle: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.dark,
        statusBarBrightness: Brightness.light,
      ),
      backgroundColor: Colors.white,
      elevation: 0,
      scrolledUnderElevation: 0,
      surfaceTintColor: Colors.transparent,
      automaticallyImplyLeading: false,
      toolbarHeight: 0,
    );
  }

  Widget _buildShimmer(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        systemOverlayStyle: const SystemUiOverlayStyle(
          statusBarColor: Colors.transparent,
          statusBarIconBrightness: Brightness.dark,
          statusBarBrightness: Brightness.light,
        ),
        backgroundColor: Colors.white,
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
        automaticallyImplyLeading: false,
        toolbarHeight: 54.h,
        titleSpacing: 0,
        title: _buildTabsShimmer(),
      ),
      body: _buildSectionShimmerBody(),
    );
  }

  Widget _buildSectionShimmerBody() {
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
          itemCount: 3,
          itemBuilder: (context, index) {
            return ShimmerPlaceholder.rounded(
              height: 180.h,
              borderRadius: 12.w,
            );
          },
        ),
        SizedBox(height: 24.h),

        // Second Product Section Header Shimmer
        ShimmerPlaceholder.rounded(
          height: 18.h,
          width: 140.w,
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
          itemCount: 3,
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

  Widget _buildTabsShimmer() {
    return Container(
      color: Colors.white,
      height: 54.h,
      alignment: Alignment.centerLeft,
      padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 6.h),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        physics: const NeverScrollableScrollPhysics(),
        child: Row(
          children: [
            _buildPillShimmer(width: 120.w),
            SizedBox(width: 8.w),
            _buildPillShimmer(width: 105.w),
            SizedBox(width: 8.w),
            _buildPillShimmer(width: 95.w),
            SizedBox(width: 8.w),
            _buildPillShimmer(width: 110.w),
          ],
        ),
      ),
    );
  }

  Widget _buildPillShimmer({required double width}) {
    return Container(
      width: width,
      height: 38.h,
      padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 8.h),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24.w),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        color: Colors.white,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          ShimmerPlaceholder.circular(width: 18.w, height: 18.w),
          SizedBox(width: 8.w),
          Expanded(
            child: ShimmerPlaceholder.rounded(
              height: 12.h,
              borderRadius: 4.w,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildError(BuildContext context, String message) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: _buildAppBar(context),
      body: Center(
        child: Padding(
          padding: EdgeInsets.all(24.w),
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
                message,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 14.sp,
                  color: Colors.grey.shade800,
                ),
              ),
              SizedBox(height: 16.h),
              ElevatedButton(
                onPressed: _fetchTabs,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF45A51F),
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12.w),
                  ),
                ),
                child: const Text('Retry'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
