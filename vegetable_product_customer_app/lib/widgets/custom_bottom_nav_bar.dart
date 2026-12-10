import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../features/cart/bloc/cart_bloc.dart';
import '../features/cart/bloc/food_cart_bloc.dart';
import '../features/cart/bloc/cart_state.dart';
import '../routes/app_route_path.dart';
import '../core/utils/responsive_utils.dart';
import '../features/cart/data/cart_data.dart';
import 'package:vegetable_product_app/remote/models/cart_model/cart_model.dart';

class CustomBottomNavBar extends StatelessWidget {
  final int currentIndex;

  const CustomBottomNavBar({super.key, required this.currentIndex});

  void _onTap(BuildContext context, int index) {
    if (index == currentIndex) return;
    HapticFeedback.lightImpact();

    switch (index) {
      case 0:
        context.go(AppRoutePath.home);
        break;
      case 1:
        context.go(AppRoutePath.search, extra: false);
        break;
      case 2:
        // Intelligently decide which cart to show
        final foodCartState = context.read<FoodCartBloc>().state;
        bool showFoodCart = false;
        if (foodCartState is CartLoaded &&
            foodCartState.cartData.items != null &&
            foodCartState.cartData.items!.isNotEmpty) {
          showFoodCart = true;
        } else if (isFoodCart) {
          showFoodCart = true;
        }

        context.go(AppRoutePath.cart, extra: showFoodCart);
        break;
      case 3:
        context.go(AppRoutePath.profile);
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomPadding = MediaQuery.of(context).padding.bottom;
    final totalHeight = 64.h + (bottomPadding > 0 ? bottomPadding : 12.h) + 6.h;

    return SizedBox(
      height: totalHeight,
      child: Padding(
        padding: EdgeInsets.only(
          bottom: bottomPadding > 0 ? bottomPadding : 12.h,
          top: 6.h,
        ),
        child: Center(
          child: Container(
            height: 64.h,
            width: 340.w,
            padding: EdgeInsets.symmetric(vertical: 5.h, horizontal: 8.w),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(32.w),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.12),
                  blurRadius: 20,
                  spreadRadius: 1,
                  offset: const Offset(0, 8),
                ),
                BoxShadow(
                  color: const Color(0xFFFC8019).withValues(alpha: 0.08),
                  blurRadius: 12,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                _buildNavItem(
                  context,
                  index: 0,
                  label: 'Home',
                  selectedIcon: Icons.home_rounded,
                  unselectedIcon: Icons.home_outlined,
                ),
                _buildNavItem(
                  context,
                  index: 1,
                  label: 'Search',
                  selectedIcon: Icons.search_rounded,
                  unselectedIcon: Icons.search_rounded,
                ),
                _buildNavItem(
                  context,
                  index: 2,
                  label: 'Cart',
                  isCart: true,
                ),
                _buildNavItem(
                  context,
                  index: 3,
                  label: 'Profile',
                  selectedIcon: Icons.person_rounded,
                  unselectedIcon: Icons.person_outline_rounded,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildNavItem(
    BuildContext context, {
    required int index,
    required String label,
    IconData? selectedIcon,
    IconData? unselectedIcon,
    bool isCart = false,
  }) {
    final bool isSelected = currentIndex == index;

    final Widget iconWidget = isCart
        ? _buildCartIcon(context, isSelected: isSelected)
        : _buildIconContainer(
            isSelected: isSelected,
            selectedIcon: selectedIcon ?? Icons.circle,
            unselectedIcon: unselectedIcon ?? Icons.circle_outlined,
          );

    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(20.w),
        splashColor: const Color(0xFFFC8019).withValues(alpha: 0.15),
        highlightColor: const Color(0xFFFC8019).withValues(alpha: 0.08),
        onTap: () => _onTap(context, index),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 240),
          curve: Curves.easeOutCubic,
          padding: EdgeInsets.symmetric(
            horizontal: isSelected ? 14.w : 10.w,
            vertical: isSelected ? 3.h : 6.h,
          ),
          decoration: BoxDecoration(
            color: isSelected ? const Color(0xFFFFECE0) : Colors.transparent,
            borderRadius: BorderRadius.circular(18.w),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              iconWidget,
              AnimatedCrossFade(
                duration: const Duration(milliseconds: 180),
                firstCurve: Curves.easeOutCubic,
                secondCurve: Curves.easeInCubic,
                sizeCurve: Curves.easeOutCubic,
                crossFadeState:
                    isSelected ? CrossFadeState.showFirst : CrossFadeState.showSecond,
                firstChild: Padding(
                  padding: EdgeInsets.only(top: 2.h),
                  child: Text(
                    label,
                    maxLines: 1,
                    style: TextStyle(
                      color: const Color(0xFFFC8019),
                      fontWeight: FontWeight.w700,
                      fontSize: 10.sp,
                      height: 1.0,
                    ),
                  ),
                ),
                secondChild: const SizedBox.shrink(),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildIconContainer({
    required bool isSelected,
    required IconData selectedIcon,
    required IconData unselectedIcon,
    double selectedIconSize = 16,
    double unselectedIconSize = 24,
  }) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOutCubic,
      width: isSelected ? 26.w : 24.w,
      height: isSelected ? 26.w : 24.w,
      decoration: BoxDecoration(
        color: isSelected ? const Color(0xFFFC8019) : Colors.transparent,
        borderRadius: BorderRadius.circular(isSelected ? 7.w : 0),
      ),
      child: Center(
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 180),
          transitionBuilder: (child, animation) => ScaleTransition(
            scale: animation,
            child: FadeTransition(opacity: animation, child: child),
          ),
          child: Icon(
            isSelected ? selectedIcon : unselectedIcon,
            key: ValueKey<bool>(isSelected),
            color: isSelected ? Colors.white : Colors.grey.shade500,
            size: (isSelected ? selectedIconSize : unselectedIconSize).w,
          ),
        ),
      ),
    );
  }

  Widget _buildCartIcon(BuildContext context, {required bool isSelected}) {
    return BlocBuilder<CartBloc, CartState>(
      builder: (context, groceryState) {
        return BlocBuilder<FoodCartBloc, CartState>(
          builder: (context, foodState) {
            int totalItems = 0;

            int getCount(CartState state, CartBloc bloc) {
              CartData? cartData;
              if (state is CartLoaded) {
                cartData = state.cartData;
              } else if (state is CartActionSuccess && state.cartData != null) {
                cartData = state.cartData;
              } else if (state is CartLoading && state.cartData != null) {
                cartData = state.cartData;
              } else if (state is CartError && state.cartData != null) {
                cartData = state.cartData;
              } else {
                cartData = bloc.cachedCart;
              }

              if (cartData != null) {
                if (cartData.totalItems != null && cartData.totalItems! > 0) {
                  return cartData.totalItems!;
                }
                if (cartData.items != null && cartData.items!.isNotEmpty) {
                  return cartData.items!.fold<int>(
                    0,
                    (sum, item) => sum + item.quantity,
                  );
                }
              }
              return 0;
            }

            final groceryBloc = context.read<CartBloc>();
            final foodBloc = context.read<FoodCartBloc>();

            final bool isSameBloc = groceryBloc == foodBloc;

            if (isSameBloc) {
              totalItems = getCount(foodState, foodBloc);
            } else {
              final foodCount = getCount(foodState, foodBloc);
              final groceryCount = getCount(groceryState, groceryBloc);

              if (foodCount > 0 && groceryCount > 0) {
                totalItems = isFoodCart ? foodCount : groceryCount;
              } else if (foodCount > 0) {
                totalItems = foodCount;
              } else {
                totalItems = groceryCount;
              }
            }

            final iconWidget = _buildIconContainer(
              isSelected: isSelected,
              selectedIcon: Icons.shopping_bag_rounded,
              unselectedIcon: Icons.shopping_bag_outlined,
              selectedIconSize: 16,
              unselectedIconSize: 24,
            );

            return Stack(
              clipBehavior: Clip.none,
              alignment: Alignment.center,
              children: [
                iconWidget,
                if (totalItems > 0)
                  Positioned(
                    right: isSelected ? -4 : -6,
                    top: isSelected ? -4 : -6,
                    child: AnimatedScale(
                      scale: totalItems > 0 ? 1.0 : 0.0,
                      duration: const Duration(milliseconds: 200),
                      curve: Curves.easeOutBack,
                      child: Container(
                        padding: const EdgeInsets.all(2),
                        decoration: const BoxDecoration(
                          color: Color(0xFFFC8019),
                          shape: BoxShape.circle,
                        ),
                        constraints: BoxConstraints(
                          minWidth: 16.w,
                          minHeight: 16.w,
                        ),
                        child: Text(
                          '$totalItems',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 10.sp,
                            fontWeight: FontWeight.bold,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ),
                  ),
              ],
            );
          },
        );
      },
    );
  }
}
