import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/utils/responsive_utils.dart';
import '../../../../core/storage/secure_storage.dart';
import '../../../../widgets/shimmer_placeholder.dart';
import '../../../../routes/app_route_path.dart';
import '../../bloc/entity_category/entity_category_bloc.dart';
import '../../bloc/entity_category/entity_category_event.dart';
import '../../bloc/entity_category/entity_category_state.dart';
import 'package:vegetable_product_app/remote/models/category_model/entity_category_model.dart';

class Section1Mind extends StatefulWidget {
  final String searchQuery;
  const Section1Mind({super.key, this.searchQuery = ''});

  @override
  State<Section1Mind> createState() => _Section1MindState();
}

class _Section1MindState extends State<Section1Mind> {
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
    final state = context.read<EntityCategoryBloc>().state;
    if (state is EntityCategoryLoaded && state.hasMore && !state.isLoadingMore) {
      context.read<EntityCategoryBloc>().add(const LoadMoreEntityCategoriesEvent());
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<EntityCategoryBloc, EntityCategoryState>(
      builder: (context, state) {
        if (state is EntityCategoryLoading || state is EntityCategoryInitial) {
          return const _Section1MindShimmer();
        }

        if (state is EntityCategoryError) {
          // Fallback to empty space on failure to maintain layout integrity
          return const SizedBox.shrink();
        }

        List<EntityCategoryModel> items = [];
        if (state is EntityCategoryLoaded) {
          items = state.categories;
        }

        if (widget.searchQuery.isNotEmpty) {
          items = items
              .where(
                (item) => (item.entityCategory ?? '').toLowerCase().contains(
                  widget.searchQuery.toLowerCase(),
                ),
              )
              .toList();
        }

        if (items.isEmpty) {
          return const SizedBox.shrink();
        }

        final bool showShimmerCard = state is EntityCategoryLoaded &&
            (state.hasMore || state.isLoadingMore) &&
            widget.searchQuery.isEmpty;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 16.w),
              child: FutureBuilder<String?>(
                future: SecureStorage.getCustomerName(),
                builder: (context, snapshot) {
                  final fullName = snapshot.data;
                  final String firstName = (fullName != null && fullName.trim().isNotEmpty)
                      ? fullName.trim().split(' ').first
                      : '';
                  final String titleText = firstName.isNotEmpty
                      ? "$firstName, What's in your mind?"
                      : "What's in your mind?";
                  return Text(
                    titleText,
                    style: TextStyle(
                      fontSize: 18.sp,
                      fontWeight: FontWeight.bold,
                      color: Colors.black87,
                    ),
                  );
                },
              ),
            ),
            SizedBox(height: 16.h),
            // Horizontal list scroll of Entity Categories
            SizedBox(
              height: 110.h,
              child: ListView.builder(
                controller: _scrollController,
                scrollDirection: Axis.horizontal,
                padding: EdgeInsets.symmetric(horizontal: 10.w),
                itemCount: items.length + (showShimmerCard ? 1 : 0),
                itemBuilder: (context, index) {
                  if (index == items.length) {
                    _triggerLoadMore();
                    return const _SingleEntityCategoryShimmerItem();
                  }
                  final item = items[index];
                  return _EntityCategoryCard(item: item);
                },
              ),
            ),
          ],
        );
      },
    );
  }
}

class _EntityCategoryCard extends StatelessWidget {
  final EntityCategoryModel item;
  const _EntityCategoryCard({required this.item});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        context.push(
          AppRoutePath.entityCategoryVendors,
          extra: {
            "uuid": item.uuId ?? '',
            "title": item.entityCategory ?? 'Outlets',
          },
        );
      },
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: 8.w),
        child: Column(
          children: [
            Container(
              width: 80.w,
              height: 80.w,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.grey[100],
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.05),
                    blurRadius: 6,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              child: ClipOval(
                child: item.image == null || item.image!.isEmpty
                    ? Container(
                        color: Colors.grey[200],
                        child: const Icon(
                          Icons.fastfood_rounded,
                          color: Colors.grey,
                        ),
                      )
                    : Image.network(
                        item.image!,
                        fit: BoxFit.contain,
                        loadingBuilder: (context, child, loadingProgress) {
                          if (loadingProgress == null) return child;
                          return ShimmerPlaceholder.circular(
                            width: 80.w,
                            height: 80.w,
                          );
                        },
                        errorBuilder: (context, error, stackTrace) => Container(
                          color: Colors.grey[200],
                          child: const Icon(
                            Icons.fastfood_rounded,
                            color: Colors.grey,
                          ),
                        ),
                      ),
              ),
            ),
            SizedBox(height: 8.h),
            Text(
              item.entityCategory ?? '',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 12.sp,
                fontWeight: FontWeight.w600,
                color: Colors.black87,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SingleEntityCategoryShimmerItem extends StatelessWidget {
  const _SingleEntityCategoryShimmerItem();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 8.w),
      child: Column(
        children: [
          ShimmerPlaceholder.circular(width: 80.w, height: 80.w),
          SizedBox(height: 8.h),
          ShimmerPlaceholder.rounded(height: 14.h, width: 60.w),
        ],
      ),
    );
  }
}

class _Section1MindShimmer extends StatelessWidget {
  const _Section1MindShimmer();

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: EdgeInsets.symmetric(horizontal: 16.w),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ShimmerPlaceholder.rounded(height: 22.h, width: 200.w),
              SizedBox(height: 10.h),
              ShimmerPlaceholder.rounded(height: 16.h, width: 280.w),
            ],
          ),
        ),
        SizedBox(height: 20.h),
        SizedBox(
          height: 110.h,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            padding: EdgeInsets.symmetric(horizontal: 12.w),
            itemCount: 5,
            physics: const NeverScrollableScrollPhysics(),
            itemBuilder: (context, index) {
              return Padding(
                padding: EdgeInsets.symmetric(horizontal: 8.w),
                child: Column(
                  children: [
                    ShimmerPlaceholder.circular(width: 80.w, height: 80.w),
                    SizedBox(height: 12.h),
                    ShimmerPlaceholder.rounded(height: 14.h, width: 60.w),
                  ],
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}
