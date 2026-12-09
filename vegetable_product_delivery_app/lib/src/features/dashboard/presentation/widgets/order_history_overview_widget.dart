import 'package:vegetable_product_delivery_app/src/routes/app_route_path.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:shimmer/shimmer.dart';

class OrderHistoryOverviewWidget extends StatelessWidget {
  final int? deliveredCount;
  final int? pendingCount;
  final int? cancelledCount;

  const OrderHistoryOverviewWidget({
    super.key,
    this.deliveredCount,
    this.pendingCount,
    this.cancelledCount,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _buildShortcutCard(
            title: 'drawer_delivered'.tr(),
            count: deliveredCount,
            icon: Icons.check_circle_rounded,
            color: const Color(0xFF188510),
            bgColor: const Color(0xFFE8F5E9),
            onTap: () {},
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _buildShortcutCard(
            title: 'drawer_pending'.tr(),
            count: pendingCount,
            icon: Icons.hourglass_top_rounded,
            color: Colors.orange.shade800,
            bgColor: Colors.orange.shade50,
            onTap: () {},
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _buildShortcutCard(
            title: 'drawer_cancelled'.tr(),
            count: cancelledCount,
            icon: Icons.cancel_rounded,
            color: const Color(0xFFE62222),
            bgColor: const Color(0xFFFFEBEE),
            onTap: () {},
          ),
        ),
      ],
    );
  }

  Widget _buildShortcutCard({
    required String title,
    required IconData icon,
    required Color color,
    required Color bgColor,
    required VoidCallback onTap,
    int? count,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          children: [
            Icon(icon, color: color, size: 24),
            const SizedBox(height: 4),
            count != null
                ? Text(
                    '$count',
                    style: TextStyle(
                      color: color,
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                    ),
                  )
                : Shimmer.fromColors(
                    baseColor: color.withValues(alpha: 0.2),
                    highlightColor: Colors.white,
                    child: Container(
                      width: 22,
                      height: 22,
                      decoration: BoxDecoration(
                        color: color.withValues(alpha: 0.3),
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
            const SizedBox(height: 2),
            Text(
              title,
              style: TextStyle(
                color: color,
                fontSize: 11,
                fontWeight: FontWeight.bold,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }
}
