import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:vegetable_product_app/core/utils/responsive_utils.dart';
import 'package:vegetable_product_app/features/grocery_category/widget/grocery_product_card.dart';
import 'package:vegetable_product_app/features/home/bloc/tag_products/tag_products_bloc.dart';
import 'package:vegetable_product_app/features/home/bloc/tag_products/tag_products_state.dart';
import 'package:vegetable_product_app/remote/models/category_model/homePage_model.dart';
import 'package:vegetable_product_app/remote/models/category_model/tag_products_model.dart';
import 'package:vegetable_product_app/widgets/shimmer_placeholder.dart';

class TagProductsSection extends StatelessWidget {
  const TagProductsSection({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<HomeTagProductsBloc, HomeTagProductsState>(
      builder: (context, state) {
        if (state is HomeTagProductsLoading ||
            state is HomeTagProductsInitial) {
          return _buildLoading();
        }
        if (state is! HomeTagProductsLoaded) {
          return const SizedBox.shrink();
        }

        final tags = state.response.data?.tags ?? const <HomeTagSection>[];
        final visibleTags = tags
            .where((tag) => tag.products.isNotEmpty)
            .toList();
        if (visibleTags.isEmpty) return const SizedBox.shrink();

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (final tag in visibleTags) ...[
              Padding(
                padding: EdgeInsets.symmetric(horizontal: 16.w),
                child: Text(
                  tag.tagName ?? '',
                  style: TextStyle(
                    fontSize: 18.sp,
                    fontWeight: FontWeight.bold,
                    color: Colors.black87,
                  ),
                ),
              ),
              SizedBox(height: 12.h),
              _buildProducts(context, tag.products),
              SizedBox(height: 16.h),
            ],
          ],
        );
      },
    );
  }

  Widget _buildProducts(BuildContext context, List<ProductModel> products) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: EdgeInsets.symmetric(horizontal: 16.w),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (int index = 0; index < products.length; index++) ...[
            if (index > 0) SizedBox(width: 8.w),
            Builder(
              builder: (context) {
                final product = products[index];
                final images =
                    product.images
                        ?.map((image) => image.productImage ?? '')
                        .where((image) => image.isNotEmpty)
                        .toList() ??
                    const <String>[];
                final variant = product.variants?.firstOrNull;

                return SizedBox(
                  width: 135.w,
                  child: GroceryProductCard(
                    key: ValueKey('tag-${product.id}'),
                    productId: product.id,
                    image: product.productImage ?? '',
                    images: images,
                    title: product.productName ?? 'Product',
                    rating: product.rating?.avgRating ?? 0.0,
                    totalReviews: product.rating?.totalReviews ?? 0,
                    views: product.productViews ?? 0,
                    price: variant?.sellingPrice ?? 0.0,
                    originalPrice: variant?.actualPrice ?? 0.0,
                    slug: product.slug ?? '',
                    variantId: variant?.id,
                    cartQuantity: variant?.cartQuantity ?? 0,
                    variants: product.variants ?? const [],
                    isWishlisted: product.isWishlisted ?? false,
                    productCartQuantity: product.cartQuantity ?? 0,
                    tags: product.tags ?? const [],
                    siblingProducts: products,
                    siblingIndex: index,
                  ),
                );
              },
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildLoading() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: EdgeInsets.symmetric(horizontal: 16.w),
          child: ShimmerPlaceholder.rounded(
            height: 18.h,
            width: 140.w,
            borderRadius: 4.w,
          ),
        ),
        SizedBox(height: 16.h),
        SizedBox(
          height: 236.h,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: EdgeInsets.symmetric(horizontal: 16.w),
            itemCount: 6,
            separatorBuilder: (_, _) => SizedBox(width: 8.w),
            itemBuilder: (context, index) => ShimmerPlaceholder.rounded(
              height: 255.h,
              width: 135.w,
              borderRadius: 12.w,
            ),
          ),
        ),
      ],
    );
  }
}
