import 'dart:async';
import 'package:vegetable_product_delivery_app/src/configs/injector/injector.dart';
import 'package:vegetable_product_delivery_app/src/configs/injector/injector_conf.dart';
import 'package:vegetable_product_delivery_app/src/core/services/notification_service.dart';
import 'package:vegetable_product_delivery_app/src/core/session/session_manager.dart';
import 'package:vegetable_product_delivery_app/src/core/theme/app_color.dart';
import 'package:vegetable_product_delivery_app/src/features/dashboard/bloc/app_update_bloc/app_update_bloc.dart';
import 'package:vegetable_product_delivery_app/src/features/dashboard/bloc/online_status_bloc/online_status_bloc.dart';
import 'package:vegetable_product_delivery_app/src/features/orders/bloc/order_list_bloc/order_list_bloc.dart';
import 'package:vegetable_product_delivery_app/src/features/bulk_orders/bloc/current_assignment_orders_bloc/current_assignment_orders_bloc.dart';
import 'package:vegetable_product_delivery_app/src/features/dashboard/presentation/widgets/info_card_widget.dart';
import 'package:vegetable_product_delivery_app/src/features/dashboard/presentation/widgets/order_history_overview_widget.dart';
import 'package:vegetable_product_delivery_app/src/features/dashboard/presentation/widgets/wallet_card_widget.dart';
import 'package:vegetable_product_delivery_app/src/features/dashboard/presentation/widgets/vegetable_order_active_assignment_widget.dart';
import 'package:vegetable_product_delivery_app/src/features/dashboard/presentation/widgets/food_order_active_assignment_widget.dart';
import 'package:vegetable_product_delivery_app/src/features/widgets/snackbar_widget.dart';
import 'package:vegetable_product_delivery_app/src/features/widgets/app_update_dialog_widget.dart';
import 'package:vegetable_product_delivery_app/src/features/widgets/maintenance_dialog_widget.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:shimmer/shimmer.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:vegetable_product_delivery_app/src/remote/models/order_model/food_order_model/order_list_response.dart';
import 'package:vegetable_product_delivery_app/src/core/api/api_url.dart';
import 'package:vegetable_product_delivery_app/src/core/services/socket_connect_service.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> with WidgetsBindingObserver {
  bool _isOnline = false;
  bool _isTogglingStatus = false;
  bool _isStartingAssignment = false;
  String? _userName;
  String? _userPhone;
  String? _userEmail;
  String? _userImageUrl;
  String? _deliveryType;
  int? _deliveryBoyId;

  StreamSubscription<RemoteMessage>? _notificationSubscription;
  StreamSubscription<Map<String, dynamic>>? _socketMessageSubscription;
  AppLifecycleState? _lastLifecycleState;

  // Dashboard stats from /dashboard/ API
  num? _totalEarning;
  num? _todaysEarning;
  num? _todaysCashOrderTotal;
  double? _avgRating;
  int? _deliveredCount;
  int? _pendingCount;
  int? _cancelledCount;
  int? _totalDeliveries;

  late final ProfileBloc _profileBloc;
  late final DashboardBloc _dashboardBloc;
  late final OrderCurrentAssignmentBloc _orderCurrentAssignmentBloc;
  late final CurrentAssignmentOrdersBloc _currentAssignmentOrdersBloc;
  late final FoodOrderCurrentAssignmentBloc _foodOrderCurrentAssignmentBloc;
  late final OrderListBloc _orderListBloc;
  late final OrderStartAssignmentBloc _orderStartAssignmentBloc;
  late final OrderAssignmentBloc _orderAssignmentBloc;
  late final AppUpdateBloc _appUpdateBloc;
  late FirebaseTokenUpdateBloc _firebaseTokenUpdateBloc;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _loadUserSession();
    _profileBloc = getIt<ProfileBloc>();
    _profileBloc.add(ProfileGetEvent());
    _dashboardBloc = getIt<DashboardBloc>();
    _dashboardBloc.add(DashboardGetEvent());
    _orderCurrentAssignmentBloc = getIt<OrderCurrentAssignmentBloc>();
    _currentAssignmentOrdersBloc = getIt<CurrentAssignmentOrdersBloc>();
    _foodOrderCurrentAssignmentBloc = getIt<FoodOrderCurrentAssignmentBloc>();
    _orderListBloc = getIt<OrderListBloc>();
    _orderStartAssignmentBloc = getIt<OrderStartAssignmentBloc>();
    _orderAssignmentBloc = getIt<OrderAssignmentBloc>();
    _appUpdateBloc = getIt<AppUpdateBloc>();
    _appUpdateBloc.add(const AppUpdateGetEvent());
    _firebaseTokenUpdateBloc = getIt<FirebaseTokenUpdateBloc>();

    // Listen for incoming notifications to refresh immediately
    _notificationSubscription = NoficationService.onMessageStream.listen((message) {
      _refreshDashboardAndAssignments();
    });

    // Ensure single centralized socket is initialized and connected
    SessionManager.getAuthToken().then((token) {
      if (token != null && token.isNotEmpty) {
        final wsUrl = "${ApiUrl.socketUrl}?token=$token";
        getIt<TrackingSocketService>().startTracking(
          socketUrl: wsUrl,
          jwtToken: token,
          deliveryBoyId: _deliveryBoyId,
        );
      }
    });

    // Listen for socket events to refresh immediately
    final socketService = getIt<TrackingSocketService>();
    _socketMessageSubscription = socketService.messageStream.listen((msg) {
      final String? event = msg['event'];
      if (event == 'order:assigned' ||
          event == 'batch:assigned' ||
          event == 'assignment:assigned' ||
          event == 'order:completed' ||
          event == 'order:reassigned' ||
          event == 'order:unassigned' ||
          event == 'socket:reconnected' ||
          event == 'trip:offered' ||
          event == 'trip:offer_expired') {
        // _refreshDashboardAndAssignments();
      }
    });

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _sendFirebaseToken();
    });

    SessionManager.refreshDashboardNotifier.addListener(_refreshDashboardAndAssignments);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && _lastLifecycleState == AppLifecycleState.paused) {
      // Reconnect single socket if dropped while in background
      getIt<TrackingSocketService>().checkAndReconnect();
      _refreshDashboardAndAssignments();
    }
    _lastLifecycleState = state;
  }

  Future<void> _refreshDashboardAndAssignments() async {
    if (!mounted) return;
    if (_deliveryType == null) {
      final session = await SessionManager.getUserSession();
      _deliveryType = session?.data?.deliveryBoy?.deliveryType;
    }
    _dashboardBloc.add(DashboardGetEvent());
    if (_deliveryType?.toLowerCase() == "food") {
      _foodOrderCurrentAssignmentBloc.add(const FoodOrderCurrentAssignmentGetEvent());
      _orderListBloc.add(const GetOrderListEvent(page: 1));
    } else {
      _orderCurrentAssignmentBloc.add(const OrderCurrentAssignmentGetEvent());
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    SessionManager.refreshDashboardNotifier.removeListener(_refreshDashboardAndAssignments);
    _notificationSubscription?.cancel();
    _socketMessageSubscription?.cancel();
    super.dispose();
  }

  Future<void> _loadUserSession() async {
    final session = await SessionManager.getUserSession();
    final deliveryBoy = session?.data?.deliveryBoy;
    if (mounted && deliveryBoy != null) {
      setState(() {
        _userName = deliveryBoy.name;
        _userPhone = deliveryBoy.phone;
        _userEmail = deliveryBoy.email;
        _userImageUrl = deliveryBoy.profileImage;
        _deliveryType = deliveryBoy.deliveryType;
        _deliveryBoyId = deliveryBoy.id;
        if (deliveryBoy.isAvailable != null) {
          _isOnline = deliveryBoy.isAvailable!;
        }
      });

      if (_deliveryType?.toLowerCase() == "food") {
        _foodOrderCurrentAssignmentBloc.add(const FoodOrderCurrentAssignmentGetEvent());
        _orderListBloc.add(const GetOrderListEvent(page: 1));
      } else {
        _orderCurrentAssignmentBloc.add(const OrderCurrentAssignmentGetEvent());
      }
    }
  }

  /// Fetch and send Firebase token if changed
  Future<void> _sendFirebaseToken() async {
    final newToken = await NoficationService.getToken();
    final savedToken = await SessionManager.getFirebaseToken();

    print("New Firebase token: $newToken");
    print("Stored Firebase token: ${savedToken ?? null}");

    if (newToken == null) return;

    // if (savedToken == null || savedToken != newToken) {
      // Send to API only if different
      _firebaseTokenUpdateBloc.add(FirebaseTokenUpdateGetEvent(newToken));

      // Save only after API call is made
      await SessionManager.saveFirebaseToken(newToken);
      print("New Firebase token saved and sent to API");
    // } else {
    //   print("Firebase token unchanged. No need to call API.");
    // }
  }

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider(create: (_) => _profileBloc),
        BlocProvider(create: (_) => _dashboardBloc),
        BlocProvider(create: (_) => _orderCurrentAssignmentBloc),
        BlocProvider(create: (_) => _currentAssignmentOrdersBloc),
        BlocProvider(create: (_) => _foodOrderCurrentAssignmentBloc),
        BlocProvider(create: (_) => _orderListBloc),
        BlocProvider(create: (_) => _orderStartAssignmentBloc),
        BlocProvider(create: (_) => _orderAssignmentBloc),
        BlocProvider(create: (_) => _appUpdateBloc),
      ],
      child: MultiBlocListener(
        listeners: [
          // Profile API → update name, phone, online status
          BlocListener<ProfileBloc, ProfileState>(
            listener: (context, state) async {
              if (state is ProfileSuccessState) {
                if (state.data.status == 300) {
                  MaintenanceDialogWidget.show(
                    context,
                    message: state.data.message,
                  );
                  return;
                }

                final profileData = state.data.data;

                // Update session with fresh profile data
                final session = await SessionManager.getUserSession();
                if (session != null && profileData != null) {
                  session.data?.deliveryBoy?.name = profileData.name;
                  session.data?.deliveryBoy?.phone = profileData.phone;
                  session.data?.deliveryBoy?.email = profileData.email;
                  session.data?.deliveryBoy?.vehicleType = profileData.vehicleType;
                  session.data?.deliveryBoy?.vehicleNumber = profileData.vehicleNumber;
                  session.data?.deliveryBoy?.profileImage = profileData.profileImage;
                  session.data?.deliveryBoy?.isActive = profileData.isActive;
                  session.data?.deliveryBoy?.isAvailable = profileData.isOnline;
                  await SessionManager.saveUserSession(session);
                }

                if (mounted) {
                  setState(() {
                    _userName = profileData?.name;
                    _userPhone = profileData?.phone;
                    _userEmail = profileData?.email;
                    _userImageUrl = profileData?.profileImage;
                    if (profileData?.isOnline != null) {
                      _isOnline = profileData!.isOnline;
                    }
                  });
                }
              }

              if (state is ProfileFailureState) {
                appSnackBar(context, AppColor.bright_red, state.message);
              }
            },
          ),

          // Dashboard API → update stats, counts, earnings
          BlocListener<DashboardBloc, DashboardState>(
            listener: (context, state) {
              if (state is DashboardSuccessState) {
                final d = state.data.data;
                if (d != null && mounted) {
                  setState(() {
                    _totalEarning = d.totalEarning;
                    _todaysEarning = d.todaysEarning;
                    _todaysCashOrderTotal = d.todaysCashOrderTotal;
                    _avgRating = d.avgRating;
                    _deliveredCount = d.completedOrdersCount;
                    _pendingCount = d.pendingOrdersCount;
                    _cancelledCount = d.failedOrdersCount;
                    // Total deliveries = pending + delivered
                    _totalDeliveries =
                        d.completedOrdersCount + d.pendingOrdersCount;
                  });
                }
              }

              if (state is DashboardFailureState) {
                appSnackBar(context, AppColor.bright_red, state.message);
              }
            },
          ),
          BlocListener<OrderCurrentAssignmentBloc, OrderCurrentAssignmentState>(
            listener: (context, state) {
              if (state is OrderCurrentAssignmentSuccessState) {
                final assignment = state.data.data;
                final autoAssignMode = assignment?.effectiveAutoAssignMode.isNotEmpty == true
                    ? assignment!.effectiveAutoAssignMode
                    : state.data.autoAssignMode;
                if (autoAssignMode.isNotEmpty) {
                  SessionManager.saveAutoAssignMode(autoAssignMode);
                }
                if (assignment != null &&
                    assignment.uuid.isNotEmpty &&
                    (assignment.orderCount ?? 0) > 0) {
                  // Synchronize active batch and order IDs with database to purge ghost orders
                  final List<String> activeIds = [
                    assignment.uuid,
                    ...assignment.orderIds.map((id) => id.toString()),
                  ];
                  getIt<TrackingSocketService>().syncActiveOrders(activeIds);
                  _currentAssignmentOrdersBloc.add(
                    CurrentAssignmentOrdersGetEvent(assignment.uuid, 1, 10),
                  );
                } else {
                  // No assignment: clear any old assignment subscriptions
                  getIt<TrackingSocketService>().syncActiveOrders([]);
                }
              }
              if (state is OrderCurrentAssignmentFailureState) {
                appSnackBar(context, AppColor.bright_red, state.message);
              }
            },
          ),
          BlocListener<FoodOrderCurrentAssignmentBloc, FoodOrderCurrentAssignmentState>(
            listener: (context, state) {
              if (state is FoodOrderCurrentAssignmentSuccessState) {
                final activeFood = state.data.data;
                if (activeFood != null && activeFood.uuId.isNotEmpty) {
                  getIt<TrackingSocketService>().syncActiveOrders([activeFood.uuId]);
                } else {
                  getIt<TrackingSocketService>().syncActiveOrders([]);
                }
              }
              if (state is FoodOrderCurrentAssignmentFailureState) {
                appSnackBar(context, AppColor.bright_red, state.message);
              }
            },
          ),
          BlocListener<OrderStartAssignmentBloc, OrderStartAssignmentState>(
            listener: (context, state) async {
              if (state is OrderStartAssignmentLoadingState) {
                setState(() => _isStartingAssignment = true);
              } else if (state is OrderStartAssignmentSuccessState) {
                setState(() => _isStartingAssignment = false);
                appSnackBar(
                  context,
                  AppColor.green,
                  state.data.message.isNotEmpty
                      ? state.data.message
                      : 'Assignment updated successfully',
                );
                
                if (_deliveryType?.toLowerCase() != "food") {
                  final assignmentUuid = state.data.data?.assignmentUuid;
                  final updatedOrders = state.data.data?.updatedOrders ?? [];
                  final orderUuids = updatedOrders
                      .map((o) => o.uuId)
                      .where((id) => id.isNotEmpty)
                      .toList();
                  final targetOrders = orderUuids.isNotEmpty
                      ? orderUuids
                      : (assignmentUuid != null && assignmentUuid.isNotEmpty
                          ? [assignmentUuid]
                          : <String>[]);

                  if (targetOrders.isNotEmpty) {
                    final session = await SessionManager.getUserSession();
                    final boyId = _deliveryBoyId ?? session?.data?.deliveryBoy?.id;
                    if (boyId != null) {
                      getIt<TrackingSocketService>().acceptDelivery(
                        deliveryId: boyId,
                        orderIds: targetOrders,
                      );
                    }
                  }

                  // At the same time call the /orders/current-assignment/orders api in background
                  if (assignmentUuid != null && assignmentUuid.isNotEmpty) {
                    _currentAssignmentOrdersBloc.add(
                      CurrentAssignmentOrdersGetEvent(assignmentUuid, 1, 100),
                    );
                  }
                }

                // Refresh current assignment and dashboard stats
                if (_deliveryType?.toLowerCase() == "food") {
                  _foodOrderCurrentAssignmentBloc.add(const FoodOrderCurrentAssignmentGetEvent());
                  _orderListBloc.add(const GetOrderListEvent(page: 1));
                } else {
                  _orderCurrentAssignmentBloc.add(const OrderCurrentAssignmentGetEvent());
                }
                _dashboardBloc.add(DashboardGetEvent());
              } else if (state is OrderStartAssignmentFailureState) {
                setState(() => _isStartingAssignment = false);
                appSnackBar(context, AppColor.bright_red, state.message);
              }
            },
          ),
          BlocListener<OrderAssignmentBloc, OrderAssignmentState>(
            listener: (context, state) async {
              if (state is OrderAssignmentLoadingState) {
                setState(() => _isStartingAssignment = true);
              } else if (state is OrderAssignmentSuccessState) {
                setState(() => _isStartingAssignment = false);
                
                // Stop any ringing notification sound
                NoficationService.cancelAll();

                appSnackBar(
                  context,
                  AppColor.green,
                  state.data.message.isNotEmpty
                      ? state.data.message
                      : 'Assignment updated successfully',
                );

                // --- Sockets for Accepted vs Rejected/Released Order ---
                final orderAssignment = state.data.data;
                final statusUpper = orderAssignment?.status.toUpperCase() ?? '';

                if (orderAssignment != null && statusUpper == 'DEL_ACCEPTED') {
                  final session = await SessionManager.getUserSession();
                  final boyId = (orderAssignment.deliveryBoyId != 0)
                      ? orderAssignment.deliveryBoyId
                      : (session?.data?.deliveryBoy?.id ?? _deliveryBoyId);

                  if (boyId != null) {
                    logger.i("DashboardScreen: Sending delivery:accepted for order ${orderAssignment.orderUuId}");
                    getIt<TrackingSocketService>().acceptDelivery(
                      deliveryId: boyId,
                      orderIds: [orderAssignment.orderUuId],
                    );
                  }
                } else if (orderAssignment != null && (statusUpper == 'REJECTED' || statusUpper == 'RELEASED')) {
                  logger.i("DashboardScreen: Order rejected/released. Removing from socket tracking: ${orderAssignment.orderUuId}");
                  getIt<TrackingSocketService>().releaseOrder(orderAssignment.orderUuId);
                }

                // Refresh current assignment and dashboard stats
                if (_deliveryType?.toLowerCase() == "food") {
                  _foodOrderCurrentAssignmentBloc.add(const FoodOrderCurrentAssignmentGetEvent());
                  _orderListBloc.add(const GetOrderListEvent(page: 1));
                } else {
                  _orderCurrentAssignmentBloc.add(const OrderCurrentAssignmentGetEvent());
                }
                _dashboardBloc.add(DashboardGetEvent());
              } else if (state is OrderAssignmentFailureState) {
                setState(() => _isStartingAssignment = false);
                appSnackBar(context, AppColor.bright_red, state.message);
              }
            },
          ),
          BlocListener<OrderListBloc, OrderListState>(
            listener: (context, state) {
              if (state is OrderListFailureState) {
                appSnackBar(context, AppColor.bright_red, state.message);
              }
            },
          ),
          BlocListener<AppUpdateBloc, AppUpdateState>(
            listener: (context, state) {
              if (state is AppUpdateSuccessState) {
                if (state.data.data != null) {
                  AppUpdateDialogWidget.checkAndShow(context, state.data.data!);
                }
              }
              if (state is AppUpdateFailureState) {
                // appSnackBar(context, AppColor.bright_red, state.message);
              }
            },
          ),
          BlocListener<CurrentAssignmentOrdersBloc, CurrentAssignmentOrdersState>(
            listener: (context, state) {
              if (state is CurrentAssignmentOrdersSuccessState) {
                if (_deliveryType?.toLowerCase() != "food") {
                  final orders = state.data.data;
                  if (orders.isNotEmpty) {
                    final orderIds = orders.map((o) => o.uuId).toList();
                    
                    SessionManager.getAuthToken().then((token) async {
                      if (token != null && token.isNotEmpty) {
                        final session = await SessionManager.getUserSession();
                        final deliveryId = _deliveryBoyId ?? session?.data?.deliveryBoy?.id;
                        if (deliveryId == null) {
                          logger.w("DashboardScreen: Delivery boy ID is missing.");
                          return;
                        }
                        final wsUrl = "${ApiUrl.socketUrl}?token=$token";
                        // final wsUrl = "http://192.168.1.28:8023?token=$token";
                        
                        logger.i("DashboardScreen: Connecting to Socket for Bulk/Mart at $wsUrl");
                        final socketService = getIt<TrackingSocketService>();
                        await socketService.startTracking(
                          socketUrl: wsUrl,
                          jwtToken: token,
                        );
                        
                        logger.i("DashboardScreen: Sending delivery:accepted for vegetable orders: $orderIds");
                        socketService.acceptDelivery(
                          deliveryId: deliveryId,
                          orderIds: orderIds,
                        );
                      } else {
                        logger.w("DashboardScreen: Auth token is empty, cannot connect socket.");
                      }
                    });
                  }
                }
              }
            },
          ),
        ],
        child: BlocProvider(
          create: (_) => getIt<OnlineStatusBloc>(),
          child: Builder(
            builder: (blocContext) {
              return BlocListener<OnlineStatusBloc, OnlineStatusState>(
                listener: (context, state) {
                  if (state is OnlineStatusLoadingState) {
                    setState(() => _isTogglingStatus = true);
                  } else if (state is OnlineStatusSuccessState) {
                    setState(() => _isTogglingStatus = false);
                    appSnackBar(
                      context,
                      AppColor.green,
                      state.data.message.isNotEmpty
                          ? state.data.message
                          : _isOnline
                              ? 'You are now Online'
                              : 'You are now Offline',
                    );
                  } else if (state is OnlineStatusFailureState) {
                    setState(() {
                      _isTogglingStatus = false;
                      _isOnline = !_isOnline;
                    });
                    appSnackBar(
                        context, AppColor.bright_red, state.message);
                  }
                },
                child: Scaffold(
                  backgroundColor: const Color(0xFFFFF9F5),
                  body: Stack(
                    children: [
                      RefreshIndicator(
                        color: AppColor.darkOrange,
                        onRefresh: () async {
                          _profileBloc.add(ProfileGetEvent());
                          _dashboardBloc.add(DashboardGetEvent());
                          if (_deliveryType?.toLowerCase() == "food") {
                            _foodOrderCurrentAssignmentBloc.add(const FoodOrderCurrentAssignmentGetEvent());
                            _orderListBloc.add(const GetOrderListEvent(page: 1));
                          } else {
                            _orderCurrentAssignmentBloc.add(const OrderCurrentAssignmentGetEvent());
                          }
                          // Give it a little time to show the indicator
                          await Future.delayed(const Duration(seconds: 1));
                        },
                        child: SingleChildScrollView(
                          physics: const AlwaysScrollableScrollPhysics(),
                          child: Column(
                            children: [
                              BlocBuilder<ProfileBloc, ProfileState>(
                                builder: (context, profileState) {
                                  final isProfileLoading = profileState is ProfileLoadingState;
                                  return InfoCardWidget(
                                    isOnline: _isOnline,
                                    userName: _userName,
                                    userPhone: _userPhone,
                                    userEmail: _userEmail,
                                    userImageUrl: _userImageUrl,
                                    isLoading: isProfileLoading,
                                    onOnlineToggle: (value) {
                                      setState(() => _isOnline = value);
                                      blocContext.read<OnlineStatusBloc>().add(
                                            OnlineStatusGetEvent(value),
                                          );
                                    },
                                  );
                                },
                              ),

                              const SizedBox(height: 20),

                              // Wallet / Earnings Card
                              Padding(
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 20.0),
                                child: WalletCardWidget(
                                  totalEarning: _totalEarning,
                                  todaysEarning: _todaysEarning,
                                  todaysCashOrderTotal: _todaysCashOrderTotal,
                                  avgRating: _avgRating,
                                  totalDeliveries: _totalDeliveries,
                                ),
                              ),

                              const SizedBox(height: 20),

                              // Order History Overview Cards
                              Padding(
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 20.0),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Text(
                                      'Order History Overview',
                                      style: TextStyle(
                                        color: AppColor.textPrimary,
                                        fontSize: 16,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    const SizedBox(height: 12),
                                    OrderHistoryOverviewWidget(
                                      deliveredCount: _deliveredCount,
                                      pendingCount: _pendingCount,
                                      cancelledCount: _cancelledCount,
                                    ),
                                  ],
                                ),
                              ),

                              const SizedBox(height: 20),

                              // Active Assignment Banner (Vegetable/Grocery/Mart)
                              if (_deliveryType?.toLowerCase() != "food")
                                BlocBuilder<OrderCurrentAssignmentBloc, OrderCurrentAssignmentState>(
                                  builder: (context, state) {
                                    if (state is OrderCurrentAssignmentLoadingState) {
                                      return _buildShimmerBanner();
                                    }

                                    if (state is OrderCurrentAssignmentSuccessState) {
                                      final assignment = state.data.data;
                                      if (assignment == null || assignment.orderCount == 0 || assignment.orderIds.isEmpty) {
                                        return const SizedBox.shrink();
                                      }
                                      final autoAssignMode = assignment.effectiveAutoAssignMode.isNotEmpty
                                          ? assignment.effectiveAutoAssignMode
                                          : state.data.autoAssignMode;
                                      
                                      return BlocBuilder<CurrentAssignmentOrdersBloc, CurrentAssignmentOrdersState>(
                                        builder: (context, ordersState) {
                                          String paymentMode = '';
                                          Order? order;
                                          if (ordersState is CurrentAssignmentOrdersSuccessState && ordersState.data.data.isNotEmpty) {
                                            paymentMode = ordersState.data.data.first.paymentMode;
                                            order = ordersState.data.data.first.toOrder();
                                          }
                                          return VegetableOrderActiveAssignmentWidget(
                                            orderCount: assignment.orderCount,
                                            status: assignment.status,
                                            uuid: assignment.uuid,
                                            paymentMode: paymentMode,
                                            autoAssignMode: autoAssignMode,
                                            assignment: assignment,
                                            order: order,
                                          );
                                        },
                                      );
                                    }

                                    return const SizedBox.shrink();
                                  },
                                ),

                              // Active Assignment Banner (Food)
                              if (_deliveryType?.toLowerCase() == "food")
                                BlocBuilder<FoodOrderCurrentAssignmentBloc, FoodOrderCurrentAssignmentState>(
                                  builder: (context, state) {
                                    if (state is FoodOrderCurrentAssignmentLoadingState) {
                                      return _buildShimmerBanner();
                                    }

                                    if (state is FoodOrderCurrentAssignmentSuccessState) {
                                      final activeOrder = state.data.data;
                                      if (activeOrder == null) return const SizedBox.shrink();

                                      return FoodOrderActiveAssignmentWidget(
                                        orderCount: 1, // Single order assignment usually for food
                                        assignmentStatus: activeOrder.assignmentStatus,
                                        orderStatus: activeOrder.orderStatus,
                                        uuid: activeOrder.uuId,
                                        paymentMode: activeOrder.paymentMode,
                                      );
                                    }

                                    return const SizedBox.shrink();
                                  },
                                ),

                              const SizedBox(height: 100),
                            ],
                          ),
                        ),
                      ),
                      if (_isStartingAssignment || _isTogglingStatus)
                        Container(
                          color: Colors.black.withValues(alpha: 0.35),
                          child: const Center(
                            child: CircularProgressIndicator(
                              color: AppColor.darkOrange,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _buildShimmerBanner() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20.0),
      child: Shimmer.fromColors(
        baseColor: Colors.grey.shade300,
        highlightColor: Colors.grey.shade100,
        child: Container(
          height: 80,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
          ),
        ),
      ),
    );
  }
}
