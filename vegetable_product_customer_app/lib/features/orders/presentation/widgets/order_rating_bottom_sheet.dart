import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../bloc/order_rating_bloc.dart';
import '../../bloc/order_rating_event.dart';
import '../../bloc/order_rating_state.dart';
import '../../../../config/injector_conf.dart';
import '../../../../core/utils/responsive_utils.dart';
import '../../../../core/utils/snackbar_utils.dart';

class OrderRatingBottomSheet extends StatefulWidget {
  final String orderUuId;
  final int orderId;
  final String? title;
  final double initialRating;
  final String? initialReview;
  final bool isFood;
  final ValueChanged<double>? onRatingSubmitted;

  const OrderRatingBottomSheet({
    super.key,
    required this.orderUuId,
    required this.orderId,
    this.title,
    this.initialRating = 0.0,
    this.initialReview,
    this.isFood = false,
    this.onRatingSubmitted,
  });

  static Future<double?> show({
    required BuildContext context,
    required String orderUuId,
    required int orderId,
    String? title,
    double initialRating = 0.0,
    String? initialReview,
    bool isFood = false,
    ValueChanged<double>? onRatingSubmitted,
  }) {
    return showModalBottomSheet<double>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => BlocProvider(
        create: (_) => getIt<OrderRatingBloc>(),
        child: OrderRatingBottomSheet(
          orderUuId: orderUuId,
          orderId: orderId,
          title: title,
          initialRating: initialRating,
          initialReview: initialReview,
          isFood: isFood,
          onRatingSubmitted: onRatingSubmitted,
        ),
      ),
    );
  }

  @override
  State<OrderRatingBottomSheet> createState() => _OrderRatingBottomSheetState();
}

class _OrderRatingBottomSheetState extends State<OrderRatingBottomSheet> {
  late double _rating;
  late final TextEditingController _reviewController;

  @override
  void initState() {
    super.initState();
    _rating = widget.initialRating;
    _reviewController = TextEditingController(text: widget.initialReview ?? '');
  }

  @override
  void dispose() {
    _reviewController.dispose();
    super.dispose();
  }

  String _getRatingLabel(double rating) {
    if (rating >= 5) return 'Excellent! 🤩';
    if (rating >= 4) return 'Good 😊';
    if (rating >= 3) return 'Okay 😐';
    if (rating >= 2) return 'Bad 🙁';
    if (rating >= 1) return 'Terrible 😞';
    return 'Tap a star to rate';
  }

  @override
  Widget build(BuildContext context) {
    final primaryColor =
        widget.isFood ? const Color(0xFFFC8019) : const Color(0xFF2E7D32);

    return BlocConsumer<OrderRatingBloc, OrderRatingState>(
      listener: (context, state) {
        if (state is OrderRatingSuccess) {
          widget.onRatingSubmitted?.call(state.rating);
          Navigator.of(context).pop(state.rating);
          SnackbarUtils.showSuccessSnackbar(
            context,
            state.response.message.isNotEmpty
                ? state.response.message
                : 'Order rating submitted successfully!',
          );
        } else if (state is OrderRatingError) {
          SnackbarUtils.showErrorSnackbar(context, state.message);
        }
      },
      builder: (context, state) {
        final isSubmitting = state is OrderRatingSubmitting;
        final canSubmit = _rating > 0 && !isSubmitting;

        return Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(context).viewInsets.bottom,
          ),
          child: Container(
            decoration: const BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
            ),
            padding: EdgeInsets.fromLTRB(20.w, 12.h, 20.w, 24.h),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Top Drag Handle
                  Center(
                    child: Container(
                      width: 40.w,
                      height: 4.h,
                      decoration: BoxDecoration(
                        color: Colors.grey.shade300,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  SizedBox(height: 16.h),

                  // Header
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Rate Order Experience',
                        style: TextStyle(
                          fontSize: 18.sp,
                          fontWeight: FontWeight.w700,
                          color: const Color(0xFF0F172A),
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close_rounded, size: 20),
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(),
                        onPressed: isSubmitting
                            ? null
                            : () => Navigator.of(context).pop(),
                      ),
                    ],
                  ),
                  SizedBox(height: 16.h),

                  // Order Summary Card
                  Container(
                    padding: EdgeInsets.all(12.w),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF8FAFC),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xFFE2E8F0)),
                    ),
                    child: Row(
                      children: [
                        Container(
                          padding: EdgeInsets.all(8.w),
                          decoration: BoxDecoration(
                            color: primaryColor.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Icon(
                            widget.isFood
                                ? Icons.restaurant_rounded
                                : Icons.shopping_bag_outlined,
                            color: primaryColor,
                            size: 20.w,
                          ),
                        ),
                        SizedBox(width: 12.w),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                widget.title != null && widget.title!.isNotEmpty
                                    ? widget.title!
                                    : 'Order #${widget.orderId}',
                                style: TextStyle(
                                  fontSize: 14.sp,
                                  fontWeight: FontWeight.w700,
                                  color: const Color(0xFF1E293B),
                                ),
                              ),
                              SizedBox(height: 2.h),
                              Text(
                                'Order #${widget.orderId}',
                                style: TextStyle(
                                  fontSize: 12.sp,
                                  color: const Color(0xFF64748B),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  SizedBox(height: 20.h),

                  // Rating Container
                  Container(
                    width: double.infinity,
                    padding: EdgeInsets.all(14.w),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF8FAFC),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: const Color(0xFFE2E8F0)),
                    ),
                    child: Column(
                      children: [
                        Text(
                          'How was your overall order experience?',
                          style: TextStyle(
                            fontSize: 13.sp,
                            fontWeight: FontWeight.w600,
                            color: const Color(0xFF334155),
                          ),
                        ),
                        SizedBox(height: 14.h),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: List.generate(5, (index) {
                            final starValue = index + 1.0;
                            final isFilled = _rating >= starValue;
                            return GestureDetector(
                              onTap: isSubmitting
                                  ? null
                                  : () => setState(() => _rating = starValue),
                              child: Padding(
                                padding: EdgeInsets.symmetric(horizontal: 6.w),
                                child: Icon(
                                  isFilled
                                      ? Icons.star_rounded
                                      : Icons.star_outline_rounded,
                                  size: 38.w,
                                  color: isFilled
                                      ? const Color(0xFFF59E0B)
                                      : const Color(0xFFCBD5E1),
                                ),
                              ),
                            );
                          }),
                        ),
                        SizedBox(height: 8.h),
                        Text(
                          _getRatingLabel(_rating),
                          style: TextStyle(
                            fontSize: 13.sp,
                            fontWeight: FontWeight.w600,
                            color: _rating > 0
                                ? const Color(0xFFD97706)
                                : const Color(0xFF94A3B8),
                          ),
                        ),
                      ],
                    ),
                  ),
                  SizedBox(height: 16.h),

                  // Review Text Field
                  Text(
                    'Write a review (optional)',
                    style: TextStyle(
                      fontSize: 13.sp,
                      fontWeight: FontWeight.w600,
                      color: const Color(0xFF334155),
                    ),
                  ),
                  SizedBox(height: 8.h),
                  TextField(
                    controller: _reviewController,
                    enabled: !isSubmitting,
                    maxLines: 3,
                    decoration: InputDecoration(
                      hintText: 'Share what you liked or how we can improve...',
                      hintStyle: TextStyle(
                        fontSize: 12.5.sp,
                        color: Colors.grey.shade400,
                      ),
                      filled: true,
                      fillColor: const Color(0xFFF8FAFC),
                      contentPadding: EdgeInsets.all(12.w),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide:
                            const BorderSide(color: Color(0xFFE2E8F0)),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(color: primaryColor, width: 1.5),
                      ),
                    ),
                  ),
                  SizedBox(height: 20.h),

                  // Submit Button
                  SizedBox(
                    width: double.infinity,
                    height: 48.h,
                    child: ElevatedButton(
                      onPressed: canSubmit
                          ? () {
                              context.read<OrderRatingBloc>().add(
                                    SubmitOrderRatingEvent(
                                      orderUuId: widget.orderUuId,
                                      rating: _rating,
                                      review: _reviewController.text.trim(),
                                      isFood: widget.isFood,
                                    ),
                                  );
                            }
                          : null,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: primaryColor,
                        disabledBackgroundColor: Colors.grey.shade300,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: isSubmitting
                          ? SizedBox(
                              width: 22.w,
                              height: 22.w,
                              child: const CircularProgressIndicator(
                                strokeWidth: 2.5,
                                color: Colors.white,
                              ),
                            )
                          : Text(
                              'Submit Rating',
                              style: TextStyle(
                                fontSize: 15.sp,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
