import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:vegetable_product_app/config/injector_conf.dart';
import 'package:vegetable_product_app/core/utils/location_service.dart';
import 'package:vegetable_product_app/core/utils/logger.dart';
import 'package:vegetable_product_app/core/utils/responsive_utils.dart';
import 'package:vegetable_product_app/features/cart/bloc/cart_bloc.dart';
import 'package:vegetable_product_app/features/cart/bloc/cart_state.dart';
import 'package:vegetable_product_app/features/cart/bloc/food_cart_bloc.dart';
import 'package:vegetable_product_app/remote/datasource/auth_remote_datasource.dart';
import 'package:vegetable_product_app/features/restaurant_details/domain/usecase/restaurant_details_usecases.dart';
import 'package:vegetable_product_app/remote/models/vendor_model/vendor_list_model.dart' as list_model;
import 'package:vegetable_product_app/remote/models/vendor_model/vendor_item_details_model.dart' as detail_model;
import 'package:vegetable_product_app/remote/models/cart_model/cart_model.dart' as cart_model;
import 'package:vegetable_product_app/remote/models/vendor_model/web_vendor_search_response_model.dart' as web_model;
import 'package:vegetable_product_app/widgets/shimmer_placeholder.dart';
import '../../cart/bloc/cart_event.dart';
import '../../cart/presentation/widgets/cart_conflict_dialog.dart';
import '../../food_category/widget/veg_nonveg_filter.dart';
import '../../../core/utils/network_images.dart';

class CustomizationBottomSheet extends StatefulWidget {
  final dynamic item; // Can be VendorItemModel, VendorItemDetailsData, WebVendorItem, CartItem, or CartVendorItem
  final int? vendorId;
  final Function(int quantity, List<int> addonIds, List<Map<String, dynamic>> addonData) onAdd;
  final int initialQuantity;
  final List<int>? initialSelectedAddonIds;
  final String? submitButtonText;
  final VoidCallback? onStartLoading;

  const CustomizationBottomSheet({
    super.key,
    required this.item,
    this.vendorId,
    required this.onAdd,
    this.initialQuantity = 1,
    this.initialSelectedAddonIds,
    this.submitButtonText,
    this.onStartLoading,
  });

  static void show(
    BuildContext context, {
    required dynamic item,
    int? vendorId,
    required Function(int quantity, List<int> addonIds, List<Map<String, dynamic>> addonData) onAdd,
    int initialQuantity = 1,
    List<int>? initialSelectedAddonIds,
    String? submitButtonText,
    VoidCallback? onStartLoading,
  }) {
    FoodCartBloc? foodCartBloc;
    CartBloc? cartBloc;
    try {
      foodCartBloc = context.read<FoodCartBloc>();
    } catch (_) {}
    try {
      cartBloc = context.read<CartBloc>();
    } catch (_) {}
    foodCartBloc ??= getIt<FoodCartBloc>();
    cartBloc ??= getIt<CartBloc>();

    showModalBottomSheet(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) {
        Widget child = CustomizationBottomSheet(
          item: item,
          vendorId: vendorId,
          onAdd: onAdd,
          initialQuantity: initialQuantity,
          initialSelectedAddonIds: initialSelectedAddonIds,
          submitButtonText: submitButtonText,
          onStartLoading: onStartLoading,
        );

        if (foodCartBloc != null) {
          child = BlocProvider<FoodCartBloc>.value(
            value: foodCartBloc,
            child: child,
          );
        }
        if (cartBloc != null && !identical(cartBloc, foodCartBloc)) {
          child = BlocProvider<CartBloc>.value(
            value: cartBloc,
            child: child,
          );
        }
        return child;
      },
    );
  }

  @override
  State<CustomizationBottomSheet> createState() => _CustomizationBottomSheetState();
}

class _CustomizationBottomSheetState extends State<CustomizationBottomSheet> {
  int _quantity = 1;
  bool _isLoading = false;
  bool _hasPendingConflictRetry = false;
  bool _isFetchingDetails = false;
  bool _isPopped = false;
  detail_model.VendorItemDetailsData? _fetchedItemDetails;
  final Map<String, List<dynamic>> _selectedOptions = {}; // categoryUuId/Title -> list of selected line entries

  void _popOnce() {
    if (_isPopped) return;
    _isPopped = true;
    if (mounted) {
      final nav = Navigator.of(context, rootNavigator: true);
      if (nav.canPop()) {
        nav.pop();
      }
    }
  }

  @override
  void initState() {
    super.initState();
    final itemId = _getItemId();
    if (itemId != null) {
      _isFetchingDetails = true;
      _fetchItemDetails(itemId);
    } else {
      _initializeDefaults();
    }
  }

  int? _getItemId() {
    final itemToUse = _fetchedItemDetails ?? widget.item;
    if (itemToUse is list_model.VendorItemModel) {
      return itemToUse.id;
    } else if (itemToUse is detail_model.VendorItemDetailsData) {
      return itemToUse.id;
    } else if (itemToUse is web_model.WebVendorItem) {
      return itemToUse.id;
    } else if (itemToUse is cart_model.CartItem) {
      return itemToUse.id;
    } else if (itemToUse is cart_model.CartVendorItem) {
      return itemToUse.id;
    } else if (itemToUse is Map) {
      final id = itemToUse['id'];
      if (id is int) return id;
      if (id is String) return int.tryParse(id);
    }
    return null;
  }

  int? _getVendorId() {
    if (widget.vendorId != null && widget.vendorId! > 0) {
      return widget.vendorId;
    }
    final itemToUse = _fetchedItemDetails ?? widget.item;
    if (itemToUse is detail_model.VendorItemDetailsData) {
      if (itemToUse.vendor?.id != null) return itemToUse.vendor!.id;
    }
    if (itemToUse is list_model.VendorItemModel) {
      try {
        final v = (itemToUse as dynamic).vendor;
        if (v != null && v.id != null) return v.id;
      } catch (_) {}
    }
    if (itemToUse is web_model.WebVendorItem) {
      try {
        final v = (itemToUse as dynamic).vendor;
        if (v != null && v.id != null) return v.id;
      } catch (_) {}
    }
    if (itemToUse is Map) {
      final vId = itemToUse['vendorId'] ??
          itemToUse['vendor_id'] ??
          (itemToUse['vendor'] is Map ? itemToUse['vendor']['id'] : null);
      if (vId is int) return vId;
      if (vId is String) return int.tryParse(vId);
    }
    return null;
  }

  Future<void> _fetchItemDetails(int itemId) async {
    try {
      final loc = LocationService().locationNotifier.value;
      final res = await getIt<RemoteDataSource>().fetchVendorItemDetails(
        GetVendorItemDetailsParams(
          vendorItemId: itemId,
          lat: loc?.lat,
          lng: loc?.lng,
        ),
      );
      if (mounted && res.data != null) {
        setState(() {
          _fetchedItemDetails = res.data;
          _isFetchingDetails = false;
          _initializeDefaults();
        });
      } else if (mounted) {
        setState(() {
          _isFetchingDetails = false;
          _initializeDefaults();
        });
      }
    } catch (e) {
      logger.w('⚠️ Error fetching vendor item details in CustomizationBottomSheet: $e');
      if (mounted) {
        setState(() {
          _isFetchingDetails = false;
          _initializeDefaults();
        });
      }
    }
  }

  int? _getEntryId(dynamic entry) {
    if (entry == null) return null;
    try {
      final id = entry.id;
      if (id is int) return id;
      if (id is String) return int.tryParse(id);
    } catch (_) {}
    return null;
  }

  String? _getEntryUuId(dynamic entry) {
    if (entry == null) return null;
    try {
      return entry.uuId?.toString();
    } catch (_) {}
    return null;
  }

  String _getEntryTitle(dynamic entry) {
    if (entry == null) return '';
    try {
      return entry.subCategoryTitle?.toString() ?? '';
    } catch (_) {}
    return '';
  }

  double _getEntryPrice(dynamic entry) {
    if (entry == null) return 0.0;
    try {
      final p = entry.price;
      if (p is num) return p.toDouble();
      if (p is String) return double.tryParse(p) ?? 0.0;
    } catch (_) {}
    return 0.0;
  }

  bool _isEntrySelectedByDefault(dynamic entry) {
    if (entry == null) return false;
    try {
      if (entry is cart_model.CartAddonLineEntry) {
        return entry.isSelected || entry.selected;
      }
      if (entry is list_model.LineEntryModel) {
        return entry.isSelected == true || entry.selected == true;
      }
      if (entry is detail_model.LineEntryModel) {
        return entry.isSelected == true || entry.selected == true;
      }
      if (entry is web_model.WebVendorLineEntry) {
        return entry.isSelected == true || entry.selected == true;
      }
      if (entry is Map) {
        return entry['is_selected'] == true ||
            entry['selected'] == true ||
            entry['isSelected'] == true;
      }
      return (entry.isSelected == true) || (entry.selected == true);
    } catch (_) {
      return false;
    }
  }

  String _getCategoryKey(dynamic cat) {
    if (cat == null) return '';
    try {
      return cat.uuId ?? cat.categoryTitle ?? cat.id?.toString() ?? '';
    } catch (_) {
      return '';
    }
  }

  String _getCategoryTitle(dynamic cat) {
    if (cat == null) return '';
    try {
      return cat.categoryTitle ?? '';
    } catch (_) {
      return '';
    }
  }

  String _getCategoryType(dynamic cat) {
    if (cat == null) return 'addon';
    try {
      return cat.categoryType?.toString() ?? 'addon';
    } catch (_) {
      return 'addon';
    }
  }

  List<dynamic> _getCategoryEntries(dynamic cat) {
    if (cat == null) return [];
    try {
      return cat.lineEntries ?? [];
    } catch (_) {
      return [];
    }
  }

  void _initializeDefaults() {
    _quantity = widget.initialQuantity > 0 ? widget.initialQuantity : 1;
    final categories = _getCategories();
    _selectedOptions.clear();
    for (var cat in categories) {
      final key = _getCategoryKey(cat);
      _selectedOptions[key] = [];

      final entries = _getCategoryEntries(cat);
      final hasInitialIds = widget.initialSelectedAddonIds != null &&
          widget.initialSelectedAddonIds!.isNotEmpty;

      for (var entry in entries) {
        final entryId = _getEntryId(entry);
        final bool isMatch = (hasInitialIds &&
                entryId != null &&
                widget.initialSelectedAddonIds!.contains(entryId)) ||
            (!hasInitialIds && _isEntrySelectedByDefault(entry));
        if (isMatch) {
          _selectedOptions[key]!.add(entry);
        }
      }

      final String type = _getCategoryType(cat).toLowerCase();
      if (type == 'choice' && _selectedOptions[key]!.length > 1) {
        _selectedOptions[key] = [_selectedOptions[key]!.first];
      }
    }
  }

  List<dynamic> _getCategories() {
    final itemToUse = _fetchedItemDetails ?? widget.item;
    if (itemToUse is list_model.VendorItemModel) {
      return itemToUse.customizedCategories ?? [];
    } else if (itemToUse is detail_model.VendorItemDetailsData) {
      return itemToUse.customizedCategories ?? [];
    } else if (itemToUse is web_model.WebVendorItem) {
      return itemToUse.customizedCategories ?? [];
    } else if (itemToUse is cart_model.CartItem) {
      final ci = itemToUse;
      if (ci.customizedCategories.isNotEmpty) {
        return ci.customizedCategories;
      }
      if (ci.vendorItem != null) {
        if (ci.vendorItem!.customizedCategories.isNotEmpty) {
          return ci.vendorItem!.customizedCategories;
        }
        if (ci.vendorItem!.addons.isNotEmpty) {
          return ci.vendorItem!.addons;
        }
      }
      return [];
    } else if (itemToUse is cart_model.CartVendorItem) {
      final vi = itemToUse;
      if (vi.customizedCategories.isNotEmpty) {
        return vi.customizedCategories;
      }
      if (vi.addons.isNotEmpty) {
        return vi.addons;
      }
      return [];
    }
    return [];
  }

  String _getItemName() {
    final itemToUse = _fetchedItemDetails ?? widget.item;
    if (itemToUse is list_model.VendorItemModel) {
      return itemToUse.itemName ?? '';
    } else if (itemToUse is detail_model.VendorItemDetailsData) {
      return itemToUse.itemName ?? '';
    } else if (itemToUse is web_model.WebVendorItem) {
      return itemToUse.itemName ?? '';
    } else if (itemToUse is cart_model.CartItem) {
      return itemToUse.title;
    } else if (itemToUse is cart_model.CartVendorItem) {
      return itemToUse.itemName;
    }
    return '';
  }

  String _getItemImage() {
    final itemToUse = _fetchedItemDetails ?? widget.item;
    if (itemToUse is list_model.VendorItemModel) {
      return itemToUse.primaryImage ?? '';
    } else if (itemToUse is detail_model.VendorItemDetailsData) {
      final d = itemToUse;
      if (d.primaryImage != null && d.primaryImage!.isNotEmpty) {
        return d.primaryImage!;
      }
      final images = d.images;
      return (images != null && images.isNotEmpty) ? images.first.itemImage ?? '' : '';
    } else if (itemToUse is web_model.WebVendorItem) {
      return itemToUse.primaryImage ?? '';
    } else if (itemToUse is cart_model.CartItem) {
      return itemToUse.imageUrl;
    } else if (itemToUse is cart_model.CartVendorItem) {
      return itemToUse.displayImage;
    }
    return '';
  }

  double _getBasePrice() {
    final itemToUse = _fetchedItemDetails ?? widget.item;
    if (itemToUse is list_model.VendorItemModel) {
      return itemToUse.salePrice ?? 0.0;
    } else if (itemToUse is detail_model.VendorItemDetailsData) {
      return itemToUse.salePrice ?? 0.0;
    } else if (itemToUse is web_model.WebVendorItem) {
      return itemToUse.salePrice ?? 0.0;
    } else if (itemToUse is cart_model.CartItem) {
      final ci = itemToUse;
      if (ci.sellingPrice > 0) return ci.sellingPrice;
      if (ci.vendorItem != null && ci.vendorItem!.salePrice > 0) return ci.vendorItem!.salePrice;
      return ci.price;
    } else if (itemToUse is cart_model.CartVendorItem) {
      return itemToUse.salePrice;
    }
    return 0.0;
  }

  double _calculateTotalPrice() {
    double total = _getBasePrice();
    _selectedOptions.forEach((catId, entries) {
      for (var entry in entries) {
        total += _getEntryPrice(entry);
      }
    });
    return total * _quantity;
  }

  Widget _buildShimmerOptions() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildShimmerCategorySection(optionCount: 3, isChoice: true),
        const SizedBox(height: 16),
        _buildShimmerCategorySection(optionCount: 2, isChoice: false),
      ],
    );
  }

  Widget _buildShimmerCategorySection({required int optionCount, required bool isChoice}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ShimmerPlaceholder.rounded(
              width: isChoice ? 140 : 110,
              height: 16,
              borderRadius: 4,
            ),
            const SizedBox(height: 6),
            ShimmerPlaceholder.rounded(
              width: isChoice ? 80 : 95,
              height: 12,
              borderRadius: 4,
            ),
          ],
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.02),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Column(
            children: List.generate(optionCount, (index) {
              final double labelWidth = index % 2 == 0 ? 120 : 150;
              final double priceWidth = index % 2 == 0 ? 40 : 50;
              return Padding(
                padding: EdgeInsets.only(
                  top: index == 0 ? 4 : 10,
                  bottom: index == optionCount - 1 ? 4 : 10,
                ),
                child: Row(
                  children: [
                    ShimmerPlaceholder.circular(width: 18, height: 18),
                    const SizedBox(width: 12),
                    ShimmerPlaceholder.rounded(
                      width: labelWidth,
                      height: 14,
                      borderRadius: 4,
                    ),
                    const Spacer(),
                    ShimmerPlaceholder.rounded(
                      width: priceWidth,
                      height: 14,
                      borderRadius: 4,
                    ),
                  ],
                ),
              );
            }),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final categories = _getCategories();
    final itemName = _getItemName();
    final itemImage = _getItemImage();

    final Widget body = Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.85,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Header
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: itemImage.isNotEmpty
                      ? Image.network(
                          itemImage.startsWith('http') ? itemImage : NetworkImages.mapAssetToNetwork(itemImage),
                          width: 44,
                          height: 44,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => _buildPlaceholderImage(),
                        )
                      : _buildPlaceholderImage(),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    itemName,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF4A4A4A),
                    ),
                  ),
                ),
                IconButton(
                  onPressed: () => _popOnce(),
                  icon: const Icon(Icons.close, color: Colors.grey, size: 20),
                ),
              ],
            ),
          ),
          const Divider(height: 1, color: Color(0xFFEEEEEE)),

          // Customization Options
          Flexible(
            child: Container(
              color: const Color(0xFFF1F4F6),
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(16.0),
                child: _isFetchingDetails
                    ? _buildShimmerOptions()
                    : Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: categories.map((cat) => _buildCategorySection(cat)).toList(),
                      ),
              ),
            ),
          ),

          // Bottom Bar
          Container(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
            decoration: BoxDecoration(
              color: Colors.white,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.05),
                  blurRadius: 10,
                  offset: const Offset(0, -4),
                ),
              ],
            ),
            child: Row(
              children: [
                // Quantity Selector
                Container(
                  height: 44,
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFF7ED),
                    border: Border.all(color: const Color(0xFFFF7A00).withValues(alpha: 0.35)),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    children: [
                      IconButton(
                        onPressed: (_isLoading || _isFetchingDetails)
                            ? null
                            : () {
                                if (_quantity > 1) {
                                  setState(() => _quantity--);
                                }
                              },
                        icon: Icon(
                          Icons.remove,
                          size: 18,
                          color: _isFetchingDetails ? Colors.grey.shade400 : const Color(0xFFFF7A00),
                        ),
                        visualDensity: VisualDensity.compact,
                      ),
                      Text(
                        '$_quantity',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: _isFetchingDetails ? Colors.grey.shade400 : const Color(0xFFFF7A00),
                        ),
                      ),
                      IconButton(
                        onPressed: (_isLoading || _isFetchingDetails)
                            ? null
                            : () => setState(() => _quantity++),
                        icon: Icon(
                          Icons.add,
                          size: 18,
                          color: _isFetchingDetails ? Colors.grey.shade400 : const Color(0xFFFF7A00),
                        ),
                        visualDensity: VisualDensity.compact,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                // Add Button
                Expanded(
                  child: ElevatedButton(
                    onPressed: (_isLoading || _isFetchingDetails)
                        ? null
                        : () async {
                            if (_isLoading) return;
                            setState(() {
                              _isLoading = true;
                            });

                            final List<Map<String, dynamic>> addonData = [];
                            final List<int> addonIds = [];

                            _selectedOptions.forEach((catKey, entries) {
                              // Find the category title for these entries
                              dynamic cat;
                              try {
                                cat = categories.firstWhere(
                                  (c) => _getCategoryKey(c) == catKey,
                                );
                              } catch (_) {
                                cat = null;
                              }

                              final String categoryTitle = _getCategoryTitle(cat);

                              for (var entry in entries) {
                                final int? id = _getEntryId(entry);
                                if (id != null) {
                                  addonIds.add(id);
                                  addonData.add({
                                    "id": id,
                                    "uu_id": _getEntryUuId(entry),
                                    "category_title": categoryTitle,
                                    "sub_category_title": _getEntryTitle(entry),
                                    "price": _getEntryPrice(entry),
                                  });
                                }
                              }
                            });

                            final effectiveVendorId = _getVendorId();

                            await CartValidationHelper.checkAndShowConflictDialog(
                              context,
                              isAddingFood: true,
                              newVendorId: effectiveVendorId,
                              onStartLoading: () {
                                // 1. Immediately close the addon bottom sheet (at most once)
                                _popOnce();
                                // 2. Trigger parent card's onStartLoading to show loader on the item's ADD button
                                widget.onStartLoading?.call();
                              },
                              onKeepExisting: () {
                                if (context.mounted) {
                                  context.read<FoodCartBloc>().add(RestoreExistingCartEvent());
                                }
                              },
                              onClearAndAdd: () async {
                                _popOnce();
                                widget.onStartLoading?.call();
                                if (widget.onStartLoading == null && mounted) {
                                  setState(() => _isLoading = true);
                                }
                                try {
                                  await widget.onAdd(_quantity, addonIds, addonData);
                                } catch (e, stack) {
                                  logger.e('❌ CustomizationBottomSheet: Error in onAdd — $e\n$stack');
                                  if (mounted) {
                                    setState(() => _isLoading = false);
                                  }
                                }
                              },
                            );
                          },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFFF7A00),
                      disabledBackgroundColor: const Color(0xFFFF7A00).withValues(alpha: 0.6),
                      foregroundColor: Colors.white,
                      elevation: 0,
                      minimumSize: const Size(double.infinity, 48),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: _isFetchingDetails
                        ? ShimmerPlaceholder.rounded(
                            width: 120,
                            height: 18,
                            borderRadius: 4,
                            baseColor: Colors.white.withValues(alpha: 0.5),
                            highlightColor: Colors.white,
                          )
                        : (_isLoading
                            ? SizedBox(
                                width: 22.w,
                                height: 22.w,
                                child: const CircularProgressIndicator(
                                  strokeWidth: 2.5,
                                  color: Colors.white,
                                ),
                              )
                            : Text(
                                '${widget.submitButtonText ?? 'Add Item'} | ₹${_calculateTotalPrice().toStringAsFixed(0)}',
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w900,
                                ),
                              )),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );

    return MultiBlocListener(
      listeners: [
        BlocListener<FoodCartBloc, CartState>(
          listener: (context, state) {
            if (_isLoading || _hasPendingConflictRetry) {
              if (state is CartLoaded || state is CartActionSuccess) {
                if (mounted) {
                  setState(() {
                    _isLoading = false;
                    _hasPendingConflictRetry = false;
                  });
                  _popOnce();
                }
              } else if (state is CartConflictError) {
                if (mounted) {
                  setState(() {
                    _isLoading = false;
                    _hasPendingConflictRetry = true;
                  });
                }
              } else if (state is CartError) {
                if (mounted) {
                  setState(() {
                    _isLoading = false;
                    _hasPendingConflictRetry = false;
                  });
                }
              }
            }
          },
        ),
        BlocListener<CartBloc, CartState>(
          listener: (context, state) {
            if (_isLoading || _hasPendingConflictRetry) {
              if (state is CartLoaded || state is CartActionSuccess) {
                if (mounted) {
                  setState(() {
                    _isLoading = false;
                    _hasPendingConflictRetry = false;
                  });
                  _popOnce();
                }
              } else if (state is CartConflictError) {
                if (mounted) {
                  setState(() {
                    _isLoading = false;
                    _hasPendingConflictRetry = true;
                  });
                }
              } else if (state is CartError) {
                if (mounted) {
                  setState(() {
                    _isLoading = false;
                    _hasPendingConflictRetry = false;
                  });
                }
              }
            }
          },
        ),
      ],
      child: body,
    );
  }

  Widget _buildPlaceholderImage() {
    return Container(
      width: 44,
      height: 44,
      color: Colors.grey.shade100,
      child: const Icon(Icons.fastfood, color: Colors.grey, size: 24),
    );
  }

  Widget _buildCategorySection(dynamic cat) {
    final String title = _getCategoryTitle(cat);
    final String key = _getCategoryKey(cat);
    final String type = _getCategoryType(cat).toLowerCase();
    final List<dynamic> entries = _getCategoryEntries(cat);
    final bool isChoice = type == 'choice';
    final bool hasSelection = isChoice && (_selectedOptions[key]?.isNotEmpty ?? false);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF333333),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  isChoice ? 'Select any 1' : 'Select options',
                  style: TextStyle(
                    fontSize: 13,
                    color: Colors.grey.shade600,
                  ),
                ),
              ],
            ),
            if (hasSelection)
              GestureDetector(
                onTap: () {
                  setState(() {
                    _selectedOptions[key] = [];
                  });
                },
                child: Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: const Color(0xFFFFF7ED),
                    border: Border.all(
                      color: const Color(0xFFFF7A00).withValues(alpha: 0.4),
                    ),
                  ),
                  child: const Icon(
                    Icons.close,
                    size: 16,
                    color: Color(0xFFFF7A00),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 12),
        Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.02),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Column(
            children: entries.asMap().entries.map((entry) {
              final index = entry.key;
              final lineEntry = entry.value;
              final isLast = index == entries.length - 1;

              return Column(
                children: [
                  _buildLineEntryItem(key, lineEntry, isChoice),
                  if (!isLast)
                    Divider(
                      height: 1,
                      color: Colors.grey.shade100,
                      indent: 16,
                      endIndent: 16,
                    ),
                ],
              );
            }).toList(),
          ),
        ),
        const SizedBox(height: 24),
      ],
    );
  }

  Widget _buildLineEntryItem(String catKey, dynamic entry, bool isChoice) {
    final entryId = _getEntryId(entry);
    final bool isSelected = _selectedOptions[catKey]?.any(
          (e) => (entryId != null && _getEntryId(e) != null && _getEntryId(e) == entryId) || e == entry,
        ) ??
        false;
    final double price = _getEntryPrice(entry);

    return InkWell(
      onTap: () {
        setState(() {
          if (isChoice) {
            _selectedOptions[catKey] = [entry];
          } else {
            final list = List<dynamic>.from(_selectedOptions[catKey] ?? []);
            if (isSelected) {
              list.removeWhere(
                (e) => (entryId != null && _getEntryId(e) != null && _getEntryId(e) == entryId) || e == entry,
              );
            } else {
              list.add(entry);
            }
            _selectedOptions[catKey] = list;
          }
        });
      },
      borderRadius: BorderRadius.circular(16),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          children: [
            const FoodTypeIcon(foodType: 'veg'),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                _getEntryTitle(entry),
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF4A4A4A),
                ),
              ),
            ),
            if (price > 0)
              Text(
                '₹${price.toStringAsFixed(0)}',
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  color: Color(0xFF666666),
                ),
              ),
            const SizedBox(width: 12),
            if (isChoice)
              _buildRadioButton(isSelected)
            else
              _buildCheckbox(isSelected),
          ],
        ),
      ),
    );
  }

  Widget _buildRadioButton(bool isSelected) {
    return Container(
      width: 20,
      height: 20,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(
          color: isSelected ? const Color(0xFFFF7A00) : Colors.grey.shade400,
          width: 2,
        ),
      ),
      child: isSelected
          ? Center(
              child: Container(
                width: 10,
                height: 10,
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  color: Color(0xFFFF7A00),
                ),
              ),
            )
          : null,
    );
  }

  Widget _buildCheckbox(bool isSelected) {
    return Container(
      width: 20,
      height: 20,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(4),
        border: Border.all(
          color: isSelected ? const Color(0xFFFF7A00) : Colors.grey.shade400,
          width: 1.5,
        ),
        color: isSelected ? const Color(0xFFFF7A00) : Colors.transparent,
      ),
      child: isSelected
          ? const Icon(
              Icons.check,
              size: 16,
              color: Colors.white,
            )
          : null,
    );
  }
}
