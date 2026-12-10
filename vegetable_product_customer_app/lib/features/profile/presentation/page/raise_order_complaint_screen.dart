import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import '../../../../core/utils/responsive_utils.dart';
import '../../../../core/utils/logger.dart';
import '../../../../config/injector_conf.dart';
import '../../../orders/bloc/food_order_bloc.dart';
import '../../../orders/bloc/food_order_event.dart';
import '../../../orders/bloc/food_order_state.dart';
import '../../../orders/bloc/order_bloc.dart';
import '../../../orders/bloc/order_event.dart';
import '../../../orders/bloc/order_state.dart';
import '../../../mainCetegories/bloc/mainCategories_bloc.dart';
import '../../../mainCetegories/bloc/mainCategories_event.dart';
import '../../../mainCetegories/bloc/mainCategories_state.dart';
import '../../../../remote/models/category_model/mainCategory_model.dart';
import '../../../../remote/models/order_model/food_order_model.dart';
import '../../../../remote/models/order_model/order_model.dart';
import '../../../../remote/models/support_model/support_category_model.dart';
import '../../../../remote/models/support_model/support_ticket_model.dart';
import '../../../../core/utils/snackbar_utils.dart';
import '../../bloc/support/support_categories_bloc.dart';
import '../../bloc/support/support_categories_event.dart';
import '../../bloc/support/support_categories_state.dart';
import '../../bloc/support/create_support_ticket_bloc.dart';
import '../../bloc/support/create_support_ticket_event.dart';
import '../../bloc/support/create_support_ticket_state.dart';
import '../../../../widgets/shimmer_placeholder.dart';

class SelectedOrderInfo {
  final int id;
  final String uuId;
  final String title;
  final String status;
  final double grandTotal;
  final int totalItems;
  final String? imageUrl;
  final bool isFood;

  SelectedOrderInfo({
    required this.id,
    required this.uuId,
    required this.title,
    required this.status,
    required this.grandTotal,
    required this.totalItems,
    this.imageUrl,
    this.isFood = true,
  });

  factory SelectedOrderInfo.fromFood(FoodOrderListItemModel food) {
    return SelectedOrderInfo(
      id: food.id,
      uuId: food.uuId,
      title: food.vendor?.entityName ?? 'Restaurant Order',
      status: food.orderStatus,
      grandTotal: food.grandTotal,
      totalItems: food.totalItems,
      imageUrl: food.vendor?.entityImage,
      isFood: true,
    );
  }

  factory SelectedOrderInfo.fromGrocery(OrderListItemModel grocery) {
    final title = grocery.items.isNotEmpty
        ? grocery.items.map((i) => i.productName).join(', ')
        : 'Grocery Order';
    final imageUrl = grocery.items.isNotEmpty && grocery.items.first.images.isNotEmpty
        ? grocery.items.first.images.first
        : null;
    return SelectedOrderInfo(
      id: grocery.id,
      uuId: grocery.uuId,
      title: title,
      status: grocery.orderStatus,
      grandTotal: grocery.grandTotal,
      totalItems: grocery.totalItems,
      imageUrl: imageUrl,
      isFood: false,
    );
  }
}

class RaiseOrderComplaintScreen extends StatefulWidget {
  const RaiseOrderComplaintScreen({super.key});

  @override
  State<RaiseOrderComplaintScreen> createState() => _RaiseOrderComplaintScreenState();
}

class _RaiseOrderComplaintScreenState extends State<RaiseOrderComplaintScreen>
    with SingleTickerProviderStateMixin {
  int _currentStep = 1; // 1: Order, 2: Category, 3: Details
  SelectedOrderInfo? _selectedOrder;
  SupportCategoryModel? _selectedCategory;
  final TextEditingController _subjectController = TextEditingController();
  final TextEditingController _detailsController = TextEditingController();
  final List<XFile> _attachedFiles = [];
  int _descriptionLength = 0;

  late TabController _tabController;
  int _selectedTabIndex = 0;

  @override
  void initState() {
    super.initState();
    _detailsController.addListener(() {
      setState(() {
        _descriptionLength = _detailsController.text.length;
      });
    });

    _tabController = TabController(length: 2, vsync: this);
    _tabController.addListener(() {
      if (!_tabController.indexIsChanging && _selectedTabIndex != _tabController.index) {
        setState(() {
          _selectedTabIndex = _tabController.index;
        });
        if (_selectedTabIndex == 0) {
          logger.i("🛠️ RaiseOrderComplaintScreen: Switched to Food orders tab, refreshing API");
          context.read<FoodOrderBloc>().add(FetchFoodOrdersListEvent());
        } else {
          logger.i("🛠️ RaiseOrderComplaintScreen: Switched to Grocery orders tab, refreshing API");
          context.read<GroceryOrderBloc>().add(FetchOrdersListEvent());
        }
      }
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    _subjectController.dispose();
    _detailsController.dispose();
    super.dispose();
  }

  bool get _isButtonDisabled {
    if (_currentStep == 1) return _selectedOrder == null;
    if (_currentStep == 2) return _selectedCategory == null;
    if (_currentStep == 3) return _detailsController.text.trim().isEmpty;
    return false;
  }

  bool _isFoodSlug(String slug) {
    final s = slug.trim().toLowerCase();
    return s == 'food' || s == 'meal' || s.contains('food') || s.contains('meal') || s.contains('restaurant');
  }

  InputDecoration _buildInputDecoration({required String hint}) {
    return InputDecoration(
      hintText: hint,
      hintStyle: TextStyle(fontSize: 14.sp, color: Colors.grey.shade400),
      filled: true,
      fillColor: Colors.white,
      contentPadding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 14.h),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12.w),
        borderSide: BorderSide(color: Colors.grey.shade300),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12.w),
        borderSide: BorderSide(color: Colors.grey.shade300),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12.w),
        borderSide: const BorderSide(color: Color(0xFFFC8019), width: 1.5),
      ),
    );
  }

  Widget _buildCurrentStepView() {
    if (_currentStep == 1) {
      return _buildOrderSelectionView();
    } else if (_currentStep == 2) {
      return _buildCategorySelectionView();
    } else {
      return _buildDetailsView();
    }
  }

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider(
          create: (context) => getIt<MainCategoriesBloc>()..add(FetchMainCategories()),
        ),
        BlocProvider(
          create: (context) => getIt<FoodOrderBloc>()..add(FetchFoodOrdersListEvent()),
        ),
        BlocProvider(
          create: (context) => getIt<GroceryOrderBloc>()..add(FetchOrdersListEvent()),
        ),
        BlocProvider(
          create: (context) => getIt<SupportCategoriesBloc>()..add(const FetchSupportCategoriesEvent(isOrderRelated: true)),
        ),
        BlocProvider(
          create: (context) => getIt<CreateSupportTicketBloc>(),
        ),
      ],
      child: BlocConsumer<CreateSupportTicketBloc, CreateSupportTicketState>(
        listener: (context, state) {
          if (state is CreateSupportTicketLoaded) {
            SnackbarUtils.showSuccessSnackbar(context, state.response.message);
            context.pop();
          } else if (state is CreateSupportTicketError) {
            SnackbarUtils.showErrorSnackbar(context, state.message);
          }
        },
        builder: (context, state) {
          final isSubmitting = state is CreateSupportTicketLoading;

          return Scaffold(
            backgroundColor: Colors.white,
            appBar: AppBar(
              backgroundColor: Colors.white,
              elevation: 0,
              centerTitle: true,
              leading: IconButton(
                icon: const Icon(Icons.arrow_back_ios_new, color: Colors.black),
                onPressed: () {
                  if (_currentStep > 1) {
                    setState(() {
                      _currentStep--;
                    });
                  } else {
                    logger.i("🛠️ RaiseOrderComplaintScreen: Back pressed");
                    context.pop();
                  }
                },
              ),
              title: Text(
                'Raise Complaint',
                style: TextStyle(
                  color: Colors.black,
                  fontSize: 18.sp,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            body: Column(
              children: [
                // ── Stepper Header ──────────────────────────────────────────
                Container(
                  padding: EdgeInsets.symmetric(vertical: 16.h, horizontal: 24.w),
                  color: Colors.white,
                  child: Row(
                    children: [
                      _buildStepItem(title: 'Order', isActive: true, isCompleted: true, stepNum: '1'),
                      _buildConnectingLine(isActive: true),
                      _buildStepItem(title: 'Category', isActive: _currentStep >= 2, isCompleted: _currentStep > 2, stepNum: '2'),
                      _buildConnectingLine(isActive: _currentStep >= 2),
                      _buildStepItem(title: 'Details', isActive: _currentStep >= 3, isCompleted: _currentStep > 3, stepNum: '3'),
                    ],
                  ),
                ),
                Divider(height: 1, color: Colors.grey.shade200),

                // ── Body based on Current Step ──────────────────────────────
                Expanded(
                  child: _buildCurrentStepView(),
                ),

                // ── Sticky Bottom Button ────────────────────────────────────
                Container(
                  padding: EdgeInsets.all(16.w),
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
                  child: SafeArea(
                    child: SizedBox(
                      width: double.infinity,
                      height: 50.h,
                      child: ElevatedButton(
                        onPressed: (_isButtonDisabled || isSubmitting)
                            ? null
                            : () {
                                if (_currentStep == 1) {
                                  logger.i("🛠️ RaiseOrderComplaintScreen: Proceeding to Category with order ${_selectedOrder?.uuId}");
                                  setState(() {
                                    _currentStep = 2;
                                  });
                                } else if (_currentStep == 2) {
                                  logger.i("🛠️ RaiseOrderComplaintScreen: Proceeding to Details with category ${_selectedCategory?.name}");
                                  setState(() {
                                    _currentStep = 3;
                                  });
                                } else if (_currentStep == 3) {
                                  logger.i("🛠️ RaiseOrderComplaintScreen: Submitting support ticket");
                                  final params = CreateSupportTicketParams(
                                    complaintType: 'order_related',
                                    orderId: _selectedOrder?.id,
                                    categoryId: _selectedCategory?.id ?? 0,
                                    subject: _subjectController.text.trim().isEmpty
                                        ? (_selectedCategory?.name ?? 'Order Complaint')
                                        : _subjectController.text.trim(),
                                    description: _detailsController.text.trim(),
                                    attachmentUrls: _attachedFiles.map((e) => e.path).toList(),
                                  );
                                  context.read<CreateSupportTicketBloc>().add(SubmitSupportTicketEvent(params));
                                }
                              },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFFFC8019),
                          disabledBackgroundColor: Colors.grey.shade300,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12.w),
                          ),
                        ),
                        child: isSubmitting
                            ? SizedBox(
                                width: 24.w,
                                height: 24.h,
                                child: const CircularProgressIndicator(
                                  strokeWidth: 2.5,
                                  color: Colors.white,
                                ),
                              )
                            : Text(
                                _currentStep == 3 ? 'Submit' : 'Next',
                                style: TextStyle(
                                  fontSize: 16.sp,
                                  fontWeight: FontWeight.bold,
                                  color: _isButtonDisabled
                                      ? Colors.grey.shade600
                                      : Colors.white,
                                ),
                              ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildOrderSelectionView() {
    return BlocBuilder<MainCategoriesBloc, MainCategoriesState>(
      builder: (context, catState) {
        if (catState is MainCategoriesLoading || catState is MainCategoriesInitial) {
          return Padding(
            padding: EdgeInsets.all(16.w),
            child: _buildShimmerList(),
          );
        }

        bool hasFood = true;
        bool hasVegetables = true;
        List<Datum> activeCategories = [];

        if (catState is MainCategoriesLoaded) {
          activeCategories = (catState.data.data ?? []).where((c) => c.isActive).toList();
          hasFood = activeCategories.any((c) => _isFoodSlug(c.slug));
          hasVegetables = activeCategories.any((c) => !_isFoodSlug(c.slug));
        }

        final bool showTabs = hasFood && hasVegetables;

        final int effectiveTabIndex = (!hasFood && hasVegetables)
            ? 1
            : (hasFood && !hasVegetables)
                ? 0
                : _selectedTabIndex;

        return Column(
          children: [
            if (showTabs && activeCategories.length >= 2) ...[
              Container(
                color: Colors.white,
                child: TabBar(
                  controller: _tabController,
                  dividerColor: Colors.transparent,
                  indicatorSize: TabBarIndicatorSize.label,
                  indicator: UnderlineTabIndicator(
                    borderSide: BorderSide(
                      width: 3.5.h,
                      color: const Color(0xFFFC8019),
                    ),
                  ),
                  labelColor: const Color(0xFFFC8019),
                  unselectedLabelColor: Colors.grey.shade600,
                  labelStyle: TextStyle(
                    fontSize: 15.sp,
                    fontWeight: FontWeight.bold,
                  ),
                  unselectedLabelStyle: TextStyle(
                    fontSize: 15.sp,
                    fontWeight: FontWeight.w600,
                  ),
                  tabs: activeCategories.map((c) => Tab(text: c.mainCategoryName)).toList(),
                ),
              ),
              Divider(height: 1, color: Colors.grey.shade200),
            ],
            Expanded(
              child: effectiveTabIndex == 0
                  ? _buildFoodOrdersTab()
                  : _buildGroceryOrdersTab(),
            ),
          ],
        );
      },
    );
  }

  Widget _buildFoodOrdersTab() {
    return RefreshIndicator(
      color: const Color(0xFFFC8019),
      onRefresh: () async {
        logger.i("🛠️ RaiseOrderComplaintScreen: Refreshing food orders via pull-to-refresh");
        context.read<FoodOrderBloc>().add(FetchFoodOrdersListEvent());
      },
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.all(16.w),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Select Order',
              style: TextStyle(
                fontSize: 16.sp,
                fontWeight: FontWeight.bold,
                color: Colors.black87,
              ),
            ),
            SizedBox(height: 12.h),
            BlocBuilder<FoodOrderBloc, FoodOrderState>(
              builder: (context, state) {
                if (state is FoodOrderListLoading || state is FoodOrderInitial) {
                  return _buildShimmerList();
                }

                if (state is FoodOrderListError) {
                  return Center(
                    child: Padding(
                      padding: EdgeInsets.all(24.w),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(Icons.error_outline, size: 48, color: Colors.red),
                          SizedBox(height: 12.h),
                          Text(
                            state.message,
                            textAlign: TextAlign.center,
                            style: TextStyle(fontSize: 14.sp, color: Colors.grey.shade700),
                          ),
                          SizedBox(height: 16.h),
                          ElevatedButton(
                            onPressed: () {
                              context.read<FoodOrderBloc>().add(FetchFoodOrdersListEvent());
                            },
                            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFFC8019)),
                            child: const Text('Retry', style: TextStyle(color: Colors.white)),
                          ),
                        ],
                      ),
                    ),
                  );
                }

                if (state is FoodOrderListLoaded) {
                  final orders = state.orders;
                  if (orders.isEmpty) {
                    return Center(
                      child: Padding(
                        padding: EdgeInsets.symmetric(vertical: 40.h),
                        child: Text(
                          'No orders found',
                          style: TextStyle(fontSize: 16.sp, color: Colors.grey.shade600),
                        ),
                      ),
                    );
                  }

                  return ListView.separated(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: orders.length,
                    separatorBuilder: (context, index) => SizedBox(height: 12.h),
                    itemBuilder: (context, index) {
                      final order = orders[index];
                      final isSelected = _selectedOrder?.id == order.id;

                      return GestureDetector(
                        onTap: () {
                          setState(() {
                            _selectedOrder = SelectedOrderInfo.fromFood(order);
                          });
                          logger.i("🛠️ RaiseOrderComplaintScreen: Selected food order ${order.uuId}");
                        },
                        child: Container(
                          padding: EdgeInsets.all(16.w),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(16.w),
                            border: Border.all(
                              color: isSelected ? const Color(0xFFFC8019) : Colors.grey.shade200,
                              width: isSelected ? 2 : 1,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.03),
                                blurRadius: 8,
                                offset: const Offset(0, 3),
                              ),
                            ],
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Container(
                                width: 50.w,
                                height: 50.w,
                                decoration: BoxDecoration(
                                  color: Colors.orange.withValues(alpha: 0.1),
                                  borderRadius: BorderRadius.circular(12.w),
                                ),
                                child: order.vendor?.entityImage != null && order.vendor!.entityImage!.isNotEmpty
                                    ? ClipRRect(
                                        borderRadius: BorderRadius.circular(12.w),
                                        child: Image.network(
                                          order.vendor!.entityImage!,
                                          fit: BoxFit.cover,
                                          errorBuilder: (context, error, stackTrace) => const Icon(
                                            Icons.restaurant,
                                            color: Color(0xFFFC8019),
                                          ),
                                        ),
                                      )
                                    : const Icon(Icons.restaurant, color: Color(0xFFFC8019)),
                              ),
                              SizedBox(width: 12.w),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Container(
                                      padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 2.h),
                                      decoration: BoxDecoration(
                                        color: (order.orderStatus.toLowerCase() == 'delivered' ? Colors.green : Colors.orange).withValues(alpha: 0.1),
                                        borderRadius: BorderRadius.circular(6.w),
                                      ),
                                      child: Text(
                                        order.orderStatus,
                                        style: TextStyle(
                                          fontSize: 11.sp,
                                          fontWeight: FontWeight.bold,
                                          color: order.orderStatus.toLowerCase() == 'delivered'
                                              ? Colors.green
                                              : Colors.orange,
                                        ),
                                      ),
                                    ),
                                    SizedBox(height: 6.h),
                                    Text(
                                      order.vendor?.entityName ?? 'Restaurant Order',
                                      style: TextStyle(
                                        fontSize: 16.sp,
                                        fontWeight: FontWeight.bold,
                                        color: Colors.black87,
                                      ),
                                    ),
                                    SizedBox(height: 4.h),
                                    Text(
                                      'Order ID: ORD_${order.id}',
                                      style: TextStyle(
                                        fontSize: 12.sp,
                                        color: Colors.grey.shade600,
                                      ),
                                    ),
                                    SizedBox(height: 4.h),
                                    Text(
                                      '₹${order.grandTotal.toStringAsFixed(2)} • ${order.totalItems} items',
                                      style: TextStyle(
                                        fontSize: 13.sp,
                                        fontWeight: FontWeight.w600,
                                        color: Colors.black87,
                                      ),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ],
                                ),
                              ),
                              SizedBox(width: 12.w),
                              Container(
                                width: 24.w,
                                height: 24.w,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: isSelected ? const Color(0xFFFC8019) : Colors.grey.shade400,
                                    width: 2,
                                  ),
                                  color: isSelected ? const Color(0xFFFC8019) : Colors.transparent,
                                ),
                                child: isSelected
                                    ? const Icon(Icons.check, size: 14, color: Colors.white)
                                    : null,
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  );
                }

                return const SizedBox.shrink();
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildGroceryOrdersTab() {
    return RefreshIndicator(
      color: Colors.green,
      onRefresh: () async {
        logger.i("🛠️ RaiseOrderComplaintScreen: Refreshing grocery orders via pull-to-refresh");
        context.read<GroceryOrderBloc>().add(FetchOrdersListEvent());
      },
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.all(16.w),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Select Order',
              style: TextStyle(
                fontSize: 16.sp,
                fontWeight: FontWeight.bold,
                color: Colors.black87,
              ),
            ),
            SizedBox(height: 12.h),
            BlocBuilder<GroceryOrderBloc, OrderState>(
              builder: (context, state) {
                if (state is OrderListLoading || state is OrderInitial) {
                  return _buildShimmerList();
                }

                if (state is OrderListError) {
                  return Center(
                    child: Padding(
                      padding: EdgeInsets.all(24.w),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(Icons.error_outline, size: 48, color: Colors.red),
                          SizedBox(height: 12.h),
                          Text(
                            state.message,
                            textAlign: TextAlign.center,
                            style: TextStyle(fontSize: 14.sp, color: Colors.grey.shade700),
                          ),
                          SizedBox(height: 16.h),
                          ElevatedButton(
                            onPressed: () {
                              context.read<GroceryOrderBloc>().add(FetchOrdersListEvent());
                            },
                            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFFC8019)),
                            child: const Text('Retry', style: TextStyle(color: Colors.white)),
                          ),
                        ],
                      ),
                    ),
                  );
                }

                if (state is OrderListLoaded) {
                  final orders = state.orders;
                  if (orders.isEmpty) {
                    return Center(
                      child: Padding(
                        padding: EdgeInsets.symmetric(vertical: 40.h),
                        child: Text(
                          'No orders found',
                          style: TextStyle(fontSize: 16.sp, color: Colors.grey.shade600),
                        ),
                      ),
                    );
                  }

                  return ListView.separated(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: orders.length,
                    separatorBuilder: (context, index) => SizedBox(height: 12.h),
                    itemBuilder: (context, index) {
                      final order = orders[index];
                      final isSelected = _selectedOrder?.id == order.id;
                      final title = order.items.isNotEmpty
                          ? order.items.map((i) => i.productName).join(', ')
                          : 'Grocery Order';
                      final imageUrl = order.items.isNotEmpty && order.items.first.images.isNotEmpty
                          ? order.items.first.images.first
                          : null;

                      return GestureDetector(
                        onTap: () {
                          setState(() {
                            _selectedOrder = SelectedOrderInfo.fromGrocery(order);
                          });
                          logger.i("🛠️ RaiseOrderComplaintScreen: Selected grocery order ${order.id}");
                        },
                        child: Container(
                          padding: EdgeInsets.all(16.w),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(16.w),
                            border: Border.all(
                              color: isSelected ? const Color(0xFFFC8019) : Colors.grey.shade200,
                              width: isSelected ? 2 : 1,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.03),
                                blurRadius: 8,
                                offset: const Offset(0, 3),
                              ),
                            ],
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Container(
                                width: 50.w,
                                height: 50.w,
                                decoration: BoxDecoration(
                                  color: Colors.green.withValues(alpha: 0.1),
                                  borderRadius: BorderRadius.circular(12.w),
                                ),
                                child: imageUrl != null && imageUrl.isNotEmpty
                                    ? ClipRRect(
                                        borderRadius: BorderRadius.circular(12.w),
                                        child: Image.network(
                                          imageUrl,
                                          fit: BoxFit.cover,
                                          errorBuilder: (context, error, stackTrace) => const Icon(
                                            Icons.shopping_basket,
                                            color: Colors.green,
                                          ),
                                        ),
                                      )
                                    : const Icon(Icons.shopping_basket, color: Colors.green),
                              ),
                              SizedBox(width: 12.w),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Container(
                                      padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 2.h),
                                      decoration: BoxDecoration(
                                        color: (order.orderStatus.toLowerCase() == 'delivered' ? Colors.green : Colors.orange).withValues(alpha: 0.1),
                                        borderRadius: BorderRadius.circular(6.w),
                                      ),
                                      child: Text(
                                        order.orderStatus,
                                        style: TextStyle(
                                          fontSize: 11.sp,
                                          fontWeight: FontWeight.bold,
                                          color: order.orderStatus.toLowerCase() == 'delivered'
                                              ? Colors.green
                                              : Colors.orange,
                                        ),
                                      ),
                                    ),
                                    SizedBox(height: 6.h),
                                    Text(
                                      title,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 15.sp,
                                        fontWeight: FontWeight.bold,
                                        color: Colors.black87,
                                      ),
                                    ),
                                    SizedBox(height: 4.h),
                                    Text(
                                      'Order ID: ORD_${order.id}',
                                      style: TextStyle(
                                        fontSize: 12.sp,
                                        color: Colors.grey.shade600,
                                      ),
                                    ),
                                    SizedBox(height: 4.h),
                                    Text(
                                      '₹${order.grandTotal.toStringAsFixed(2)} • ${order.totalItems} items',
                                      style: TextStyle(
                                        fontSize: 13.sp,
                                        fontWeight: FontWeight.w600,
                                        color: Colors.black87,
                                      ),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ],
                                ),
                              ),
                              SizedBox(width: 12.w),
                              Container(
                                width: 24.w,
                                height: 24.w,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: isSelected ? const Color(0xFFFC8019) : Colors.grey.shade400,
                                    width: 2,
                                  ),
                                  color: isSelected ? const Color(0xFFFC8019) : Colors.transparent,
                                ),
                                child: isSelected
                                    ? const Icon(Icons.check, size: 14, color: Colors.white)
                                    : null,
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  );
                }

                return const SizedBox.shrink();
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCategorySelectionView() {
    return SingleChildScrollView(
      padding: EdgeInsets.all(16.w),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Select Order',
            style: TextStyle(
              fontSize: 16.sp,
              fontWeight: FontWeight.bold,
              color: Colors.black87,
            ),
          ),
          SizedBox(height: 8.h),
          // Selected Order Summary Card
          if (_selectedOrder != null)
            Container(
              padding: EdgeInsets.all(16.w),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16.w),
                border: Border.all(color: const Color(0xFFFC8019), width: 1.5),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.03),
                    blurRadius: 8,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 44.w,
                    height: 44.w,
                    decoration: BoxDecoration(
                      color: Colors.orange.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(10.w),
                    ),
                    child: Icon(
                      _selectedOrder!.isFood ? Icons.restaurant : Icons.shopping_basket,
                      color: _selectedOrder!.isFood ? const Color(0xFFFC8019) : Colors.green,
                    ),
                  ),
                  SizedBox(width: 12.w),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 2.h),
                          decoration: BoxDecoration(
                            color: (_selectedOrder!.status.toLowerCase() == 'delivered' ? Colors.green : Colors.orange).withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(6.w),
                          ),
                          child: Text(
                            _selectedOrder!.status,
                            style: TextStyle(
                              fontSize: 11.sp,
                              fontWeight: FontWeight.bold,
                              color: _selectedOrder!.status.toLowerCase() == 'delivered'
                                  ? Colors.green
                                  : Colors.orange,
                            ),
                          ),
                        ),
                        SizedBox(height: 6.h),
                        Text(
                          _selectedOrder!.title,
                          style: TextStyle(
                            fontSize: 15.sp,
                            fontWeight: FontWeight.bold,
                            color: Colors.black87,
                          ),
                        ),
                        SizedBox(height: 4.h),
                        Text(
                          'Order ID: ORD_${_selectedOrder!.id}',
                          style: TextStyle(
                            fontSize: 12.sp,
                            color: Colors.grey.shade600,
                          ),
                        ),
                        SizedBox(height: 4.h),
                        Text(
                          '₹${_selectedOrder!.grandTotal.toStringAsFixed(2)} • ${_selectedOrder!.totalItems} items',
                          style: TextStyle(
                            fontSize: 13.sp,
                            fontWeight: FontWeight.w600,
                            color: Colors.black87,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          SizedBox(height: 24.h),
          Text(
            'Select Issue Category',
            style: TextStyle(
              fontSize: 16.sp,
              fontWeight: FontWeight.bold,
              color: Colors.black87,
            ),
          ),
          SizedBox(height: 12.h),
          BlocBuilder<SupportCategoriesBloc, SupportCategoriesState>(
            builder: (context, state) {
              if (state is SupportCategoriesLoading || state is SupportCategoriesInitial) {
                return _buildCategoryShimmerList();
              }

              if (state is SupportCategoriesError) {
                return Center(
                  child: Padding(
                    padding: EdgeInsets.all(24.w),
                    child: Column(
                      children: [
                        Text(
                          state.message,
                          style: TextStyle(fontSize: 14.sp, color: Colors.red),
                          textAlign: TextAlign.center,
                        ),
                        SizedBox(height: 12.h),
                        ElevatedButton(
                          onPressed: () {
                            context.read<SupportCategoriesBloc>().add(const FetchSupportCategoriesEvent(isOrderRelated: true));
                          },
                          style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFFC8019)),
                          child: const Text('Retry', style: TextStyle(color: Colors.white)),
                        ),
                      ],
                    ),
                  ),
                );
              }

              if (state is SupportCategoriesLoaded) {
                final categories = state.categories;
                if (categories.isEmpty) {
                  return Center(
                    child: Text(
                      'No issue categories found',
                      style: TextStyle(fontSize: 14.sp, color: Colors.grey.shade600),
                    ),
                  );
                }

                return ListView.separated(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: categories.length,
                  separatorBuilder: (context, index) => SizedBox(height: 10.h),
                  itemBuilder: (context, index) {
                    final cat = categories[index];
                    final isSelected = _selectedCategory?.id == cat.id;

                    return GestureDetector(
                      onTap: () {
                        setState(() {
                          _selectedCategory = cat;
                        });
                        logger.i("🛠️ RaiseOrderComplaintScreen: Selected category ${cat.name}");
                      },
                      child: Container(
                        padding: EdgeInsets.all(16.w),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(12.w),
                          border: Border.all(
                            color: isSelected ? const Color(0xFFFC8019) : Colors.grey.shade200,
                            width: isSelected ? 2 : 1,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.02),
                              blurRadius: 6,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Text(
                                cat.name,
                                style: TextStyle(
                                  fontSize: 14.sp,
                                  fontWeight: FontWeight.w600,
                                  color: isSelected ? const Color(0xFFFC8019) : Colors.black87,
                                ),
                              ),
                            ),
                            Container(
                              width: 20.w,
                              height: 20.w,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: isSelected ? const Color(0xFFFC8019) : Colors.grey.shade400,
                                  width: 2,
                                ),
                                color: isSelected ? const Color(0xFFFC8019) : Colors.transparent,
                              ),
                              child: isSelected
                                  ? const Icon(Icons.check, size: 12, color: Colors.white)
                                  : null,
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                );
              }

              return const SizedBox.shrink();
            },
          ),
        ],
      ),
    );
  }

  Widget _buildDetailsView() {
    return SingleChildScrollView(
      padding: EdgeInsets.all(16.w),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Selected Summary Pill
          if (_selectedCategory != null)
            Container(
              padding: EdgeInsets.all(12.w),
              decoration: BoxDecoration(
                color: const Color(0xFFFC8019).withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(12.w),
                border: Border.all(color: const Color(0xFFFC8019).withValues(alpha: 0.3)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.support_agent_outlined, color: Color(0xFFFC8019)),
                  SizedBox(width: 10.w),
                  Expanded(
                    child: Text(
                      'Issue: ${_selectedCategory!.name}',
                      style: TextStyle(
                        fontSize: 14.sp,
                        fontWeight: FontWeight.bold,
                        color: const Color(0xFFFC8019),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          SizedBox(height: 16.h),

          // Subject Input
          Text(
            'Subject (Optional)',
            style: TextStyle(
              fontSize: 14.sp,
              fontWeight: FontWeight.bold,
              color: Colors.black87,
            ),
          ),
          SizedBox(height: 8.h),
          TextField(
            controller: _subjectController,
            decoration: _buildInputDecoration(hint: 'Brief summary of the issue'),
          ),
          SizedBox(height: 16.h),

          // Details / Description Input
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Complaint Details *',
                style: TextStyle(
                  fontSize: 14.sp,
                  fontWeight: FontWeight.bold,
                  color: Colors.black87,
                ),
              ),
              Text(
                '$_descriptionLength/1000',
                style: TextStyle(
                  fontSize: 12.sp,
                  color: Colors.grey.shade500,
                ),
              ),
            ],
          ),
          SizedBox(height: 8.h),
          TextField(
            controller: _detailsController,
            maxLines: 5,
            maxLength: 1000,
            decoration: _buildInputDecoration(
              hint: 'Please describe the issue in detail...',
            ).copyWith(counterText: ''),
          ),
          SizedBox(height: 16.h),

          // Attachments Section
          Text(
            'Attach Images (Optional)',
            style: TextStyle(
              fontSize: 14.sp,
              fontWeight: FontWeight.bold,
              color: Colors.black87,
            ),
          ),
          SizedBox(height: 8.h),
          Wrap(
            spacing: 12.w,
            runSpacing: 12.h,
            children: [
              ..._attachedFiles.asMap().entries.map((entry) {
                final index = entry.key;
                final file = entry.value;
                return Stack(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(12.w),
                      child: Image.file(
                        File(file.path),
                        width: 72.w,
                        height: 72.w,
                        fit: BoxFit.cover,
                      ),
                    ),
                    Positioned(
                      top: 4,
                      right: 4,
                      child: GestureDetector(
                        onTap: () {
                          setState(() {
                            _attachedFiles.removeAt(index);
                          });
                        },
                        child: Container(
                          padding: const EdgeInsets.all(2),
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.6),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(Icons.close, size: 14, color: Colors.white),
                        ),
                      ),
                    ),
                  ],
                );
              }),

              if (_attachedFiles.length < 5)
                GestureDetector(
                  onTap: _pickImage,
                  child: Container(
                    width: 72.w,
                    height: 72.w,
                    decoration: BoxDecoration(
                      color: Colors.grey.shade100,
                      borderRadius: BorderRadius.circular(12.w),
                      border: Border.all(color: Colors.grey.shade300, style: BorderStyle.solid),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.add_a_photo_outlined, size: 24, color: Colors.grey.shade600),
                        SizedBox(height: 4.h),
                        Text(
                          'Add',
                          style: TextStyle(fontSize: 11.sp, color: Colors.grey.shade600),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _pickImage() async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(source: ImageSource.gallery, imageQuality: 80);
    if (picked != null) {
      setState(() {
        _attachedFiles.add(picked);
      });
    }
  }

  Widget _buildShimmerList() {
    return ListView.separated(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: 3,
      separatorBuilder: (context, index) => SizedBox(height: 12.h),
      itemBuilder: (context, index) {
        return Container(
          padding: EdgeInsets.all(16.w),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16.w),
            border: Border.all(color: Colors.grey.shade200),
          ),
          child: Row(
            children: [
              ShimmerPlaceholder.rounded(width: 50.w, height: 50.w, borderRadius: 12.w),
              SizedBox(width: 12.w),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ShimmerPlaceholder.rounded(height: 14.h, width: 80.w, borderRadius: 4.w),
                    SizedBox(height: 6.h),
                    ShimmerPlaceholder.rounded(height: 16.h, width: 140.w, borderRadius: 4.w),
                    SizedBox(height: 6.h),
                    ShimmerPlaceholder.rounded(height: 12.h, width: 100.w, borderRadius: 4.w),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildCategoryShimmerList() {
    return ListView.separated(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: 4,
      separatorBuilder: (context, index) => SizedBox(height: 10.h),
      itemBuilder: (context, index) {
        return Container(
          padding: EdgeInsets.all(16.w),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12.w),
            border: Border.all(color: Colors.grey.shade200),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              ShimmerPlaceholder.rounded(height: 16.h, width: 160.w, borderRadius: 4.w),
              ShimmerPlaceholder.circular(width: 20.w, height: 20.w),
            ],
          ),
        );
      },
    );
  }

  Widget _buildStepItem({required String title, required bool isActive, required bool isCompleted, required String stepNum}) {
    return Row(
      children: [
        Container(
          width: 28.w,
          height: 28.w,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: isActive ? const Color(0xFFFC8019) : Colors.grey.shade200,
          ),
          child: Center(
            child: Text(
              stepNum,
              style: TextStyle(
                fontSize: 12.sp,
                fontWeight: FontWeight.bold,
                color: isActive ? Colors.white : Colors.grey.shade600,
              ),
            ),
          ),
        ),
        SizedBox(width: 8.w),
        Text(
          title,
          style: TextStyle(
            fontSize: 13.sp,
            fontWeight: isActive ? FontWeight.bold : FontWeight.w500,
            color: isActive ? Colors.black87 : Colors.grey.shade500,
          ),
        ),
      ],
    );
  }

  Widget _buildConnectingLine({required bool isActive}) {
    return Expanded(
      child: Container(
        height: 2.h,
        margin: EdgeInsets.symmetric(horizontal: 8.w),
        color: isActive ? const Color(0xFFFC8019) : Colors.grey.shade200,
      ),
    );
  }
}
