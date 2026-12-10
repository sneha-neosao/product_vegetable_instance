import 'package:flutter/material.dart';
import '../../../core/utils/responsive_utils.dart';
import 'package:vegetable_product_app/remote/models/category_model/homePage_model.dart';

/// Pill-style horizontal tab bar matching the pill chips design
class PillTabBar extends StatefulWidget implements PreferredSizeWidget {
  final TabController tabController;
  final List<HomeTabModel> tabs;
  final ValueChanged<int>? onTabChanged;
  final double height;

  const PillTabBar({
    super.key,
    required this.tabController,
    required this.tabs,
    this.onTabChanged,
    this.height = 54.0,
  });

  @override
  Size get preferredSize => Size.fromHeight(height);

  @override
  State<PillTabBar> createState() => _PillTabBarState();
}

class _PillTabBarState extends State<PillTabBar> {
  final ScrollController _scrollController = ScrollController();
  final List<GlobalKey> _tabKeys = [];

  static const Color selectedColor = Color(0xFF45A51F); // Fresh green
  static const Color unselectedTextColor = Color(0xFF1E3A2F); // Dark slate/green
  static const Color unselectedBorderColor = Color(0xFFE2E8F0);

  @override
  void initState() {
    super.initState();
    _initKeys();
    widget.tabController.addListener(_handleTabUpdate);
    widget.tabController.animation?.addListener(_handleAnimationUpdate);
  }

  void _initKeys() {
    _tabKeys.clear();
    _tabKeys.addAll(List.generate(widget.tabs.length, (_) => GlobalKey()));
  }

  @override
  void didUpdateWidget(covariant PillTabBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.tabs.length != oldWidget.tabs.length) {
      _initKeys();
    }
    if (oldWidget.tabController != widget.tabController) {
      oldWidget.tabController.removeListener(_handleTabUpdate);
      oldWidget.tabController.animation?.removeListener(_handleAnimationUpdate);
      widget.tabController.addListener(_handleTabUpdate);
      widget.tabController.animation?.addListener(_handleAnimationUpdate);
    }
  }

  @override
  void dispose() {
    widget.tabController.removeListener(_handleTabUpdate);
    widget.tabController.animation?.removeListener(_handleAnimationUpdate);
    _scrollController.dispose();
    super.dispose();
  }

  void _handleTabUpdate() {
    if (mounted) {
      setState(() {});
      _scrollToTab(widget.tabController.index);
    }
  }

  void _handleAnimationUpdate() {
    if (mounted) {
      setState(() {});
    }
  }

  void _scrollToTab(int index) {
    if (index < 0 || index >= _tabKeys.length) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final currentContext = _tabKeys[index].currentContext;
      if (currentContext != null) {
        Scrollable.ensureVisible(
          currentContext,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeInOut,
          alignment: 0.5,
        );
      }
    });
  }

  Widget _buildTabIcon(HomeTabModel tab, bool isSelected) {
    final iconColor = isSelected ? Colors.white : const Color(0xFF2E7D32);
    final iconUrl = tab.homeIcon;

    if (iconUrl != null && iconUrl.trim().isNotEmpty) {
      return Image.network(
        iconUrl.trim(),
        width: 18.w,
        height: 18.w,
        fit: BoxFit.contain,
        color: iconColor,
        colorBlendMode: BlendMode.srcIn,
        errorBuilder: (_, __, ___) => _buildFallbackIcon(tab.tabName, iconColor),
      );
    }
    return _buildFallbackIcon(tab.tabName, iconColor);
  }

  Widget _buildFallbackIcon(String? name, Color color) {
    final lower = (name ?? '').toLowerCase();
    IconData iconData;
    if (lower.contains('veg')) {
      iconData = Icons.eco_rounded;
    } else if (lower.contains('fruit')) {
      iconData = Icons.apple_rounded;
    } else if (lower.contains('mart') || lower.contains('groc')) {
      iconData = Icons.shopping_basket_rounded;
    } else if (lower.contains('all')) {
      iconData = Icons.grid_view_rounded;
    } else {
      iconData = Icons.category_rounded;
    }
    return Icon(iconData, size: 18.w, color: color);
  }

  @override
  Widget build(BuildContext context) {
    final currentIndex = widget.tabController.index;

    return Container(
      color: Colors.white,
      height: widget.height,
      alignment: Alignment.centerLeft,
      child: SingleChildScrollView(
        controller: _scrollController,
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 6.h),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: List.generate(widget.tabs.length, (index) {
            final tab = widget.tabs[index];
            final isSelected = index == currentIndex;

            return Padding(
              key: _tabKeys[index],
              padding: EdgeInsets.only(right: 8.w),
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: () {
                    widget.tabController.animateTo(index);
                    widget.onTabChanged?.call(index);
                  },
                  borderRadius: BorderRadius.circular(24.w),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    curve: Curves.easeInOut,
                    padding: EdgeInsets.symmetric(
                      horizontal: 16.w,
                      vertical: 8.h,
                    ),
                    decoration: BoxDecoration(
                      color: isSelected ? selectedColor : Colors.white,
                      borderRadius: BorderRadius.circular(24.w),
                      border: Border.all(
                        color: isSelected ? Colors.transparent : unselectedBorderColor,
                        width: 1.0,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        _buildTabIcon(tab, isSelected),
                        SizedBox(width: 8.w),
                        Text(
                          tab.tabName ?? '',
                          style: TextStyle(
                            color: isSelected ? Colors.white : unselectedTextColor,
                            fontSize: 13.5.sp,
                            fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          }),
        ),
      ),
    );
  }
}
