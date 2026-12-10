import 'package:flutter/material.dart';

import 'package:vegetable_product_app/remote/models/vendor_model/vendor_list_model.dart';

class FiltersList extends StatelessWidget {
  final String
  activeFilter; // 'all', 'veg', 'nonveg' (local UI filter for menu items)
  final ValueChanged<String> onFilterChanged;
  final bool showVegNonVegFilter;

  // API-driven sort and food type filters
  final String? activeSortBy;
  final String? activeFoodType;
  final ValueChanged<String?>? onSortChanged;
  final ValueChanged<String?>? onFoodTypeChanged;
  final List<VendorFilterOption> sortOptions;
  final List<VendorFilterOption> foodTypes;

  const FiltersList({
    super.key,
    required this.activeFilter,
    required this.onFilterChanged,
    this.showVegNonVegFilter = true,
    this.activeSortBy,
    this.activeFoodType,
    this.onSortChanged,
    this.onFoodTypeChanged,
    this.sortOptions = const [],
    this.foodTypes = const [],
  });

  @override
  Widget build(BuildContext context) {
    final bool isVegSelected = activeFilter == 'veg';
    final bool isNonVegSelected = activeFilter == 'nonveg';

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: [
              // 1. Veg Filter Chip (local filter for displayed items)
              if (showVegNonVegFilter) ...[
                GestureDetector(
                  onTap: () {
                    onFilterChanged(isVegSelected ? 'all' : 'veg');
                  },
                  child: _buildFilterChip(
                    isSelected: isVegSelected,
                    selectedBorderColor: const Color(0xFF24963F),
                    selectedBgColor: const Color(0xFF24963F).withValues(alpha: 0.05),
                    child: Row(
                      children: [
                        Container(
                          width: 12,
                          height: 12,
                          decoration: BoxDecoration(
                            border: Border.all(
                              color: const Color(0xFF24963F),
                              width: 1.5,
                            ),
                            borderRadius: BorderRadius.circular(3),
                          ),
                          child: const Center(
                            child: CircleAvatar(
                              backgroundColor: Color(0xFF24963F),
                              radius: 3,
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Icon(
                          isVegSelected ? Icons.toggle_on : Icons.toggle_off,
                          color: isVegSelected
                              ? const Color(0xFF24963F)
                              : Colors.grey.shade400,
                          size: 26,
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 8),
              ],

              // 2. Non-Veg Filter Chip (local filter for displayed items)
              if (showVegNonVegFilter) ...[
                GestureDetector(
                  onTap: () {
                    onFilterChanged(isNonVegSelected ? 'all' : 'nonveg');
                  },
                  child: _buildFilterChip(
                    isSelected: isNonVegSelected,
                    selectedBorderColor: const Color(0xFFE43B3F),
                    selectedBgColor: const Color(0xFFE43B3F).withValues(alpha: 0.05),
                    child: Row(
                      children: [
                        Container(
                          width: 12,
                          height: 12,
                          decoration: BoxDecoration(
                            border: Border.all(
                              color: const Color(0xFFE43B3F),
                              width: 1.5,
                            ),
                            borderRadius: BorderRadius.circular(3),
                          ),
                          child: const Center(
                            child: Icon(
                              Icons.circle,
                              color: Color(0xFFE43B3F),
                              size: 9,
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Icon(
                          isNonVegSelected ? Icons.toggle_on : Icons.toggle_off,
                          color: isNonVegSelected
                              ? const Color(0xFFE43B3F)
                              : Colors.grey.shade400,
                          size: 26,
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 8),
              ],

              // 3. Sort Chip (grey when unselected, orange with cross when selected)
              if (onSortChanged != null) ...[
                GestureDetector(
                  onTap: () {
                    _showSortBottomSheet(context);
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: activeSortBy != null
                          ? const Color(0xFFFFF7ED)
                          : Colors.grey.shade100,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: activeSortBy != null
                            ? const Color(0xFFFC8019)
                            : Colors.grey.shade300,
                        width: activeSortBy != null ? 1.2 : 1.0,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.sort_rounded,
                          size: 16,
                          color: activeSortBy != null
                              ? const Color(0xFFFC8019)
                              : Colors.grey.shade700,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          activeSortBy != null
                              ? _sortLabel(activeSortBy!)
                              : 'Sort',
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                            color: activeSortBy != null
                                ? const Color(0xFFFC8019)
                                : Colors.grey.shade800,
                          ),
                        ),
                        const SizedBox(width: 4),
                        if (activeSortBy != null) ...[
                          GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onTap: () {
                              onSortChanged?.call(null);
                            },
                            child: const Padding(
                              padding: EdgeInsets.symmetric(horizontal: 2),
                              child: Icon(
                                Icons.close_rounded,
                                size: 15,
                                color: Color(0xFFFC8019),
                              ),
                            ),
                          ),
                        ] else ...[
                          Icon(
                            Icons.keyboard_arrow_down_rounded,
                            size: 16,
                            color: Colors.grey.shade700,
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ],
            ],
          ),
        );
  }

  String _sortLabel(String key) {
    for (final opt in sortOptions) {
      if (opt.key == key && opt.label != null && opt.label!.isNotEmpty) {
        return opt.label!;
      }
    }
    switch (key.toLowerCase()) {
      case 'price_asc':
      case 'cost_low_high':
      case 'price_low_to_high':
        return 'Price: Low to High';
      case 'price_desc':
      case 'cost_high_low':
      case 'price_high_to_low':
        return 'Price: High to Low';
      case 'rating_desc':
      case 'rating_high_to_low':
        return 'Rating: High to Low';
      case 'rating_asc':
      case 'rating_low_to_high':
        return 'Rating: Low to High';
      default:
        return key;
    }
  }

  void _showSortBottomSheet(BuildContext context) {
    final options = sortOptions.isNotEmpty
        ? sortOptions
        : [
            VendorFilterOption(key: 'rating_desc', label: 'Rating: High to Low'),
            VendorFilterOption(key: 'rating_asc', label: 'Rating: Low to High'),
            VendorFilterOption(key: 'price_asc', label: 'Price: Low to High'),
            VendorFilterOption(key: 'price_desc', label: 'Price: High to Low'),
          ];

    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      backgroundColor: Colors.white,
      builder: (ctx) => SafeArea(
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Sort by',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close_rounded),
                    onPressed: () => Navigator.pop(ctx),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Column(
                children: options.map((sort) {
                  final isSelected = activeSortBy == sort.key;
                  return InkWell(
                    onTap: () {
                      Navigator.pop(ctx);
                      onSortChanged?.call(isSelected ? null : sort.key);
                    },
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            sort.label ?? '',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: isSelected
                                  ? FontWeight.bold
                                  : FontWeight.w500,
                              color: isSelected
                                  ? const Color(0xFFFC8019)
                                  : Colors.black87,
                            ),
                          ),
                          if (isSelected)
                            const Icon(
                              Icons.check_circle_rounded,
                              color: Color(0xFFFC8019),
                              size: 20,
                            ),
                        ],
                      ),
                    ),
                  );
                }).toList(),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFilterChip({
    required Widget child,
    bool isSelected = false,
    Color? selectedBorderColor,
    Color? selectedBgColor,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: isSelected && selectedBgColor != null
            ? selectedBgColor
            : Colors.white,
        border: Border.all(
          color: isSelected && selectedBorderColor != null
              ? selectedBorderColor
              : Colors.grey.shade300,
          width: isSelected ? 1.5 : 1.0,
        ),
        borderRadius: BorderRadius.circular(10),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: child,
    );
  }
}
