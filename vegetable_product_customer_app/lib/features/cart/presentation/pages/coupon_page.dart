import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:vegetable_product_app/features/cart/bloc/cart_bloc.dart';
import 'package:vegetable_product_app/features/cart/bloc/cart_event.dart';
import 'package:vegetable_product_app/features/cart/bloc/cart_state.dart';
import 'package:vegetable_product_app/remote/models/cart_model/coupon_model.dart';

import '../../../../widgets/shimmer_placeholder.dart';

import 'package:vegetable_product_app/core/utils/snackbar_utils.dart';

import '../../../../core/utils/responsive_utils.dart';

class CouponPage extends StatefulWidget {
  const CouponPage({super.key});

  @override
  State<CouponPage> createState() => _CouponPageState();
}

class _CouponPageState extends State<CouponPage> {
  final TextEditingController _couponController = TextEditingController();
  List<CouponModel> _coupons = [];

  // Vegetable/Grocery coupon theme
  Color get _primaryColor => const Color(0xFF138808);
  Color get _lightBgColor => const Color(0xFFE8F5E9);
  Color get _borderColor => const Color(0xFFA5D6A7);
  Color get _accentTextColor => const Color(0xFF166534);

  @override
  void initState() {
    super.initState();
    context.read<CartBloc>().add(FetchAvailableCouponsEvent());
  }

  String? _pendingAppliedCode;
  bool _isRefreshing = false;

  Future<void> _handleRefresh() async {
    setState(() {
      _isRefreshing = true;
    });
    context.read<CartBloc>().add(FetchAvailableCouponsEvent());
    try {
      await context
          .read<CartBloc>()
          .stream
          .firstWhere((state) => state is! CartLoading)
          .timeout(const Duration(seconds: 2));
    } catch (_) {
      await Future.delayed(const Duration(milliseconds: 600));
    } finally {
      if (mounted) {
        setState(() {
          _isRefreshing = false;
        });
      }
    }
  }

  @override
  void dispose() {
    _couponController.dispose();
    super.dispose();
  }

  void _applyCoupon(String code) {
    if (code.trim().isEmpty) return;
    _pendingAppliedCode = code.trim();
    context.read<CartBloc>().add(ApplyCouponEvent(code.trim()));
  }

  Widget _buildDottedDivider({required Color color}) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 14.h),
      child: LayoutBuilder(
        builder: (BuildContext context, BoxConstraints constraints) {
          final boxWidth = constraints.constrainWidth();
          const dashWidth = 5.0;
          const dashHeight = 1.0;
          final dashCount = (boxWidth / (2 * dashWidth)).floor();
          return Flex(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            direction: Axis.horizontal,
            children: List.generate(dashCount, (_) {
              return SizedBox(
                width: dashWidth,
                height: dashHeight,
                child: DecoratedBox(decoration: BoxDecoration(color: color)),
              );
            }),
          );
        },
      ),
    );
  }

  String _getDiscountDisplayString(CouponModel coupon) {
    final double value = coupon.discValue ?? 0.0;
    final String valStr = (value % 1 == 0)
        ? value.toInt().toString()
        : value.toStringAsFixed(2);
    final String type = (coupon.couponType ?? '').toLowerCase();

    if (type == 'flat' || type == 'fixed' || type == 'amount') {
      return '₹$valStr OFF';
    } else if (type == 'percentile' ||
        type == 'percentage' ||
        type == 'percent') {
      return '$valStr% OFF';
    } else {
      return '₹$valStr OFF';
    }
  }

  String _formatDateOnly(String? dateStr) {
    if (dateStr == null || dateStr.trim().isEmpty) return '';
    try {
      final dt = DateTime.parse(dateStr.trim()).toLocal();
      final year = dt.year.toString();
      final month = dt.month.toString().padLeft(2, '0');
      final day = dt.day.toString().padLeft(2, '0');
      return '$year-$month-$day';
    } catch (_) {
      if (dateStr.contains('T')) {
        return dateStr.split('T').first;
      }
      return dateStr.trim();
    }
  }

  String? _getValidityDisplayString(CouponModel coupon) {
    final start = _formatDateOnly(coupon.startDate);
    final end = _formatDateOnly(coupon.expiryDate);

    if (start.isNotEmpty && end.isNotEmpty) {
      return 'Valid: $start to $end';
    } else if (end.isNotEmpty) {
      return 'Valid till: $end';
    } else if (start.isNotEmpty) {
      return 'Valid from: $start';
    }
    return null;
  }

  String _getYouSaveDisplayString(CouponModel coupon) {
    final type = (coupon.couponType ?? '').toLowerCase();
    final double discVal = coupon.discValue ?? 0.0;
    final String discStr = (discVal % 1 == 0)
        ? discVal.toInt().toString()
        : discVal.toStringAsFixed(2);

    if (type == 'percentile' || type == 'percentage' || type == 'percent') {
      return 'You save $discStr% with this code';
    } else {
      final double previewVal = coupon.discountPreview ?? 0.0;
      final double valToShow = previewVal > 0 ? previewVal : discVal;
      final String valStr = (valToShow % 1 == 0)
          ? valToShow.toInt().toString()
          : valToShow.toStringAsFixed(2);
      return 'You save ₹$valStr with this code';
    }
  }

  Widget _buildCouponCard(CouponModel coupon) {
    final bool isAvailable = coupon.isApplicable;

    return Container(
      margin: EdgeInsets.only(bottom: 14.h),
      padding: EdgeInsets.all(16.w),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16.w),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
        border: Border.all(
          color: isAvailable
              ? _borderColor.withValues(alpha: 0.5)
              : Colors.grey.shade200,
          width: 1.w,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header row: Coupon Code badge & Apply button
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Wrap(
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 8.w,
                  runSpacing: 6.h,
                  children: [
                    InkWell(
                      onTap: () {
                        Clipboard.setData(
                          ClipboardData(text: coupon.couponCode),
                        );
                        SnackbarUtils.showSuccessSnackbar(
                          context,
                          'Code Copied',
                        );
                      },
                      borderRadius: BorderRadius.circular(6.w),
                      child: Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: 10.w,
                          vertical: 5.h,
                        ),
                        decoration: BoxDecoration(
                          color: isAvailable
                              ? _lightBgColor
                              : Colors.grey.shade100,
                          borderRadius: BorderRadius.circular(6.w),
                          border: Border.all(
                            color: isAvailable
                                ? _borderColor
                                : Colors.grey.shade300,
                            width: 1.w,
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.local_offer_rounded,
                              color: isAvailable
                                  ? _primaryColor
                                  : Colors.grey.shade400,
                              size: 14.sp,
                            ),
                            SizedBox(width: 6.w),
                            Text(
                              coupon.couponCode,
                              style: TextStyle(
                                fontSize: 14.5.sp,
                                fontWeight: FontWeight.w900,
                                color: isAvailable
                                    ? Colors.black87
                                    : Colors.grey.shade600,
                                letterSpacing: 0.8,
                              ),
                            ),
                            SizedBox(width: 6.w),
                            Icon(
                              Icons.copy_rounded,
                              color: isAvailable
                                  ? _primaryColor
                                  : Colors.grey.shade400,
                              size: 14.sp,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              InkWell(
                onTap: isAvailable
                    ? () => _applyCoupon(coupon.couponCode)
                    : null,
                borderRadius: BorderRadius.circular(6.w),
                child: Padding(
                  padding: EdgeInsets.symmetric(vertical: 4.h, horizontal: 8.w),
                  child: Text(
                    'APPLY',
                    style: TextStyle(
                      fontSize: 13.sp,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 0.5,
                      color: isAvailable ? _primaryColor : Colors.grey.shade400,
                    ),
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: 12.h),

          // Minimum order requirement
          if (coupon.orderValue != null && coupon.orderValue! > 0) ...[
            Row(
              children: [
                Icon(
                  Icons.shopping_bag_outlined,
                  size: 13.5.sp,
                  color: isAvailable
                      ? Colors.grey.shade700
                      : Colors.red.shade400,
                ),
                SizedBox(width: 5.w),
                Text(
                  'Minimum Order Amount: ₹${coupon.orderValue! % 1 == 0 ? coupon.orderValue!.toInt() : coupon.orderValue!.toStringAsFixed(2)}',
                  style: TextStyle(
                    fontSize: 12.5.sp,
                    color: isAvailable
                        ? Colors.grey.shade800
                        : Colors.red.shade400,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
            SizedBox(height: 6.h),
          ],

          // Savings or additional amount required
          if (coupon.minOrderNeeded != null && coupon.minOrderNeeded! > 0)
            Row(
              children: [
                Icon(
                  Icons.info_outline_rounded,
                  size: 13.5.sp,
                  color: isAvailable ? _accentTextColor : Colors.red.shade400,
                ),
                SizedBox(width: 5.w),
                Expanded(
                  child: Text(
                    'Add items worth ₹${coupon.minOrderNeeded! % 1 == 0 ? coupon.minOrderNeeded!.toInt() : coupon.minOrderNeeded!.toStringAsFixed(2)} more to avail this offer.',
                    style: TextStyle(
                      fontSize: 12.sp,
                      color: isAvailable
                          ? _accentTextColor
                          : Colors.red.shade400,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            )
          else if (isAvailable)
            Container(
              padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 4.h),
              decoration: BoxDecoration(
                color: _lightBgColor,
                borderRadius: BorderRadius.circular(6.w),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.check_circle_rounded,
                    size: 13.sp,
                    color: _primaryColor,
                  ),
                  SizedBox(width: 5.w),
                  Text(
                    _getYouSaveDisplayString(coupon),
                    style: TextStyle(
                      fontSize: 12.sp,
                      color: _accentTextColor,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),

          // Dotted Divider & Footer (Validity / Description / Terms)
          () {
            final validityText = _getValidityDisplayString(coupon);
            final hasDescription =
                coupon.couponDescription != null &&
                coupon.couponDescription!.trim().isNotEmpty;
            final hasTerms =
                coupon.termscondition != null &&
                coupon.termscondition!.trim().isNotEmpty &&
                coupon.termscondition!.trim().toLowerCase() !=
                    'standard t&c apply';

            if (validityText == null && !hasDescription && !hasTerms) {
              return const SizedBox.shrink();
            }

            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildDottedDivider(color: Colors.grey.shade300),
                if (hasDescription) ...[
                  Text(
                    coupon.couponDescription!,
                    style: TextStyle(
                      fontSize: 13.5.sp,
                      fontWeight: FontWeight.w700,
                      color: Colors.black87,
                    ),
                  ),
                  if (validityText != null || hasTerms) SizedBox(height: 6.h),
                ],
                if (validityText != null) ...[
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.calendar_today_outlined,
                        size: 13.5.sp,
                        color: Colors.grey.shade500,
                      ),
                      SizedBox(width: 6.w),
                      Text(
                        validityText,
                        style: TextStyle(
                          fontSize: 12.sp,
                          color: Colors.grey.shade600,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                  if (hasTerms) SizedBox(height: 6.h),
                ],
                if (hasTerms)
                  Text(
                    coupon.termscondition!,
                    style: TextStyle(
                      fontSize: 12.sp,
                      color: Colors.grey.shade600,
                      height: 1.4,
                    ),
                  ),
              ],
            );
          }(),
        ],
      ),
    );
  }

  Widget _buildShimmerLoading() {
    return Column(
      children: List.generate(
        3,
        (index) => Container(
          margin: EdgeInsets.only(bottom: 14.h),
          padding: EdgeInsets.all(16.w),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16.w),
            border: Border.all(color: Colors.grey.shade200),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  ShimmerPlaceholder.rounded(width: 110.w, height: 26.h),
                  ShimmerPlaceholder.rounded(width: 50.w, height: 20.h),
                ],
              ),
              SizedBox(height: 16.h),
              ShimmerPlaceholder.rounded(width: double.infinity, height: 16.h),
              SizedBox(height: 8.h),
              ShimmerPlaceholder.rounded(width: 160.w, height: 14.h),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final primaryColor = _primaryColor;
    final lightBg = _lightBgColor;

    return BlocConsumer<CartBloc, CartState>(
      listener: (context, state) {
        if (state is CouponsLoaded) {
          setState(() {
            _coupons = state.coupons;
          });
        } else if (state is CouponActionSuccess) {
          final appliedCode = _pendingAppliedCode ?? state.data?.couponCode;
          Navigator.pop(context, appliedCode);
        } else if (state is CartError) {
          SnackbarUtils.showErrorSnackbar(context, state.message);
        }
      },
      builder: (context, state) {
        final bool isLoading = state is CartLoading;

        final availableCoupons = _coupons.where((c) => c.isApplicable).toList();
        final unavailableCoupons = _coupons
            .where((c) => !c.isApplicable)
            .toList();

        return Scaffold(
          backgroundColor: const Color(0xFFF8F9FA),
          appBar: AppBar(
            leading: IconButton(
              icon: const Icon(Icons.arrow_back_ios_new, color: Colors.black87),
              onPressed: () => Navigator.pop(context),
            ),
            title: Text(
              'Apply Coupon',
              style: TextStyle(
                color: Colors.black87,
                fontSize: 17.sp,
                fontWeight: FontWeight.bold,
              ),
            ),
            backgroundColor: Colors.white,
            elevation: 0,
            bottom: PreferredSize(
              preferredSize: const Size.fromHeight(1),
              child: Container(color: Colors.grey.shade200, height: 1),
            ),
          ),
          body: Stack(
            children: [
              RefreshIndicator(
                color: primaryColor,
                onRefresh: _handleRefresh,
                child: LayoutBuilder(
                  builder: (context, constraints) => SingleChildScrollView(
                    physics: const AlwaysScrollableScrollPhysics(
                      parent: BouncingScrollPhysics(),
                    ),
                    child: ConstrainedBox(
                      constraints: BoxConstraints(
                        minHeight: constraints.maxHeight,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Top Coupon Code Input Box
                          Container(
                            color: Colors.white,
                            padding: EdgeInsets.all(16.w),
                            child: Row(
                              children: [
                                Expanded(
                                  child: TextField(
                                    controller: _couponController,
                                    textCapitalization:
                                        TextCapitalization.characters,
                                    decoration: InputDecoration(
                                      hintText: 'Enter Coupon Code',
                                      hintStyle: TextStyle(
                                        color: Colors.grey.shade400,
                                        fontSize: 14.sp,
                                      ),
                                      prefixIcon: Icon(
                                        Icons.local_offer_outlined,
                                        color: primaryColor,
                                        size: 19.sp,
                                      ),
                                      contentPadding: EdgeInsets.symmetric(
                                        horizontal: 16.w,
                                        vertical: 12.h,
                                      ),
                                      border: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(
                                          12.w,
                                        ),
                                        borderSide: BorderSide(
                                          color: Colors.grey.shade300,
                                        ),
                                      ),
                                      enabledBorder: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(
                                          12.w,
                                        ),
                                        borderSide: BorderSide(
                                          color: Colors.grey.shade300,
                                        ),
                                      ),
                                      focusedBorder: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(
                                          12.w,
                                        ),
                                        borderSide: BorderSide(
                                          color: primaryColor,
                                          width: 1.5,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                                SizedBox(width: 12.w),
                                ElevatedButton(
                                  onPressed: isLoading
                                      ? null
                                      : () => _applyCoupon(
                                          _couponController.text,
                                        ),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: primaryColor,
                                    foregroundColor: Colors.white,
                                    disabledBackgroundColor: primaryColor
                                        .withValues(alpha: 0.5),
                                    padding: EdgeInsets.symmetric(
                                      vertical: 13.h,
                                      horizontal: 18.w,
                                    ),
                                    elevation: 0,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12.w),
                                    ),
                                  ),
                                  child: Text(
                                    'APPLY',
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 13.sp,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),

                          if (isLoading && _coupons.isEmpty)
                            Padding(
                              padding: EdgeInsets.all(16.w),
                              child: _buildShimmerLoading(),
                            )
                          else if (_coupons.isEmpty)
                            Center(
                              child: Padding(
                                padding: EdgeInsets.symmetric(vertical: 60.h),
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Container(
                                      width: 72.w,
                                      height: 72.w,
                                      decoration: BoxDecoration(
                                        color: lightBg,
                                        shape: BoxShape.circle,
                                      ),
                                      child: Icon(
                                        Icons.local_offer_outlined,
                                        size: 36.sp,
                                        color: primaryColor,
                                      ),
                                    ),
                                    SizedBox(height: 16.h),
                                    Text(
                                      "No coupons available",
                                      style: TextStyle(
                                        fontSize: 16.sp,
                                        color: Colors.grey.shade800,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    SizedBox(height: 6.h),
                                    Text(
                                      "Check back later for exciting offers and discounts!",
                                      style: TextStyle(
                                        fontSize: 13.sp,
                                        color: Colors.grey.shade500,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            )
                          else ...[
                            if (availableCoupons.isNotEmpty) ...[
                              Padding(
                                padding: EdgeInsets.fromLTRB(
                                  16.w,
                                  20.h,
                                  16.w,
                                  10.h,
                                ),
                                child: Text(
                                  'AVAILABLE COUPONS',
                                  style: TextStyle(
                                    fontSize: 12.5.sp,
                                    fontWeight: FontWeight.w800,
                                    color: Colors.grey.shade700,
                                    letterSpacing: 0.6,
                                  ),
                                ),
                              ),
                              Padding(
                                padding: EdgeInsets.symmetric(horizontal: 16.w),
                                child: Column(
                                  children: availableCoupons
                                      .map((c) => _buildCouponCard(c))
                                      .toList()
                                      .animate(interval: 50.ms)
                                      .fade(duration: 400.ms)
                                      .slideY(
                                        begin: 0.1,
                                        end: 0,
                                        curve: Curves.easeOutQuad,
                                      ),
                                ),
                              ),
                            ],
                            if (unavailableCoupons.isNotEmpty) ...[
                              Padding(
                                padding: EdgeInsets.fromLTRB(
                                  16.w,
                                  20.h,
                                  16.w,
                                  10.h,
                                ),
                                child: Text(
                                  'UNAVAILABLE COUPONS',
                                  style: TextStyle(
                                    fontSize: 12.5.sp,
                                    fontWeight: FontWeight.w800,
                                    color: Colors.grey.shade700,
                                    letterSpacing: 0.6,
                                  ),
                                ),
                              ),
                              Padding(
                                padding: EdgeInsets.symmetric(horizontal: 16.w),
                                child: Column(
                                  children: unavailableCoupons
                                      .map((c) => _buildCouponCard(c))
                                      .toList()
                                      .animate(interval: 50.ms)
                                      .fade(duration: 400.ms)
                                      .slideY(
                                        begin: 0.1,
                                        end: 0,
                                        curve: Curves.easeOutQuad,
                                      ),
                                ),
                              ),
                            ],
                          ],

                          SizedBox(height: 40.h),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              if (isLoading && !_isRefreshing)
                Container(
                  color: Colors.black.withValues(alpha: 0.15),
                  child: Center(
                    child: CircularProgressIndicator(color: primaryColor),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}
