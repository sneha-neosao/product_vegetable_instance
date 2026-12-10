import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../../widgets/shimmer_placeholder.dart';
import '../../bloc/grocery_category/grocery_category_bloc.dart';
import '../../bloc/grocery_category/grocery_category_event.dart';
import '../../bloc/grocery_category/grocery_category_state.dart';
import 'package:vegetable_product_app/remote/models/category_model/grocery_category_model.dart';
import '../../../../routes/app_route_path.dart';
import '../../../../core/utils/responsive_utils.dart';

class Section2Groceries extends StatefulWidget {
  final String searchQuery;
  const Section2Groceries({super.key, this.searchQuery = ''});

  @override
  State<Section2Groceries> createState() => _Section2GroceriesState();
}

class _Section2GroceriesState extends State<Section2Groceries> {
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!_scrollController.hasClients) return;
    final maxScroll = _scrollController.position.maxScrollExtent;
    final currentScroll = _scrollController.position.pixels;
    if (currentScroll >= maxScroll - 60) {
      _triggerLoadMore();
    }
  }

  void _triggerLoadMore() {
    if (widget.searchQuery.isNotEmpty) return;
    final state = context.read<GroceryCategoryBloc>().state;
    if (state is GroceryCategoryLoaded && state.hasMore && !state.isLoadingMore) {
      context.read<GroceryCategoryBloc>().add(const LoadMoreGroceryCategoriesEvent());
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<GroceryCategoryBloc, GroceryCategoryState>(
      builder: (context, state) {
        if (state is GroceryCategoryLoading || state is GroceryCategoryInitial) {
          return _buildShimmerLoading();
        }

        if (state is GroceryCategoryError) {
          return const SizedBox.shrink();
        }

        List<GroceryCategoryModel> items = [];
        if (state is GroceryCategoryLoaded) {
          items = state.categories;
        }

        if (widget.searchQuery.isNotEmpty) {
          items = items
              .where((item) => (item.categoryName ?? '')
                  .toLowerCase()
                  .contains(widget.searchQuery.toLowerCase()))
              .toList();
        }

        if (items.isEmpty) {
          return const SizedBox.shrink();
        }

        // Dynamic Main Category Name
        final String sectionTitle = items.first.mainCategoryName ?? "Grocery & Vegetables";
        final bool showShimmerCard = state is GroceryCategoryLoaded &&
            (state.hasMore || state.isLoadingMore) &&
            widget.searchQuery.isEmpty;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 16.w),
              child: Text(
                sectionTitle,
                style: TextStyle(
                  fontSize: 18.sp,
                  fontWeight: FontWeight.bold,
                  color: Colors.black87,
                ),
              ),
            ),
            SizedBox(height: 16.h),
            SizedBox(
              height: 170.h,
              child: ListView.builder(
                controller: _scrollController,
                scrollDirection: Axis.horizontal,
                padding: EdgeInsets.symmetric(horizontal: 12.w),
                itemCount: items.length + (showShimmerCard ? 1 : 0),
                itemBuilder: (context, index) {
                  if (index == items.length) {
                    _triggerLoadMore();
                    return const _SingleGroceryCategoryShimmerItem();
                  }

                  final cat = items[index];

                  return GestureDetector(
                    onTap: () {
                      context.push(
                        AppRoutePath.grocerySubCategory,
                        extra: cat,
                      );
                    },
                    child: Padding(
                      padding: EdgeInsets.symmetric(horizontal: 8.w),
                      child: Column(
                        children: [
                          Container(
                            width: 110.w,
                            height: 120.w,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(12.w),
                              color: Colors.white,
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.08),
                                  blurRadius: 5,
                                  spreadRadius: 1,
                                  offset: const Offset(0, 4),
                                ),
                              ],
                            ),
                            clipBehavior: Clip.antiAlias,
                            child: cat.categoryImage != null && cat.categoryImage!.isNotEmpty
                                ? Image.network(
                                    cat.categoryImage!,
                                    fit: BoxFit.cover,
                                    loadingBuilder: (context, child, progress) {
                                      if (progress == null) return child;
                                      return ShimmerPlaceholder.rounded(
                                        height: 100.w,
                                        width: 120.w,
                                        borderRadius: 12.w,
                                      );
                                    },
                                    errorBuilder: (context, error, stackTrace) => const Icon(
                                      Icons.image,
                                      color: Colors.grey,
                                    ),
                                  )
                                : const Icon(Icons.image, color: Colors.grey),
                          ),
                          const SizedBox(height: 8),
                          SizedBox(
                            width: 100.w,
                            child: Text(
                              cat.categoryName ?? '',
                              style: TextStyle(
                                fontSize: 12.sp,
                                fontWeight: FontWeight.w600,
                                color: Colors.black87,
                              ),
                              textAlign: TextAlign.center,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildShimmerLoading() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: EdgeInsets.symmetric(horizontal: 16.w),
          child: ShimmerPlaceholder.rounded(
            height: 18.h,
            width: 180.w,
            borderRadius: 4.w,
          ),
        ),
        SizedBox(height: 16.h),
        SizedBox(
          height: 155.h,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            padding: EdgeInsets.symmetric(horizontal: 12.w),
            itemCount: 4,
            physics: const NeverScrollableScrollPhysics(),
            itemBuilder: (context, index) {
              return const _SingleGroceryCategoryShimmerItem();
            },
          ),
        ),
      ],
    );
  }
}

class _SingleGroceryCategoryShimmerItem extends StatelessWidget {
  const _SingleGroceryCategoryShimmerItem();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 8.w),
      child: Column(
        children: [
          ShimmerPlaceholder.rounded(
            height: 100.w,
            width: 120.w,
            borderRadius: 12.w,
          ),
          const SizedBox(height: 8),
          ShimmerPlaceholder.rounded(
            height: 13.h,
            width: 80.w,
            borderRadius: 2.w,
          ),
        ],
      ),
    );
  }
}
