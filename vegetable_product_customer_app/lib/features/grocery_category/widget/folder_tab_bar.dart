import 'package:flutter/material.dart';
import '../../../core/utils/responsive_utils.dart';
import 'package:vegetable_product_app/remote/models/category_model/homePage_model.dart';

/// Custom painter for folder-shaped active tab with curved shoulders
class FolderTabPainter extends CustomPainter {
  final Color fillColor;
  final Color borderColor;
  final double borderWidth;
  final double flare;
  final double topRadius;
  final double bottomRadius;

  const FolderTabPainter({
    this.fillColor = Colors.white,
    this.borderColor = const Color(0xFFD4D7DC),
    this.borderWidth = 1.2,
    this.flare = 8.0,
    this.topRadius = 12.0,
    this.bottomRadius = 8.0,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // Fill Path (closed along bottom to cover baseline)
    final fillPath = Path();
    fillPath.moveTo(0, h);
    fillPath.cubicTo(
      flare * 0.45, h,
      flare, h - bottomRadius * 0.45,
      flare, h - bottomRadius,
    );
    fillPath.lineTo(flare, topRadius);
    fillPath.quadraticBezierTo(flare, 0, flare + topRadius, 0);
    fillPath.lineTo(w - flare - topRadius, 0);
    fillPath.quadraticBezierTo(w - flare, 0, w - flare, topRadius);
    fillPath.lineTo(w - flare, h - bottomRadius);
    fillPath.cubicTo(
      w - flare, h - bottomRadius * 0.45,
      w - flare * 0.45, h,
      w, h,
    );
    fillPath.lineTo(0, h);
    fillPath.close();

    final fillPaint = Paint()
      ..color = fillColor
      ..style = PaintingStyle.fill;
    canvas.drawPath(fillPath, fillPaint);

    // Stroke Path (open along bottom so active tab blends seamlessly with content below)
    final strokePath = Path();
    strokePath.moveTo(0, h);
    strokePath.cubicTo(
      flare * 0.45, h,
      flare, h - bottomRadius * 0.45,
      flare, h - bottomRadius,
    );
    strokePath.lineTo(flare, topRadius);
    strokePath.quadraticBezierTo(flare, 0, flare + topRadius, 0);
    strokePath.lineTo(w - flare - topRadius, 0);
    strokePath.quadraticBezierTo(w - flare, 0, w - flare, topRadius);
    strokePath.lineTo(w - flare, h - bottomRadius);
    strokePath.cubicTo(
      w - flare, h - bottomRadius * 0.45,
      w - flare * 0.45, h,
      w, h,
    );

    final strokePaint = Paint()
      ..color = borderColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = borderWidth
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    canvas.drawPath(strokePath, strokePaint);
  }

  @override
  bool shouldRepaint(covariant FolderTabPainter oldDelegate) {
    return oldDelegate.fillColor != fillColor ||
        oldDelegate.borderColor != borderColor ||
        oldDelegate.borderWidth != borderWidth ||
        oldDelegate.flare != flare ||
        oldDelegate.topRadius != topRadius ||
        oldDelegate.bottomRadius != bottomRadius;
  }
}

/// Swiggy-like folder tab bar with circular category icons
class FolderTabBar extends StatefulWidget implements PreferredSizeWidget {
  final TabController tabController;
  final List<HomeTabModel> tabs;
  final ValueChanged<int>? onTabChanged;
  final double height;
  final double? tabWidth;

  const FolderTabBar({
    super.key,
    required this.tabController,
    required this.tabs,
    this.onTabChanged,
    this.height = 64.0,
    this.tabWidth,
  });

  @override
  Size get preferredSize => Size.fromHeight(height);

  @override
  State<FolderTabBar> createState() => _FolderTabBarState();
}

class _FolderTabBarState extends State<FolderTabBar> {
  final ScrollController _scrollController = ScrollController();
  final List<GlobalKey> _tabKeys = [];

  @override
  void initState() {
    super.initState();
    _tabKeys.addAll(List.generate(widget.tabs.length, (_) => GlobalKey()));
    widget.tabController.addListener(_handleTabUpdate);
  }

  @override
  void didUpdateWidget(covariant FolderTabBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.tabs.length != _tabKeys.length) {
      _tabKeys.clear();
      _tabKeys.addAll(List.generate(widget.tabs.length, (_) => GlobalKey()));
    }
    if (oldWidget.tabController != widget.tabController) {
      oldWidget.tabController.removeListener(_handleTabUpdate);
      widget.tabController.addListener(_handleTabUpdate);
    }
  }

  @override
  void dispose() {
    widget.tabController.removeListener(_handleTabUpdate);
    _scrollController.dispose();
    super.dispose();
  }

  void _handleTabUpdate() {
    if (mounted) {
      setState(() {});
      _scrollToActiveTab(widget.tabController.index);
    }
  }

  void _scrollToActiveTab(int index) {
    if (index >= 0 && index < _tabKeys.length) {
      final keyContext = _tabKeys[index].currentContext;
      if (keyContext != null) {
        Scrollable.ensureVisible(
          keyContext,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeInOut,
          alignment: 0.3,
        );
      }
    }
  }

  double _calculateTabWidth(BuildContext context) {
    if (widget.tabWidth != null) {
      return widget.tabWidth!;
    }
    final screenWidth = MediaQuery.of(context).size.width;
    final totalTabs = widget.tabs.length;
    if (totalTabs == 0) return 90.w;

    if (totalTabs <= 4) {
      // Divide screen width equally so all tab folders have the exact same width
      return screenWidth / totalTabs;
    } else {
      // For 5+ tabs, show uniform tabs with consistent equal width (~3.5 tabs visible on screen)
      return (screenWidth / 3.5).clamp(88.w, 110.w);
    }
  }

  @override
  Widget build(BuildContext context) {
    final selectedIndex = widget.tabController.index;
    final tabWidth = _calculateTabWidth(context);
    final totalTabs = widget.tabs.length;
    final isScrollable = totalTabs > 4;

    return SizedBox(
      height: widget.height,
      width: double.infinity,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          // Baseline separator line under all tabs
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: Container(
              height: 1,
              color: const Color(0xFFDCDFE4),
            ),
          ),

          // Horizontal scrollable tabs with identical folder width
          Positioned.fill(
            child: SingleChildScrollView(
              controller: _scrollController,
              scrollDirection: Axis.horizontal,
              physics: isScrollable
                  ? const BouncingScrollPhysics()
                  : const ClampingScrollPhysics(),
              padding: isScrollable
                  ? EdgeInsets.symmetric(horizontal: 4.w)
                  : EdgeInsets.zero,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: List.generate(widget.tabs.length, (index) {
                  final isSelected = (index == selectedIndex);
                  final tab = widget.tabs[index];

                  return GestureDetector(
                    key: _tabKeys[index],
                    behavior: HitTestBehavior.opaque,
                    onTap: () {
                      widget.tabController.animateTo(index);
                      widget.onTabChanged?.call(index);
                    },
                    child: isSelected
                        ? _buildActiveTab(tab, tabWidth)
                        : _buildInactiveTab(tab, tabWidth),
                  );
                }),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActiveTab(HomeTabModel tab, double width) {
    final flare = 8.w;
    final topR = 12.w;
    final bottomR = 8.w;

    return SizedBox(
      width: width,
      height: widget.height,
      child: CustomPaint(
        painter: FolderTabPainter(
          fillColor: Colors.white,
          borderColor: const Color(0xFFD4D7DC),
          borderWidth: 1.2,
          flare: flare,
          topRadius: topR,
          bottomRadius: bottomR,
        ),
        child: Container(
          height: widget.height,
          padding: EdgeInsets.only(
            left: flare + 2.w,
            right: flare + 2.w,
            top: 6.h,
            bottom: 5.h,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 28.w,
                height: 28.w,
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                ),
                clipBehavior: Clip.antiAlias,
                child: (tab.homeIcon != null && tab.homeIcon!.isNotEmpty)
                    ? Image.network(
                        tab.homeIcon!,
                        width: 28.w,
                        height: 28.w,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) =>
                            Icon(Icons.category, size: 24.w, color: Colors.grey),
                      )
                    : Icon(Icons.category, size: 24.w, color: Colors.grey),
              ),
              SizedBox(height: 3.h),
              Text(
                tab.tabName ?? '',
                style: TextStyle(
                  color: const Color(0xFF1E2022),
                  fontSize: 12.5.sp,
                  fontWeight: FontWeight.w800,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildInactiveTab(HomeTabModel tab, double width) {
    return SizedBox(
      width: width,
      height: widget.height,
      child: Align(
        alignment: Alignment.bottomCenter,
        child: Container(
          width: width - 4.w,
          height: widget.height - 7.h,
          margin: EdgeInsets.only(
            bottom: 1.0, // sits directly on baseline
          ),
          padding: EdgeInsets.symmetric(horizontal: 2.w, vertical: 5.h),
          decoration: BoxDecoration(
            color: const Color(0xFFF1F3F6),
            borderRadius: BorderRadius.only(
              topLeft: Radius.circular(12.w),
              topRight: Radius.circular(12.w),
            ),
            border: Border(
              top: BorderSide(color: const Color(0xFFE2E5EA), width: 0.8),
              left: BorderSide(color: const Color(0xFFE2E5EA), width: 0.8),
              right: BorderSide(color: const Color(0xFFE2E5EA), width: 0.8),
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 26.w,
                height: 26.w,
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                ),
                clipBehavior: Clip.antiAlias,
                child: (tab.homeIcon != null && tab.homeIcon!.isNotEmpty)
                    ? Image.network(
                        tab.homeIcon!,
                        width: 26.w,
                        height: 26.w,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) =>
                            Icon(Icons.category, size: 22.w, color: Colors.grey),
                      )
                    : Icon(Icons.category, size: 22.w, color: Colors.grey),
              ),
              SizedBox(height: 3.h),
              Text(
                tab.tabName ?? '',
                style: TextStyle(
                  color: const Color(0xFF6B7280),
                  fontSize: 12.sp,
                  fontWeight: FontWeight.w500,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
