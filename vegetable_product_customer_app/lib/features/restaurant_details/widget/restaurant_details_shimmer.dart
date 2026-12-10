import 'package:flutter/material.dart';
import '../../../core/utils/responsive_utils.dart';
import '../../../widgets/shimmer_placeholder.dart';

class RestaurantDetailsShimmer extends StatelessWidget {
  const RestaurantDetailsShimmer({super.key});

  @override
  Widget build(BuildContext context) {
    final double safeArea = MediaQuery.of(context).padding.top;
    
    return Scaffold(
      backgroundColor: Colors.white,
      body: SingleChildScrollView(
        physics: const NeverScrollableScrollPhysics(),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header Mockup
            Container(
              height: 250.h + safeArea,
              width: double.infinity,
              color: const Color(0xFF101014),
              padding: EdgeInsets.fromLTRB(16.w, safeArea + 16.h, 16.w, 16.h),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      ShimmerPlaceholder.circular(width: 40.w, height: 40.w),
                      ShimmerPlaceholder.circular(width: 40.w, height: 40.w),
                    ],
                  ),
                  const Spacer(),
                  Container(
                    padding: EdgeInsets.all(16.w),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16.w),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        ShimmerPlaceholder.rounded(height: 24.h, width: 200.w),
                        SizedBox(height: 8.h),
                        Row(
                          children: [
                            ShimmerPlaceholder.rounded(height: 16.h, width: 40.w),
                            SizedBox(width: 8.w),
                            ShimmerPlaceholder.rounded(height: 16.h, width: 80.w),
                          ],
                        ),
                        SizedBox(height: 12.h),
                        const Divider(),
                        SizedBox(height: 12.h),
                        ShimmerPlaceholder.rounded(height: 16.h, width: 150.w),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            
            // Search Bar & Filters Mockup
            Padding(
              padding: EdgeInsets.fromLTRB(16.w, 12.h, 16.w, 12.h),
              child: Column(
                children: [
                  ShimmerPlaceholder.rounded(height: 48.h, borderRadius: 12.w),
                  SizedBox(height: 12.h),
                  Row(
                    children: List.generate(3, (index) => Padding(
                      padding: EdgeInsets.only(right: 8.w),
                      child: ShimmerPlaceholder.rounded(
                        height: 32.h, 
                        width: index == 0 ? 80.w : 60.w,
                        borderRadius: 8.w,
                      ),
                    )),
                  ),
                ],
              ),
            ),
            
            // Menu Items Mockup
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 16.w),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // First Category (Expanded with Cards Grid matching CategoryItemCard)
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      ShimmerPlaceholder.rounded(height: 20.h, width: 150.w),
                      const Icon(Icons.keyboard_arrow_up, color: Colors.grey),
                    ],
                  ),
                  SizedBox(height: 12.h),
                  GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      crossAxisSpacing: 16.w,
                      mainAxisSpacing: 16.h,
                      childAspectRatio: 0.68,
                    ),
                    itemCount: 2,
                    itemBuilder: (context, index) => _buildItemCardShimmer(),
                  ),
                  SizedBox(height: 16.h),
                  const Divider(),
                  SizedBox(height: 12.h),

                  // Other Categories (Collapsed)
                  ...List.generate(2, (index) => Padding(
                    padding: EdgeInsets.only(bottom: 16.h),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            ShimmerPlaceholder.rounded(height: 20.h, width: 130.w),
                            const Icon(Icons.keyboard_arrow_down, color: Colors.grey),
                          ],
                        ),
                        const Divider(),
                      ],
                    ),
                  )),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildItemCardShimmer() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16.w),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.08),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Image Shimmer (matching aspectRatio 1.48)
          ClipRRect(
            borderRadius: BorderRadius.vertical(
              top: Radius.circular(16.w),
            ),
            child: AspectRatio(
              aspectRatio: 1.48,
              child: ShimmerPlaceholder.rounded(
                height: double.infinity,
                width: double.infinity,
                borderRadius: 0,
              ),
            ),
          ),
          Expanded(
            child: Padding(
              padding: EdgeInsets.fromLTRB(10.w, 8.h, 10.w, 8.h),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Veg and Time Row
                  Row(
                    children: [
                      ShimmerPlaceholder.rounded(height: 14.h, width: 14.w, borderRadius: 3.w),
                      SizedBox(width: 6.w),
                      ShimmerPlaceholder.rounded(height: 12.h, width: 60.w, borderRadius: 3.w),
                    ],
                  ),
                  SizedBox(height: 6.h),
                  // Name Shimmer
                  ShimmerPlaceholder.rounded(height: 14.h, width: 110.w, borderRadius: 4.w),
                  const Spacer(),
                  // Price and Add Button Row
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      ShimmerPlaceholder.rounded(height: 16.h, width: 50.w, borderRadius: 4.w),
                      ShimmerPlaceholder.rounded(height: 28.h, width: 68.w, borderRadius: 8.w),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class RestaurantMenuListShimmer extends StatelessWidget {
  const RestaurantMenuListShimmer({super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 12.h),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              ShimmerPlaceholder.rounded(height: 20.h, width: 140.w),
              const Icon(Icons.keyboard_arrow_up, color: Colors.grey),
            ],
          ),
          SizedBox(height: 12.h),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              crossAxisSpacing: 16.w,
              mainAxisSpacing: 16.h,
              childAspectRatio: 0.68,
            ),
            itemCount: 4,
            itemBuilder: (context, index) => _buildCardShimmer(),
          ),
        ],
      ),
    );
  }

  Widget _buildCardShimmer() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16.w),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.08),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.vertical(
              top: Radius.circular(16.w),
            ),
            child: AspectRatio(
              aspectRatio: 1.48,
              child: ShimmerPlaceholder.rounded(
                height: double.infinity,
                width: double.infinity,
                borderRadius: 0,
              ),
            ),
          ),
          Expanded(
            child: Padding(
              padding: EdgeInsets.fromLTRB(10.w, 8.h, 10.w, 8.h),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      ShimmerPlaceholder.rounded(height: 14.h, width: 14.w, borderRadius: 3.w),
                      SizedBox(width: 6.w),
                      ShimmerPlaceholder.rounded(height: 12.h, width: 60.w, borderRadius: 3.w),
                    ],
                  ),
                  SizedBox(height: 6.h),
                  ShimmerPlaceholder.rounded(height: 14.h, width: 110.w, borderRadius: 4.w),
                  const Spacer(),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      ShimmerPlaceholder.rounded(height: 16.h, width: 50.w, borderRadius: 4.w),
                      ShimmerPlaceholder.rounded(height: 28.h, width: 68.w, borderRadius: 8.w),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
