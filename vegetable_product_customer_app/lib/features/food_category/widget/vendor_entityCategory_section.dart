import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../core/utils/responsive_utils.dart';
import '../../../core/utils/network_images.dart';
import '../../../routes/app_route_path.dart';
import '../../cart/bloc/cart_bloc.dart';
import '../../cart/bloc/food_cart_bloc.dart';
import '../../cart/bloc/cart_state.dart';
import '../bloc/vendor_entity_category/vendor_entity_category_bloc.dart';
import '../bloc/vendor_entity_category/vendor_entity_category_state.dart';

class VendorEntityCategorySection extends StatelessWidget {
  final String searchQuery;
  const VendorEntityCategorySection({super.key, this.searchQuery = ''});

  String _getCategoryAsset(String? name) {
    if (name == null) return NetworkImages.pizza;
    final categoryLower = name.toLowerCase();
    if (categoryLower.contains("pizza") ||
        categoryLower.contains("restaurant")) {
      return NetworkImages.pizza;
    } else if (categoryLower.contains("burger")) {
      return NetworkImages.burger;
    } else if (categoryLower.contains("biryani")) {
      return NetworkImages.biryani;
    } else if (categoryLower.contains("dosa")) {
      return NetworkImages.dosa;
    } else if (categoryLower.contains("cake")) {
      return NetworkImages.cake;
    } else if (categoryLower.contains("sweet")) {
      return NetworkImages.sweetCorner;
    } else if (categoryLower.contains("beverage") ||
        categoryLower.contains("fruit")) {
      return NetworkImages.beverages;
    }
    return NetworkImages.pizza; // default fallback
  }

  Widget _buildCartButton(BuildContext context) {
    return BlocBuilder<FoodCartBloc, CartState>(
      builder: (context, foodCartState) {
        return BlocBuilder<CartBloc, CartState>(
          builder: (context, groceryCartState) {
            int getCount(CartState state) {
              if (state is CartLoaded) {
                return state.cartData.totalItems ?? 0;
              } else if (state is CartActionSuccess && state.cartData != null) {
                return state.cartData!.totalItems ?? 0;
              } else if (state is CartLoading && state.cartData != null) {
                return state.cartData!.totalItems ?? 0;
              }
              return 0;
            }

            int foodCount = getCount(foodCartState);
            if (foodCount == 0) {
              try {
                foodCount =
                    context.read<FoodCartBloc>().cachedCart?.totalItems ?? 0;
              } catch (_) {}
            }

            int groceryCount = getCount(groceryCartState);
            if (groceryCount == 0) {
              try {
                groceryCount =
                    context.read<CartBloc>().cachedCart?.totalItems ?? 0;
              } catch (_) {}
            }

            final int totalItems =
                foodCount > 0 ? foodCount : (foodCount + groceryCount);
            final bool isFood = foodCount > 0 || groceryCount == 0;

            return InkWell(
              onTap: () {
                context.push(AppRoutePath.cart, extra: isFood);
              },
              borderRadius: BorderRadius.circular(20.w),
              child: Padding(
                padding: EdgeInsets.all(4.w),
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Icon(
                      Icons.shopping_cart_outlined,
                      size: 22.w,
                      color: Colors.black87,
                    ),
                    if (totalItems > 0)
                      Positioned(
                        right: -5,
                        top: -5,
                        child: Container(
                          padding: EdgeInsets.symmetric(
                            horizontal: 4.w,
                            vertical: 1.h,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFC8019),
                            borderRadius: BorderRadius.circular(10.w),
                            border: Border.all(
                              color: Colors.white,
                              width: 1.2.w,
                            ),
                          ),
                          constraints: BoxConstraints(
                            minWidth: 16.w,
                            minHeight: 16.w,
                          ),
                          child: Center(
                            child: Text(
                              totalItems > 99 ? '99+' : '$totalItems',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 9.sp,
                                fontWeight: FontWeight.bold,
                                height: 1.1,
                              ),
                              textAlign: TextAlign.center,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<VendorEntityCategoryBloc, VendorEntityCategoryState>(
      builder: (context, state) {
        var activeCategories = state.categories
            .where((cat) => cat.isActive == true)
            .toList();
        if (searchQuery.isNotEmpty) {
          activeCategories = activeCategories
              .where(
                (cat) => (cat.entityCategory ?? '').toLowerCase().contains(
                  searchQuery.toLowerCase(),
                ),
              )
              .toList();
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 16.w),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(top: 4.0),
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        Align(
                          alignment: Alignment.centerLeft,
                          child: InkWell(
                            onTap: () {
                              if (context.canPop()) {
                                context.pop();
                              } else {
                                context.go(AppRoutePath.home);
                              }
                            },
                            borderRadius: BorderRadius.circular(20.w),
                            child: Padding(
                              padding: EdgeInsets.all(4.w),
                              child: Icon(
                                Icons.arrow_back_ios_new,
                                size: 20.w,
                                color: Colors.black,
                              ),
                            ),
                          ),
                        ),
                        Center(
                          child: Text(
                            "What's in your mind?",
                            style: TextStyle(
                              fontSize: 15.sp,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 1.1,
                              color: Colors.black87,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        Align(
                          alignment: Alignment.centerRight,
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              _buildCartButton(context),
                              SizedBox(width: 8.w),
                              InkWell(
                                onTap: () {
                                  context.push(AppRoutePath.search, extra: true);
                                },
                                borderRadius: BorderRadius.circular(20.w),
                                child: Padding(
                                  padding: EdgeInsets.all(4.w),
                                  child: Icon(
                                    Icons.search,
                                    size: 22.w,
                                    color: Colors.black87,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  // SizedBox(height: 2.h),
                  // Text(
                  //   // "Handpicked gourmet categories from the best hubs",
                  //   "Satisfy your cravings with our best choices",
                  //   style: TextStyle(
                  //     fontSize: 12.sp,
                  //     color: Colors.grey.shade600,
                  //   ),
                  // ),
                ],
              ),
            ),
            if (activeCategories.isNotEmpty) ...[
              SizedBox(height: 10.h),
              SizedBox(
                height: 108.w,
                child: ListView.builder(
                  clipBehavior: Clip.hardEdge,
                  scrollDirection: Axis.horizontal,
                  padding: EdgeInsets.symmetric(horizontal: 12.w),
                  itemCount: activeCategories.length,
                  itemBuilder: (context, index) {
                    final cat = activeCategories[index];
                    final localAssetPath = _getCategoryAsset(cat.entityCategory);
                    final hasNetworkImage =
                        cat.image != null && cat.image!.isNotEmpty;

                    return GestureDetector(
                      onTap: () {
                        context.push(
                          AppRoutePath.entityCategoryVendors,
                          extra: {
                            "uuid": cat.uuId ?? '',
                            "title": cat.entityCategory ?? 'Outlets',
                          },
                        );
                      },
                      child: Container(
                        width: 78.w,
                        margin: EdgeInsets.symmetric(horizontal: 4.w),
                        child: Column(
                          children: [
                            Container(
                              height: 70.w,
                              width: 70.w,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: Colors.white,
                                border: Border.all(
                                  color: Colors.black.withValues(alpha: 0.05),
                                  width: 2.0,
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withValues(alpha: 0.03),
                                    blurRadius: 6,
                                    offset: const Offset(0, 2),
                                  ),
                                ],
                              ),
                              clipBehavior: Clip.antiAlias,
                              child: hasNetworkImage
                                  ? Image.network(
                                      cat.image!,
                                      fit: BoxFit.cover,
                                      errorBuilder:
                                          (context, error, stackTrace) =>
                                              Image.network(
                                                localAssetPath,
                                                fit: BoxFit.cover,
                                                errorBuilder:
                                                    (
                                                      context,
                                                      error,
                                                      stackTrace,
                                                    ) => Icon(
                                                      Icons.fastfood,
                                                      color:
                                                          Colors.orange.shade200,
                                                      size: 32.w,
                                                    ),
                                              ),
                                    )
                                  : Image.network(
                                      localAssetPath,
                                      fit: BoxFit.cover,
                                      errorBuilder:
                                          (context, error, stackTrace) => Icon(
                                            Icons.fastfood,
                                            color: Colors.orange.shade200,
                                            size: 32.w,
                                          ),
                                    ),
                            ),
                            SizedBox(height: 6.w),
                            Text(
                              cat.entityCategory ?? "",
                              style: TextStyle(
                                fontSize: 10.5.sp,
                                fontWeight: FontWeight.w600,
                                color: Colors.black87,
                              ),
                              textAlign: TextAlign.center,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ],
        );
      },
    );
  }
}
