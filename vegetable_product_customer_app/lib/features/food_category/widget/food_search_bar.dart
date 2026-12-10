import 'package:flutter/material.dart';
import '../../../../core/utils/responsive_utils.dart';

class FoodSearchBar extends StatelessWidget {
  final TextEditingController? controller;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final VoidCallback? onClear;
  final VoidCallback? onTap;
  final String? hintText;
  final bool autofocus;
  final bool readOnly;

  final FocusNode? focusNode;
  final TextInputAction? textInputAction;

  const FoodSearchBar({
    super.key,
    this.controller,
    this.focusNode,
    this.textInputAction,
    this.onChanged,
    this.onSubmitted,
    this.onClear,
    this.onTap,
    this.hintText,
    this.autofocus = false,
    this.readOnly = false,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 8.h),
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: Container(
          height: 48.h,
          decoration: BoxDecoration(
            color: Colors.grey.shade50,
            borderRadius: BorderRadius.circular(12.w),
            border: Border.all(
              color: Colors.grey.shade300,
              width: 1.w,
            ),
          ),
          child: TextField(
            controller: controller,
            focusNode: focusNode,
            autofocus: autofocus,
            readOnly: readOnly,
            textInputAction: textInputAction ?? TextInputAction.search,
            onTap: onTap,
            onChanged: onChanged,
            onSubmitted: onSubmitted,
            decoration: InputDecoration(
              hintText: hintText ?? 'Search restaurants, dishes...',
              hintStyle: TextStyle(
                color: Colors.grey.shade500,
                fontSize: 14.sp,
              ),
              prefixIcon: Icon(
                Icons.search,
                color: Colors.grey.shade500,
                size: 20.w,
              ),
              suffixIcon: (controller != null && controller!.text.isNotEmpty)
                  ? GestureDetector(
                      onTap: onClear,
                      child: Icon(
                        Icons.clear,
                        color: Colors.grey.shade500,
                        size: 18.w,
                      ),
                    )
                  : null,
              border: InputBorder.none,
              contentPadding: EdgeInsets.symmetric(
                horizontal: 12.w,
                vertical: 12.h,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
