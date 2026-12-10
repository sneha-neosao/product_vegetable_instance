import 'dart:ui';
import 'package:flutter/material.dart';
import '../../../core/utils/responsive_utils.dart';
import 'package:vegetable_product_app/remote/models/vendor_model/vendor_list_model.dart';

class GlowyGlassyTag extends StatelessWidget {
  final ProductTagModel tag;

  const GlowyGlassyTag({
    super.key,
    required this.tag,
  });

  /// Safely converts a hex string (e.g. "#f43f5e" or "f43f5e") to a Flutter Color.
  static Color parseHexColor(String? hexString, {Color fallback = const Color(0xFFF43F5E)}) {
    if (hexString == null || hexString.trim().isEmpty) return fallback;
    String hex = hexString.replaceAll('#', '').trim();
    if (hex.length == 6) {
      hex = 'FF$hex';
    } else if (hex.length == 3) {
      // Shorthand hex e.g. #f43
      hex = 'FF${hex[0]}${hex[0]}${hex[1]}${hex[1]}${hex[2]}${hex[2]}';
    }
    final val = int.tryParse(hex, radix: 16);
    return val != null ? Color(val) : fallback;
  }

  @override
  Widget build(BuildContext context) {
    final tagName = tag.tagName?.trim();
    if (tagName == null || tagName.isEmpty) {
      return const SizedBox.shrink();
    }

    final Color baseColor = parseHexColor(tag.colorCode);

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16.w),
        // Neon / luminous glow shadows using the API tag color
        boxShadow: [
          BoxShadow(
            color: baseColor.withValues(alpha: 0.55),
            blurRadius: 8,
            spreadRadius: 1,
            offset: const Offset(0, 2),
          ),
          BoxShadow(
            color: baseColor.withValues(alpha: 0.25),
            blurRadius: 14,
            spreadRadius: 2,
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16.w),
        child: BackdropFilter(
          // Frosted glass blur effect over the food image
          filter: ImageFilter.blur(sigmaX: 8, sigmaY: 8),
          child: Container(
            padding: EdgeInsets.symmetric(horizontal: 7.w, vertical: 3.h),
            decoration: BoxDecoration(
              // Translucent glassy gradient tint with API color
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  baseColor.withValues(alpha: 0.70),
                  baseColor.withValues(alpha: 0.45),
                ],
              ),
              borderRadius: BorderRadius.circular(16.w),
              // Crisp frosted-glass light edge border
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.65),
                width: 0.9.w,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                // Glowing glass bead
                Container(
                  width: 4.5.w,
                  height: 4.5.w,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.white,
                    boxShadow: [
                      BoxShadow(
                        color: Colors.white.withValues(alpha: 0.9),
                        blurRadius: 4,
                        spreadRadius: 1,
                      ),
                    ],
                  ),
                ),
                SizedBox(width: 4.w),
                // Tag Name text with soft drop shadow for readability
                Flexible(
                  child: Text(
                    tagName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 9.5.sp,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.3,
                      height: 1.1,
                      shadows: [
                        Shadow(
                          color: Colors.black.withValues(alpha: 0.45),
                          blurRadius: 3,
                          offset: const Offset(0, 1),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
