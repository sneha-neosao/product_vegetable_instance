import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import '../routes/app_route_path.dart';
import '../core/utils/location_service.dart';
import '../core/utils/profile_image_notifier.dart';
import '../core/utils/responsive_utils.dart';

class CustomHomeAppBar extends StatelessWidget implements PreferredSizeWidget {
  final PreferredSizeWidget? bottom;
  final bool showFoodFilters;
  final VoidCallback? onFilterTap;
  final String activeFilter;
  final TextEditingController? searchController;
  final ValueChanged<String>? onSearchChanged;
  final VoidCallback? onSearchClear;
  final String? searchHintText;
  final bool showSearch;
  final Color? backgroundColor;

  const CustomHomeAppBar({
    super.key,
    this.bottom,
    this.showFoodFilters = false,
    this.onFilterTap,
    this.activeFilter = 'all',
    this.searchController,
    this.onSearchChanged,
    this.onSearchClear,
    this.searchHintText,
    this.showSearch = true,
    this.backgroundColor,
  });

  @override
  Widget build(BuildContext context) {
    return AppBar(
      systemOverlayStyle: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.dark,
        statusBarBrightness: Brightness.light,
      ),
      backgroundColor: backgroundColor ?? Colors.transparent,
      scrolledUnderElevation: 0,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      titleSpacing: 14.w,
      automaticallyImplyLeading: false,
      toolbarHeight: 56.h,
      title: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          context.push(AppRoutePath.selectLocation);
        },
        child: Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Icon(
              Icons.location_on,
              color: const Color(0xFFFE7E1C),
              size: 26.sp,
            ),
            SizedBox(width: 8.w),
            Flexible(
              child: ValueListenableBuilder<LocationState?>(
                valueListenable: locationService.locationNotifier,
                builder: (context, locationState, child) {
                  final address = (locationState?.address.isNotEmpty ?? false)
                      ? locationState!.address
                      : 'Fetching location...';
                  return Text(
                    address,
                    style: TextStyle(
                      color: const Color(0xFF1E2022),
                      fontSize: 14.5.sp,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.2,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  );
                },
              ),
            ),
            SizedBox(width: 4.w),
            Icon(
              Icons.arrow_drop_down,
              color: const Color(0xFF1E2022),
              size: 22.sp,
            ),
          ],
        ),
      ),
      actions: [
        Padding(
          padding: EdgeInsets.only(right: 14.w),
          child: GestureDetector(
            onTap: () => context.push(AppRoutePath.profile),
            child: ValueListenableBuilder<String?>(
              valueListenable: profileImageNotifier,
              builder: (context, imagePath, _) {
                final hasImage = imagePath != null && imagePath.isNotEmpty;
                return Container(
                  width: 38.w,
                  height: 38.w,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.08),
                        blurRadius: 6,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: hasImage
                      ? ClipOval(
                          child: imagePath.startsWith('http')
                              ? Image.network(
                                  imagePath,
                                  width: 38.w,
                                  height: 38.w,
                                  fit: BoxFit.cover,
                                  errorBuilder: (_, __, ___) => Icon(
                                    Icons.person,
                                    size: 22.sp,
                                    color: const Color(0xFFFE7E1C),
                                  ),
                                )
                              : Image.file(
                                  File(imagePath),
                                  width: 38.w,
                                  height: 38.w,
                                  fit: BoxFit.cover,
                                  errorBuilder: (_, __, ___) => Icon(
                                    Icons.person,
                                    size: 22.sp,
                                    color: const Color(0xFFFE7E1C),
                                  ),
                                ),
                        )
                      : Center(
                          child: Icon(
                            Icons.person,
                            color: const Color(0xFFFE7E1C),
                            size: 22.sp,
                          ),
                        ),
                );
              },
            ),
          ),
        ),
      ],
      bottom: (!showSearch && bottom == null)
          ? null
          : PreferredSize(
              preferredSize: Size.fromHeight(
                (showSearch ? 52.h : 0) + (bottom?.preferredSize.height ?? 0),
              ),
              child: Column(
                children: [
                  if (showSearch)
                    Padding(
                      padding: EdgeInsets.only(left: 16.w, right: 16.w, bottom: 12.h),
                      child: Row(
                        children: [
                          Expanded(
                            child: Container(
                              height: 40.h,
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(20.h),
                                border: Border.all(
                                  color: Colors.grey.shade300,
                                  width: 1.w,
                                ),
                              ),
                              clipBehavior: Clip.antiAlias,
                              child: Row(
                                children: [
                                  Expanded(
                                    child: TextField(
                                      controller: searchController,
                                      onChanged: onSearchChanged,
                                      decoration: InputDecoration(
                                        hintText: searchHintText ?? 'Search for ',
                                        hintStyle: TextStyle(
                                          color: Colors.grey.shade500,
                                          fontSize: 14.sp,
                                        ),
                                        suffixIcon: (searchController != null &&
                                                searchController!.text.isNotEmpty)
                                            ? GestureDetector(
                                                onTap: onSearchClear,
                                                child: Icon(
                                                  Icons.clear,
                                                  color: Colors.grey.shade500,
                                                  size: 18.w,
                                                ),
                                              )
                                            : null,
                                        border: InputBorder.none,
                                        contentPadding: EdgeInsets.only(
                                          left: 16.w,
                                          right: 8.w,
                                          bottom: 10.h,
                                        ),
                                      ),
                                    ),
                                  ),
                                  Container(
                                    height: double.infinity,
                                    padding: EdgeInsets.symmetric(horizontal: 10.w),
                                    decoration: const BoxDecoration(
                                      color: Color(0xFFFC8019),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(
                                          Icons.search,
                                          color: Colors.white,
                                          size: 18.w,
                                        ),
                                        SizedBox(width: 4.w),
                                        Text(
                                          'Search',
                                          style: TextStyle(
                                            color: Colors.white,
                                            fontWeight: FontWeight.bold,
                                            fontSize: 14.sp,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  /*
                  if (showFoodFilters) ...[
                    SizedBox(width: 8.w),
                    GestureDetector(
                      onTap: onFilterTap,
                      child: Container(
                        height: 40.h,
                        padding: EdgeInsets.symmetric(horizontal: 6.w),
                        constraints: BoxConstraints(minWidth: 54.w),
                        decoration: BoxDecoration(
                          color: activeFilter == 'veg'
                              ? const Color(0xFF0F8A5F).withValues(alpha: 0.06)
                              : activeFilter == 'nonveg'
                              ? const Color(0xFFE43B3F).withValues(alpha: 0.06)
                              : Colors.white,
                          borderRadius: BorderRadius.circular(10.w),
                          border: Border.all(
                            color: activeFilter == 'veg'
                                ? const Color(0xFF0F8A5F)
                                : activeFilter == 'nonveg'
                                ? const Color(0xFFE43B3F)
                                : Colors.grey.shade300,
                            width: 1.5,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.04),
                              blurRadius: 4,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              activeFilter == 'nonveg' ? 'NON-VEG' : 'VEG',
                              style: TextStyle(
                                fontSize: 9.sp,
                                fontWeight: FontWeight.w900,
                                color: activeFilter == 'veg'
                                    ? const Color(0xFF0F8A5F)
                                    : activeFilter == 'nonveg'
                                    ? const Color(0xFFE43B3F)
                                    : Colors.grey.shade700,
                                letterSpacing: 0.5,
                              ),
                            ),
                            SizedBox(height: 3.h),
                            _buildToggleSwitchSymbol(activeFilter),
                          ],
                        ),
                      ),
                    ),
                  ],
                  */
                  if (bottom != null) bottom!,
                ],
              ),
            ),
    );
  }

  @override
  Size get preferredSize =>
      Size.fromHeight((showSearch ? 108.h : 56.h) + (bottom?.preferredSize.height ?? 0));
}
