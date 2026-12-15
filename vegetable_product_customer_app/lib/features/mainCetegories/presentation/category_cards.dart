import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:vegetable_product_app/core/utils/responsive_utils.dart';
import 'package:vegetable_product_app/remote/models/category_model/mainCategory_model.dart';

import '../../../routes/app_route_path.dart';
import '../bloc/mainCategories_bloc.dart';
import '../bloc/mainCategories_state.dart';

/// Theme data for each card matching the custom curved aesthetic
class _CardTheme {
  final Color leftDarkColor;
  final Color waveColor;
  final Color rightBrightColor;
  final Color titleColor;
  final List<Shadow>? titleShadow;
  final Color buttonTextColor;

  const _CardTheme({
    required this.leftDarkColor,
    required this.waveColor,
    required this.rightBrightColor,
    required this.titleColor,
    this.titleShadow,
    required this.buttonTextColor,
  });
}

/// Preferred service ordering: 1st Vegetables & Fruits, 2nd Food, 3rd Grocery
int _categoryPriority(Datum cat) {
  final slug = cat.slug.toLowerCase();
  if (slug.contains('veg')) return 0;
  if (slug.contains('food')) return 1;
  if (slug.contains('grocery') || slug == 'grocery') return 2;
  return 3;
}

/// Returns the route path + optional extra for a given category slug.
Map<String, dynamic> _resolveRoute(String slug) {
  final s = slug.toLowerCase();
  if (s == 'food' ||
      s == 'meal' ||
      s.contains('food') ||
      s.contains('meal') ||
      s.contains('restaurant')) {
    return {'path': AppRoutePath.foodCategory, 'extra': null};
  }
  return {
    'path': AppRoutePath.groceryCategory,
    'extra': {'mainCategorySlug': slug},
  };
}

/// Formats the category title nicely for the card
String _formatTitle(String name) {
  final lower = name.toLowerCase();
  if (lower.contains('vegetable') && lower.contains('fruit')) {
    return "Vegetables\n& Fruits";
  }
  return name;
}

/// Resolves fresh, light theme colors:
/// 1st = Fresh Green, 2nd = Fresh Juicy Orange, 3rd = Fresh Blinkit Yellow
_CardTheme _resolveCardTheme(String slug, int index) {
  final cleanedSlug = slug.toLowerCase();

  if (cleanedSlug.contains('veg') ||
      cleanedSlug.contains('grocery') ||
      cleanedSlug.contains('mart') ||
      cleanedSlug.contains('fruit')) {
    // Green Theme (Vegetables, Fruits, Grocery, Mart)
    return const _CardTheme(
      leftDarkColor: Color(0xFF16A34A),
      waveColor: Color(0xFF34D399),
      rightBrightColor: Color(0xFFA7F3D0),
      titleColor: Colors.white,
      titleShadow: [
        Shadow(color: Color(0x33000000), blurRadius: 4, offset: Offset(0, 1)),
      ],
      buttonTextColor: Colors.black,
    );
  } else if (cleanedSlug.contains('food') ||
      cleanedSlug.contains('dish') ||
      cleanedSlug.contains('rest') ||
      cleanedSlug.contains('meal')) {
    // Orange Theme (Food, Dishes, Restaurants, Meals)
    return const _CardTheme(
      leftDarkColor: Color(0xFFFF6D00),
      waveColor: Color(0xFFFF8E33),
      rightBrightColor: Color(0xFFFFD199),
      titleColor: Colors.white,
      titleShadow: [
        Shadow(color: Color(0x33000000), blurRadius: 4, offset: Offset(0, 1)),
      ],
      buttonTextColor: Colors.black,
    );
  } else {
    // Yellow Theme (Other Categories)
    return const _CardTheme(
      leftDarkColor: Color(0xFFF9B800),
      waveColor: Color(0xFFFACC15),
      rightBrightColor: Color(0xFFFEF08A),
      titleColor: Colors.white,
      titleShadow: [
        Shadow(color: Color(0x40000000), blurRadius: 4, offset: Offset(0, 1)),
      ],
      buttonTextColor: Colors.black,
    );
  }
}

/// Custom painter for the organic curved wave dividing left dark side and right bright side
class _WaveCardPainter extends CustomPainter {
  final Color leftDarkColor;
  final Color waveColor;
  final Color rightBrightColor;

  _WaveCardPainter({
    required this.leftDarkColor,
    required this.waveColor,
    required this.rightBrightColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final Rect rect = Offset.zero & size;

    // 1. Right bright canvas
    final basePaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [waveColor, rightBrightColor],
      ).createShader(rect);
    canvas.drawRect(rect, basePaint);

    // 2. Organic curved wave on the left
    final wavePaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.centerLeft,
        end: Alignment.centerRight,
        colors: [leftDarkColor, waveColor],
      ).createShader(rect)
      ..style = PaintingStyle.fill;

    final path = Path();
    path.moveTo(0, 0);
    path.lineTo(size.width * 0.54, 0);
    path.cubicTo(
      size.width * 0.44,
      size.height * 0.32,
      size.width * 0.38,
      size.height * 0.68,
      size.width * 0.46,
      size.height,
    );
    path.lineTo(0, size.height);
    path.close();

    canvas.drawPath(path, wavePaint);
  }

  @override
  bool shouldRepaint(covariant _WaveCardPainter oldDelegate) =>
      oldDelegate.leftDarkColor != leftDarkColor ||
      oldDelegate.waveColor != waveColor ||
      oldDelegate.rightBrightColor != rightBrightColor;
}

class CategoryCards extends StatelessWidget {
  final String searchQuery;
  const CategoryCards({super.key, this.searchQuery = ''});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<MainCategoriesBloc, MainCategoriesState>(
      builder: (context, state) {
        if (state is MainCategoriesLoading) {
          return const SizedBox.shrink();
        } else if (state is MainCategoriesError) {
          return Center(
            child: Padding(
              padding: EdgeInsets.symmetric(vertical: 20.h),
              child: Text(
                state.message,
                style: const TextStyle(color: Colors.red),
              ),
            ),
          );
        } else if (state is MainCategoriesLoaded) {
          // Filter to active categories only, then sort by priority
          var categories = (state.data.data ?? [])
              .where((c) => c.isActive)
              .toList();

          categories.sort(
            (a, b) => _categoryPriority(a).compareTo(_categoryPriority(b)),
          );

          if (searchQuery.isNotEmpty) {
            categories = categories
                .where(
                  (c) => (c.mainCategoryName).toLowerCase().contains(
                    searchQuery.toLowerCase(),
                  ),
                )
                .toList();
          }

          if (categories.isEmpty) return const SizedBox.shrink();

          return SizedBox(
            width: double.infinity,
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: 8.w),
              child: _buildCategoryGrid(context, categories),
            ),
          );
        }
        return const SizedBox();
      },
    );
  }

  Widget _buildCategoryGrid(BuildContext context, List<Datum> categories) {
    final List<Widget> children = [];
    for (int i = 0; i < categories.length; i++) {
      final category = categories[i];
      final cardTheme = _resolveCardTheme(category.slug, i);

      children.add(
        _buildCard(
          context: context,
          category: category,
          cardTheme: cardTheme,
          animationDelay: i * 80,
        ),
      );

      if (i < categories.length - 1) {
        children.add(SizedBox(height: 10.h));
      }
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: children,
    );
  }

  Widget _buildCard({
    required BuildContext context,
    required Datum category,
    required _CardTheme cardTheme,
    int animationDelay = 0,
  }) {
    final route = _resolveRoute(category.slug);
    final String path = route['path'] as String;
    final dynamic extra = route['extra'];

    return Container(
      width: double.infinity,
      height: 96.h,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16.w),
        boxShadow: [
          BoxShadow(
            color: cardTheme.leftDarkColor.withValues(alpha: 0.16),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () {
            if (extra != null) {
              context.push(path, extra: extra);
            } else {
              context.push(path);
            }
          },
          splashColor: Colors.white.withValues(alpha: 0.15),
          highlightColor: Colors.white.withValues(alpha: 0.05),
          child: Stack(
            fit: StackFit.expand,
            children: [
              // 1. Organic curved wave background
              Positioned.fill(
                child: CustomPaint(
                  painter: _WaveCardPainter(
                    leftDarkColor: cardTheme.leftDarkColor,
                    waveColor: cardTheme.waveColor,
                    rightBrightColor: cardTheme.rightBrightColor,
                  ),
                ),
              ),

              // 2. Right product image with smooth fade on left edge
              Positioned(
                right: 0,
                top: 0,
                bottom: 0,
                width: 175.w,
                child: category.mainCategoryImage.isEmpty
                    ? const SizedBox()
                    : ShaderMask(
                        shaderCallback: (rect) {
                          return const LinearGradient(
                            begin: Alignment.centerLeft,
                            end: Alignment.centerRight,
                            colors: [
                              Colors.transparent,
                              Colors.black87,
                              Colors.black,
                            ],
                            stops: [0.0, 0.28, 1.0],
                          ).createShader(rect);
                        },
                        blendMode: BlendMode.dstIn,
                        child: Image.network(
                          category.mainCategoryImage,
                          fit: BoxFit.cover,
                          errorBuilder: (context, error, stackTrace) =>
                              const SizedBox(),
                        ),
                      ),
              ),

              // 3. Left content: Category title & "Shop Now →" pill button
              Positioned(
                left: 14.w,
                top: 0,
                bottom: 0,
                right: 155.w,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      _formatTitle(category.mainCategoryName),
                      style: TextStyle(
                        color: cardTheme.titleColor,
                        fontSize: 16.sp,
                        fontWeight: FontWeight.w800,
                        height: 1.15,
                        letterSpacing: -0.3,
                        shadows: cardTheme.titleShadow,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    SizedBox(height: 7.h),
                    Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: 10.w,
                        vertical: 4.5.h,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(14.w),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.10),
                            blurRadius: 4,
                            offset: const Offset(0, 1.5),
                          ),
                        ],
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            "Shop Now",
                            style: TextStyle(
                              color: cardTheme.buttonTextColor,
                              fontSize: 10.5.sp,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          SizedBox(width: 3.w),
                          Icon(
                            Icons.arrow_forward_rounded,
                            size: 11.sp,
                            color: cardTheme.buttonTextColor,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    ).animate().scale(
      delay: Duration(milliseconds: animationDelay + 100),
      duration: 400.ms,
      curve: Curves.easeOutBack,
    );
  }
}
