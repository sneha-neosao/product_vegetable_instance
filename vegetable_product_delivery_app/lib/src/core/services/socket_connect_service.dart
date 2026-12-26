import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:vegetable_product_delivery_app/src/core/session/session_manager.dart';
import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:socket_io_client/socket_io_client.dart' as IO;

import '../../configs/injector/injector.dart';

/// Centralized Socket.IO Manager for NS Delivery Boy App.
///
/// Responsibilities:
/// - Maintains exactly ONE authenticated Socket.IO connection.
/// - Registers all event listeners BEFORE connecting (one-time registration).
/// - Manages single current order/batch subscription state machine:
///   [currentSubscribedOrderId], [pendingSubscriptionOrderId], [confirmedSubscriptionOrderId], [subscribedOrderIds].
/// - Deduplicates rapid / repeated events.
/// - Handles reconnection, subscription restoration, and duty updates.
/// - Streams GPS updates throttled to 3 seconds during active deliveries.
/// - Handles terminal status unsubscription and cleanup.
class TrackingSocketService {
  static TrackingSocketService? _instance;

  factory TrackingSocketService() => _instance ??= TrackingSocketService._internal();

  late final Future<void> _initFuture;

  TrackingSocketService._internal() {
    _initFuture = _restoreSavedState();
  }

  // ===========================================================================
  // SOCKET INSTANCE
  // ===========================================================================

  IO.Socket? _socket;

  // ===========================================================================
  // CONFIGURATION & CREDENTIALS
  // ===========================================================================

  String? _socketUrl;
  String? _jwtToken;
  dynamic _deliveryId;
  final List<String> _activeOrderIds = [];

  // ===========================================================================
  // SUBSCRIPTION STATE MACHINE
  // ===========================================================================

  /// Primary order ID / batch UUID currently assigned to this delivery boy.
  String? _currentSubscribedOrderId;

  /// The order ID for which a subscription request has been emitted to the backend,
  /// but "order:subscribed" confirmation has not yet arrived.
  String? _pendingSubscriptionOrderId;

  /// The order ID confirmed by the backend via "order:subscribed".
  String? _confirmedSubscriptionOrderId;

  /// Set of all active order IDs subscribed under the current assignment batch.
  final Set<String> _subscribedOrderIds = {};

  // ===========================================================================
  // STREAMS & NOTIFIERS
  // ===========================================================================

  final StreamController<Map<String, dynamic>> _messageController =
      StreamController<Map<String, dynamic>>.broadcast();

  final StreamController<bool> _connectionController =
      StreamController<bool>.broadcast();

  final StreamController<String?> _subscriptionController =
      StreamController<String?>.broadcast();

  Stream<Map<String, dynamic>> get messageStream => _messageController.stream;

  Stream<bool> get connectionStream => _connectionController.stream;

  Stream<String?> get subscriptionStream => _subscriptionController.stream;

  // ===========================================================================
  // GPS & CONNECTIVITY SUBSCRIPTIONS
  // ===========================================================================

  StreamSubscription<Position>? _positionSubscription;
  StreamSubscription<List<ConnectivityResult>>? _connectivitySubscription;
  Timer? _connectivityDebounceTimer;

  // ===========================================================================
  // STATE FLAGS & TIMESTAMPS
  // ===========================================================================

  bool _isConnecting = false;
  bool _manuallyDisconnected = false;
  bool _trackingStarted = false;
  bool _disposed = false;
  DateTime? _lastLocationSentAt;

  /// Deduplication cache: key -> timestamp
  final Map<String, DateTime> _recentEvents = {};

  // ===========================================================================
  // CONSTANTS
  // ===========================================================================

  static const Duration locationInterval = Duration(seconds: 3);
  static const Duration connectionTimeout = Duration(seconds: 10);
  static const String keyActiveOrderIds = 'bg_active_order_ids';
  static const String keySubscribedOrderId = 'bg_current_subscribed_order_id';

  // ===========================================================================
  // GETTERS
  // ===========================================================================

  bool get isConnected => _socket?.connected == true;

  bool get isTracking => _trackingStarted;

  String? get currentSubscribedOrderId => _currentSubscribedOrderId;

  String? get pendingSubscriptionOrderId => _pendingSubscriptionOrderId;

  String? get confirmedSubscriptionOrderId => _confirmedSubscriptionOrderId;

  List<String> get activeOrderIds => List.unmodifiable(_activeOrderIds);

  Set<String> get subscribedOrderIds => Set.unmodifiable(_subscribedOrderIds);

  dynamic get deliveryId => _deliveryId;

  // ===========================================================================
  // RESTORE SAVED STATE (AWAITED BEFORE START)
  // ===========================================================================

  Future<void> _restoreSavedState() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final savedOrders = prefs.getStringList(keyActiveOrderIds);
      final savedSubscribed = prefs.getString(keySubscribedOrderId);

      if (savedOrders != null && savedOrders.isNotEmpty) {
        _activeOrderIds.clear();
        _activeOrderIds.addAll(savedOrders);
        _subscribedOrderIds.addAll(savedOrders);
      }
      if (savedSubscribed != null && savedSubscribed.isNotEmpty) {
        _currentSubscribedOrderId = savedSubscribed;
        _subscribedOrderIds.add(savedSubscribed);
      }
      logger.i('SocketManager: Saved state restored successfully: $_activeOrderIds');
    } catch (e) {
      logger.d('SocketManager: Error restoring state: $e');
    }
  }

  Future<void> _persistState() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (_activeOrderIds.isNotEmpty) {
        await prefs.setStringList(keyActiveOrderIds, _activeOrderIds);
      } else {
        await prefs.remove(keyActiveOrderIds);
      }

      if (_currentSubscribedOrderId != null) {
        await prefs.setString(keySubscribedOrderId, _currentSubscribedOrderId!);
      } else {
        await prefs.remove(keySubscribedOrderId);
      }
    } catch (_) {}
  }

  // ===========================================================================
  // START SOCKET & CONNECT (CENTRALIZED INITIALIZATION)
  // ===========================================================================

  /// Initializes the centralized socket connection for the logged-in delivery boy.
  ///
  /// Safe to call multiple times: reuses the existing connection if URL and
  /// token match and the socket is already connected or currently connecting.
  Future<void> startTracking({
    required String socketUrl,
    required String jwtToken,
    dynamic deliveryBoyId,
  }) async {
    if (_disposed) {
      logger.w('SocketManager: Service already disposed');
      return;
    }

    // FIX 1: Wait for persistent state restoration to finish before proceeding
    await _initFuture;

    _socketUrl = socketUrl;
    _jwtToken = jwtToken;
    if (deliveryBoyId != null) {
      _deliveryId = deliveryBoyId;
    }
    _manuallyDisconnected = false;

    _initConnectivityListener();

    // If already connected with same socket, just refresh geo update and return
    if (_socket != null && _socket!.connected) {
      logger.i('SocketManager: Already connected. Emitting delivery:geo_update.');
      sendDeliveryGeoUpdate();
      return;
    }

    // If currently connecting, avoid creating another socket instance
    if (_isConnecting) {
      logger.i('SocketManager: Connection already in progress. Skipping duplicate connect.');
      return;
    }

    await _connect();
  }

  void _initConnectivityListener() {
    _connectivitySubscription?.cancel();
    _connectivitySubscription = Connectivity().onConnectivityChanged.listen((results) {
      final isOnline = results.any((r) => r != ConnectivityResult.none);
      _connectivityDebounceTimer?.cancel();
      if (isOnline) {
        // Debounce for 1500ms to allow mobile network handover (WiFi -> LTE -> 3G) to stabilize
        _connectivityDebounceTimer = Timer(const Duration(milliseconds: 1500), () {
          if (_disposed || _manuallyDisconnected) return;
          logger.i('SocketManager: Internet restored ($results) and stable. Checking socket connection...');
          if (_socket != null && !_socket!.connected && !_isConnecting) {
            _socket!.connect();
          } else if (_socket == null && _socketUrl != null && _jwtToken != null) {
            _connect();
          }
        });
      } else {
        logger.w('SocketManager: Internet connection lost.');
      }
    });
  }

  // ===========================================================================
  // CONNECT IMPLEMENTATION
  // ===========================================================================

  Future<void> _connect() async {
    if (_disposed || _manuallyDisconnected) return;

    if (_socketUrl == null || _jwtToken == null) {
      logger.e('SocketManager: Socket URL or JWT token is missing');
      return;
    }

    if (isConnected) {
      logger.i('SocketManager: Already connected to $_socketUrl');
      return;
    }

    _isConnecting = true;

    try {
      // Clean up previous instance cleanly
      if (_socket != null) {
        try {
          _socket!.disconnect();
          _socket!.dispose();
        } catch (_) {}
        _socket = null;
      }

      logger.i('SocketManager: Connecting single socket to $_socketUrl');

      final options = IO.OptionBuilder()
          .setTransports(['websocket'])
          .disableAutoConnect()
          .enableReconnection()
          .setReconnectionAttempts(double.infinity)
          .setReconnectionDelay(1000)
          .setReconnectionDelayMax(5000)
          .setTimeout(connectionTimeout.inMilliseconds)
          .setQuery({'token': _jwtToken!})
          .enableForceNew()
          .build();

      _socket = IO.io(_socketUrl!, options);

      // CRITICAL: Register ALL event listeners BEFORE connecting!
      _registerSocketListeners();

      // Initiate connection
      _socket!.connect();
    } catch (e, stackTrace) {
      _isConnecting = false;
      logger.e('SocketManager: Connection exception: $e', error: e, stackTrace: stackTrace);
    }
  }

  // ===========================================================================
  // REGISTER ALL SOCKET LISTENERS (BEFORE CONNECT)
  // ===========================================================================

  void _registerSocketListeners() {
    final socket = _socket;
    if (socket == null) return;

    // -------------------------------------------------------------------------
    // CONNECTED
    // -------------------------------------------------------------------------
    socket.onConnect((_) {
      _isConnecting = false;
      logger.i('SocketManager: Socket.IO connected. Socket ID: ${socket.id}');
      _connectionController.add(true);

      // 1. Emit live delivery:geo_update
      sendDeliveryGeoUpdate();

      // 2. Restore pending / confirmed subscription if active orders exist
      _restoreSubscriptionOnConnect();

      // 3. Resume GPS location stream if an active order is being tracked
      if (_currentSubscribedOrderId != null && !_trackingStarted) {
        _startLocationUpdates();
      }

      // FIX 5: Notify app on connection to sync true state with REST API
      _addMessage('socket:reconnected', {'event': 'socket:reconnected'});
    });

    // -------------------------------------------------------------------------
    // CONNECT ERROR
    // -------------------------------------------------------------------------
    socket.onConnectError((error) {
      _isConnecting = false;
      logger.e('SocketManager: Socket connection error: $error');
      _connectionController.add(false);
    });

    // -------------------------------------------------------------------------
    // DISCONNECTED
    // -------------------------------------------------------------------------
    socket.onDisconnect((reason) {
      _isConnecting = false;
      logger.w('SocketManager: Socket disconnected: $reason');
      _connectionController.add(false);

      // Clear confirmed subscription state because server may have dropped socket from room
      _confirmedSubscriptionOrderId = null;
      _pendingSubscriptionOrderId = null;
      _subscriptionController.add(null);

      // FIX 4: Do NOT use manual Future.delayed timers here.
      // Socket.IO's internal engine already applies automatic exponential backoff!
    });

    // -------------------------------------------------------------------------
    // RECONNECT
    // -------------------------------------------------------------------------
    socket.onReconnect((attempt) {
      _isConnecting = false;
      logger.i('SocketManager: Reconnected successfully. Attempt: $attempt');
      _connectionController.add(true);

      sendDeliveryGeoUpdate();
      _restoreSubscriptionOnConnect();

      if (_currentSubscribedOrderId != null && !_trackingStarted) {
        _startLocationUpdates();
      }

      // FIX 5: Long Offline Protection - trigger REST sync on reconnect
      _addMessage('socket:reconnected', {'attempt': attempt});
    });

    socket.onReconnectAttempt((attempt) {
      logger.i('SocketManager: Reconnect attempt: $attempt');
    });

    socket.onReconnectError((error) {
      logger.e('SocketManager: Reconnect error: $error');
    });

    socket.onReconnectFailed((_) {
      _isConnecting = false;
      logger.e('SocketManager: Reconnection attempt cycle failed. Socket.IO will continue retrying...');
      _connectionController.add(false);
    });

    socket.onError((error) {
      logger.e('SocketManager: Socket error: $error');
    });

    // -------------------------------------------------------------------------
    // SERVER BUSINESS EVENTS
    // -------------------------------------------------------------------------

    // 1. Order Subscribed Confirmation
    socket.on('order:subscribed', _handleOrderSubscribed);

    // 2. Force Assignment / Order Assigned
    socket.on('order:assigned', _handleOrderAssigned);

    // 3. Normal Dispatch Offer
    socket.on('trip:offered', _handleTripOffered);

    // 4. Offer Expired
    socket.on('trip:offer_expired', _handleTripOfferExpired);

    // 5. Order Completed / Delivered
    socket.on('order:completed', _handleOrderCompleted);

    // 6. Order Updated
    socket.on('order:updated', _handleOrderUpdated);

    // 7. Order Reassigned / Unassigned
    socket.on('order:reassigned', _handleOrderReassigned);
    socket.on('order:unassigned', _handleOrderReassigned);

    // 8. Location ACK
    socket.on('location:ack', _handleLocationAck);

    // 9. Generic error
    socket.on('error', _handleServerError);

    // 10. Log all incoming events for full traceability
    socket.onAny((event, data) {
      logger.i('SocketManager: [INCOMING EVENT] "$event" => $data');
    });
  }

  // ===========================================================================
  // DEDUPLICATION
  // ===========================================================================

  bool _isDuplicateEvent(String event, dynamic data) {
    String id = '';
    if (data is Map) {
      id = (data['order_id'] ??
              data['order_uuid'] ??
              data['uuid'] ??
              data['assignment_uuid'] ??
              data['trip_id'] ??
              data['id'] ??
              '')
          .toString();
    } else if (data != null) {
      id = data.toString();
    }

    final key = '$event:$id';
    final now = DateTime.now();
    final lastSeen = _recentEvents[key];

    if (lastSeen != null && now.difference(lastSeen).inMilliseconds < 2500) {
      logger.d('SocketManager: Duplicate event suppressed: $key');
      return true;
    }

    _recentEvents[key] = now;

    // Prune old entries
    if (_recentEvents.length > 100) {
      _recentEvents.removeWhere((_, time) => now.difference(time).inSeconds > 30);
    }

    return false;
  }

  // ===========================================================================
  // ORDER SUBSCRIPTION STATE MANAGEMENT
  // ===========================================================================

  /// Requests subscription to the delivery boy's current assignment or sub-order.
  ///
  /// - Marks subscription as pending.
  /// - Deduplicates repeated calls if already pending or confirmed.
  /// - Supports multiple orders within the same batch assignment without dropping others.
  void subscribeOrder(String orderId) {
    if (orderId.trim().isEmpty) return;
    final normalizedId = orderId.trim();

    // Check if already subscribed or pending
    if (_pendingSubscriptionOrderId == normalizedId ||
        _confirmedSubscriptionOrderId == normalizedId ||
        _subscribedOrderIds.contains(normalizedId)) {
      logger.d(
          'SocketManager: Order $normalizedId is already subscribed or pending. Skipping duplicate.');
      return;
    }

    _currentSubscribedOrderId = normalizedId;
    _pendingSubscriptionOrderId = normalizedId;
    _confirmedSubscriptionOrderId = null;
    _subscribedOrderIds.add(normalizedId);

    if (!_activeOrderIds.contains(normalizedId)) {
      _activeOrderIds.add(normalizedId);
    }

    _persistState();
    _subscriptionController.add(normalizedId);

    if (isConnected) {
      _emitSubscribe(normalizedId);
    } else {
      logger.i(
          'SocketManager: Socket not connected yet. Order $normalizedId queued for subscription on connect.');
    }
  }

  /// Subscribes to multiple order IDs (batch/bulk) simultaneously without overriding each other.
  void subscribeOrders(List<String> orderIds) {
    for (final id in orderIds) {
      subscribeOrder(id);
    }
  }

  /// Synchronizes active subscriptions with the backend database.
  ///
  /// Any order IDs currently in [_subscribedOrderIds] or [_activeOrderIds]
  /// that are NOT present in [validOrderIds] are treated as obsolete (e.g., cancelled
  /// or reassigned while offline) and are cleanly unsubscribed and purged from memory.
  void syncActiveOrders(List<String> validOrderIds) {
    final validSet = validOrderIds
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toSet();

    // 1. Purge any obsolete order IDs that were tracked locally but no longer exist on server
    final obsoleteIds = _subscribedOrderIds
        .where((id) => !validSet.contains(id))
        .toList();

    for (final obsoleteId in obsoleteIds) {
      logger.i('SocketManager: Purging obsolete/cancelled ghost order from subscriptions: $obsoleteId');
      if (isConnected) {
        _emitUnsubscribe(obsoleteId);
      }
      _subscribedOrderIds.remove(obsoleteId);
      _activeOrderIds.remove(obsoleteId);
    }

    // Also purge from _activeOrderIds if any stale ones remain
    _activeOrderIds.removeWhere((id) => !validSet.contains(id));

    // 2. Subscribe to any new valid IDs that were not yet subscribed
    for (final validId in validSet) {
      if (!_subscribedOrderIds.contains(validId)) {
        subscribeOrder(validId);
      }
    }

    // 3. Update currentSubscribedOrderId
    if (validSet.isNotEmpty) {
      if (_currentSubscribedOrderId == null || !validSet.contains(_currentSubscribedOrderId)) {
        _currentSubscribedOrderId = validSet.first;
      }
    } else {
      _currentSubscribedOrderId = null;
      _pendingSubscriptionOrderId = null;
      _confirmedSubscriptionOrderId = null;
      stopTracking();
    }

    _persistState();
    _subscriptionController.add(_currentSubscribedOrderId);
    logger.i('SocketManager: Subscriptions synchronized with database. Active: $_subscribedOrderIds');
  }

  void _emitSubscribe(String orderId) {
    final Map<String, dynamic> payload = {
      'order_id': orderId,
      if (_deliveryId != null) 'delivery_id': _deliveryId,
    };
    logger.i('SocketManager: [OUTGOING EVENT] "order:subscribe" => $payload');
    _socket?.emit('order:subscribe', payload);
  }

  void _handleOrderSubscribed(dynamic data) {
    logger.i('SocketManager: [INCOMING EVENT] "order:subscribed" => $data');

    String? orderId;
    if (data is Map) {
      orderId = (data['order_id'] ?? data['orderId'] ?? data['uuid'] ?? data['id'])?.toString();
    } else if (data is String) {
      orderId = data;
    }

    // Default to pending / current order if backend didn't specify in payload
    orderId ??= _pendingSubscriptionOrderId ?? _currentSubscribedOrderId;

    if (orderId != null) {
      _confirmedSubscriptionOrderId = orderId;
      _pendingSubscriptionOrderId = null;
      _subscribedOrderIds.add(orderId);
      _persistState();
      _subscriptionController.add(orderId);
      logger.i('SocketManager: Order subscription confirmed by server: $orderId');
    }

    _addMessage('order:subscribed', data);
  }

  /// Unsubscribes from an order and cleans up its tracking state.
  void unsubscribeOrder(String orderId) {
    if (orderId.trim().isEmpty) return;
    final normalizedId = orderId.trim();

    logger.i('SocketManager: Unsubscribing from order: $normalizedId');

    if (isConnected) {
      _emitUnsubscribe(normalizedId);
    }

    _subscribedOrderIds.remove(normalizedId);
    _activeOrderIds.remove(normalizedId);

    if (_currentSubscribedOrderId == normalizedId) {
      _currentSubscribedOrderId = _subscribedOrderIds.isNotEmpty ? _subscribedOrderIds.last : null;
      _pendingSubscriptionOrderId = null;
      _confirmedSubscriptionOrderId = null;
      _subscriptionController.add(_currentSubscribedOrderId);
    }

    _persistState();

    if (_subscribedOrderIds.isEmpty && _activeOrderIds.isEmpty) {
      stopTracking();
    }
  }

  void _emitUnsubscribe(String orderId) {
    final Map<String, dynamic> payload = {
      'order_id': orderId,
      if (_deliveryId != null) 'delivery_id': _deliveryId,
    };
    logger.i('SocketManager: [OUTGOING EVENT] "order:unsubscribe" => $payload');
    _socket?.emit('order:unsubscribe', payload);
  }

  /// Restores order subscription after connect or reconnect.
  void _restoreSubscriptionOnConnect() {
    if (_subscribedOrderIds.isNotEmpty) {
      logger.i(
          'SocketManager: Restoring subscriptions for orders: $_subscribedOrderIds');
      for (final id in _subscribedOrderIds) {
        _emitSubscribe(id);
      }
    } else if (_currentSubscribedOrderId != null && _currentSubscribedOrderId!.isNotEmpty) {
      logger.i(
          'SocketManager: Restoring subscription for order: $_currentSubscribedOrderId');
      _emitSubscribe(_currentSubscribedOrderId!);
    }
  }

  // ===========================================================================
  // FORCE ASSIGNMENT & SERVER EVENT HANDLERS
  // ===========================================================================

  void _handleOrderAssigned(dynamic data) {
    if (_isDuplicateEvent('order:assigned', data)) return;

    logger.i('SocketManager: [INCOMING EVENT] "order:assigned" => $data');

    String? orderId;
    if (data is Map) {
      orderId = (data['order_uuid'] ??
              data['order_id'] ??
              data['uuid'] ??
              data['id'] ??
              data['data']?['uuid'] ??
              data['data']?['order_uuid'])
          ?.toString();
    }

    if (orderId != null && orderId.isNotEmpty) {
      subscribeOrder(orderId);
    }

    _addMessage('order:assigned', data);
  }

  void _handleTripOffered(dynamic data) {
    if (_isDuplicateEvent('trip:offered', data)) return;
    logger.i('SocketManager: [INCOMING EVENT] "trip:offered" => $data');
    _addMessage('trip:offered', data);
  }

  void _handleTripOfferExpired(dynamic data) {
    if (_isDuplicateEvent('trip:offer_expired', data)) return;
    logger.i('SocketManager: [INCOMING EVENT] "trip:offer_expired" => $data');
    _addMessage('trip:offer_expired', data);
  }

  void _handleOrderCompleted(dynamic data) {
    logger.i('SocketManager: [INCOMING EVENT] "order:completed" => $data');

    String? orderId;
    if (data is Map) {
      orderId = (data['order_id'] ?? data['order_uuid'] ?? data['uuid'])?.toString();
    }

    if (orderId != null && orderId.isNotEmpty) {
      unsubscribeOrder(orderId);
    } else if (_currentSubscribedOrderId != null) {
      unsubscribeOrder(_currentSubscribedOrderId!);
    }

    _addMessage('order:completed', data);
  }

  void _handleOrderUpdated(dynamic data) {
    logger.i('SocketManager: [INCOMING EVENT] "order:updated" => $data');

    if (data is Map) {
      final status = (data['status'] ?? data['order_status'] ?? '').toString().toUpperCase();
      final orderId = (data['order_id'] ?? data['order_uuid'] ?? data['uuid'])?.toString();

      if (status == 'DELIVERED' || status == 'CANCELLED' || status == 'REJECTED') {
        if (orderId != null && orderId.isNotEmpty) {
          unsubscribeOrder(orderId);
        } else if (_currentSubscribedOrderId != null) {
          unsubscribeOrder(_currentSubscribedOrderId!);
        }
      }
    }

    _addMessage('order:updated', data);
  }

  void _handleOrderReassigned(dynamic data) {
    logger.i('SocketManager: [INCOMING EVENT] Reassignment event => $data');

    String? orderId;
    if (data is Map) {
      orderId = (data['order_id'] ?? data['order_uuid'] ?? data['uuid'])?.toString();
    }

    if (orderId != null && _subscribedOrderIds.contains(orderId)) {
      unsubscribeOrder(orderId);
    } else if (_currentSubscribedOrderId != null) {
      unsubscribeOrder(_currentSubscribedOrderId!);
    }

    _addMessage('order:reassigned', data);
  }

  void _handleLocationAck(dynamic data) {
    _addMessage('location:ack', data);
  }

  void _handleServerError(dynamic data) {
    logger.e('SocketManager: Server error: $data');
    _addMessage('error', data);
  }

  // ===========================================================================
  // ACCEPT / RELEASE / COMPLETE DELIVERY
  // ===========================================================================

  /// Call after the delivery boy accepts an assignment via the existing API.
  void acceptDelivery({
    required dynamic deliveryId,
    required List<String> orderIds,
  }) {
    if (orderIds.isEmpty) {
      logger.w('SocketManager: No order IDs supplied to acceptDelivery');
      return;
    }

    _deliveryId = deliveryId;
    _activeOrderIds.clear();
    _activeOrderIds.addAll(orderIds);
    _subscribedOrderIds.addAll(orderIds);
    _persistState();

    // Subscribe to active orders
    subscribeOrders(orderIds);

    // Start GPS tracking
    _startLocationUpdates();

    if (isConnected) {
      _sendAcceptDelivery();
    } else {
      logger.i(
          'SocketManager: Socket not connected yet. Will send delivery:accepted upon connect.');
    }
  }

  void _sendAcceptDelivery() {
    if (_activeOrderIds.isEmpty) return;

    final Map<String, dynamic> payload = {
      if (_deliveryId != null) 'delivery_id': _deliveryId,
      'order_id': _activeOrderIds.first,
      'order_ids': _activeOrderIds,
    };

    logger.i('SocketManager: [OUTGOING EVENT] "delivery:accepted" => $payload');
    _socket?.emit('delivery:accepted', payload);

    for (final id in _activeOrderIds) {
      _emitSubscribe(id);
    }
  }

  /// Call after the delivery boy releases or rejects an order via the existing API.
  void releaseOrder(String orderId) {
    logger.i('SocketManager: Releasing order: $orderId');
    unsubscribeOrder(orderId);
  }

  /// Call when delivery boy marks an order as DELIVERED via the existing API.
  void completeOrder(String orderId) {
    if (isConnected) {
      final payload = {
        'order_id': orderId,
        if (_deliveryId != null) 'delivery_id': _deliveryId,
      };
      logger.i('SocketManager: [OUTGOING EVENT] "order:delivered" => $payload');
      _socket?.emit('order:delivered', payload);
    }

    unsubscribeOrder(orderId);
  }

  // ===========================================================================
  // LOCATION & DUTY STREAMING (BACKGROUND SAFE)
  // ===========================================================================

  /// Emits delivery:geo_update with delivery boy's live coordinates.
  Future<void> sendDeliveryGeoUpdate({
    dynamic deliveryBoyId,
    double? lat,
    double? long,
    bool? status,
  }) async {
    try {
      dynamic boyId = deliveryBoyId ?? _deliveryId;
      bool currentStatus = status ?? true;

      final session = await SessionManager.getUserSession();
      if (boyId == null) {
        boyId = session?.data?.deliveryBoy?.id ?? session?.data?.deliveryBoy?.uuId;
      }
      if (status == null && session?.data?.deliveryBoy != null) {
        currentStatus = session?.data?.deliveryBoy?.isActive ?? true;
      }

      double latitude = lat ?? 0.0;
      double longitude = long ?? 0.0;

      if (lat == null || long == null) {
        try {
          final serviceEnabled = await Geolocator.isLocationServiceEnabled();
          if (!serviceEnabled) {
            logger.w('SocketManager: Location service disabled. Skipping geo_update.');
            return;
          }

          // FIX 2: Only check permissions, NEVER requestPermission in background
          final permission = await Geolocator.checkPermission();
          if (permission == LocationPermission.denied ||
              permission == LocationPermission.deniedForever) {
            logger.d('SocketManager: Location permission not granted. Skipping geo update.');
            return;
          }

          Position? position;
          try {
            position = await Geolocator.getCurrentPosition(
              locationSettings: const LocationSettings(
                accuracy: LocationAccuracy.high,
                timeLimit: Duration(seconds: 6),
              ),
            );
          } catch (_) {
            position = await Geolocator.getCurrentPosition(
              locationSettings: const LocationSettings(
                accuracy: LocationAccuracy.medium,
                timeLimit: Duration(seconds: 4),
              ),
            );
          }

          if (position != null) {
            latitude = position.latitude;
            longitude = position.longitude;
          }
        } catch (e) {
          logger.d('SocketManager: Could not get position for geo_update: $e');
        }
      }

      if (latitude == 0.0 && longitude == 0.0) return;

      final Map<String, dynamic> payload = {
        'delivery_boy_id': boyId ?? 0,
        'lat': latitude,
        'long': longitude,
        'status': currentStatus,
      };

      logger.i('SocketManager: [OUTGOING EVENT] "delivery:geo_update" => $payload');
      if (_socket != null && isConnected) {
        _socket!.emit('delivery:geo_update', payload);
      }
    } catch (e) {
      logger.e('SocketManager: Error sending delivery:geo_update: $e');
    }
  }

  Future<void> _startLocationUpdates() async {
    if (_trackingStarted) {
      logger.d('SocketManager: Location tracking already active.');
      return;
    }

    if (_currentSubscribedOrderId == null && _activeOrderIds.isEmpty) {
      logger.w('SocketManager: No active order to track. GPS stream not started.');
      return;
    }

    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        logger.w('SocketManager: Location service disabled.');
        return;
      }

      // FIX 2: Only check permissions, NEVER requestPermission in background
      final permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        logger.w('SocketManager: Location permission not granted. Skipping GPS start.');
        return;
      }

      await _positionSubscription?.cancel();
      _positionSubscription = null;

      late final LocationSettings locationSettings;

      if (defaultTargetPlatform == TargetPlatform.android) {
        locationSettings = AndroidSettings(
          accuracy: LocationAccuracy.high,
          distanceFilter: 1,
          forceLocationManager: false,
          intervalDuration: const Duration(seconds: 10), // 10s polling interval when stationary
          foregroundNotificationConfig: const ForegroundNotificationConfig(
            notificationTitle: 'NS Delivery - Active Duty',
            notificationText: 'Streaming live GPS location for delivery fulfillment.',
            notificationIcon: AndroidResource(name: 'ic_launcher', defType: 'mipmap'),
            enableWakeLock: true,
          ),
        );
      } else if (defaultTargetPlatform == TargetPlatform.iOS ||
          defaultTargetPlatform == TargetPlatform.macOS) {
        locationSettings = AppleSettings(
          accuracy: LocationAccuracy.high,
          activityType: ActivityType.fitness,
          distanceFilter: 1,
          showBackgroundLocationIndicator: true,
          allowBackgroundLocationUpdates: true,
        );
      } else {
        locationSettings = const LocationSettings(
          accuracy: LocationAccuracy.high,
          distanceFilter: 1,
        );
      }

      _positionSubscription = Geolocator.getPositionStream(
        locationSettings: locationSettings,
      ).listen(
        (Position position) => _sendLocation(position),
        onError: (error) {
          logger.e('SocketManager: GPS stream error: $error');
        },
      );

      _trackingStarted = true;
      logger.i('SocketManager: Foreground GPS tracking started');

      // Send immediate initial fix
      try {
        final initialPos = await Geolocator.getCurrentPosition(
          locationSettings: const LocationSettings(accuracy: LocationAccuracy.best),
        );
        _sendLocation(initialPos, force: true);
      } catch (_) {}
    } catch (e, stackTrace) {
      logger.e('SocketManager: Failed to start GPS: $e', error: e, stackTrace: stackTrace);
    }
  }

  void _sendLocation(Position position, {bool force = false}) {
    if (!isConnected) return;
    if (_currentSubscribedOrderId == null && _activeOrderIds.isEmpty) return;

    final now = DateTime.now();
    if (!force &&
        _lastLocationSentAt != null &&
        now.difference(_lastLocationSentAt!) < locationInterval) {
      return;
    }

    final String? primaryOrderId = _currentSubscribedOrderId ??
        (_activeOrderIds.isNotEmpty ? _activeOrderIds.first : null);

    final payload = {
      if (_deliveryId != null) 'delivery_id': _deliveryId,
      'lat': position.latitude,
      'lng': position.longitude,
      'bearing': position.heading,
      'speed': position.speed,
      'accuracy': position.accuracy,
      'timestamp': now.toUtc().toIso8601String(),
      if (primaryOrderId != null) 'order_id': primaryOrderId,
      if (_activeOrderIds.isNotEmpty) 'order_ids': _activeOrderIds,
    };

    try {
      _socket?.emit('location:update', payload);
      _lastLocationSentAt = now;
      logger.d(
        'SocketManager: location:update emitted for $primaryOrderId '
        'lat=${position.latitude}, lng=${position.longitude}',
      );
    } catch (e) {
      logger.e('SocketManager: Failed to emit location:update: $e');
    }
  }

  void stopTracking() {
    logger.i('SocketManager: Stopping GPS tracking');
    _positionSubscription?.cancel();
    _positionSubscription = null;
    _trackingStarted = false;
    _lastLocationSentAt = null;
  }

  // ===========================================================================
  // FOREGROUND RESUME / RECHECK
  // ===========================================================================

  /// Reconnects the socket if disconnected. Safe to call on app resume.
  Future<void> checkAndReconnect() async {
    if (_disposed || _manuallyDisconnected) return;

    if (!isConnected && !_isConnecting) {
      logger.i('SocketManager: checkAndReconnect - Reconnecting socket...');
      if (_socket != null) {
        _socket!.connect();
      } else if (_socketUrl != null && _jwtToken != null) {
        _connect();
      }
    } else if (isConnected && _confirmedSubscriptionOrderId == null && _currentSubscribedOrderId != null) {
      _restoreSubscriptionOnConnect();
    }
  }

  // ===========================================================================
  // MESSAGE STREAM DISPATCH
  // ===========================================================================

  void _addMessage(String event, dynamic data) {
    if (_messageController.isClosed) return;

    final Map<String, dynamic> message;
    if (data is Map) {
      message = {
        'event': event,
        ...Map<String, dynamic>.from(data),
      };
    } else {
      message = {
        'event': event,
        'data': data,
      };
    }

    _messageController.add(message);
  }

  void sendMessage(String event, [dynamic data]) {
    if (!isConnected) {
      logger.w('SocketManager: Cannot send $event, socket not connected.');
      return;
    }

    logger.i('SocketManager: [OUTGOING EVENT] "$event" => $data');
    if (data == null) {
      _socket!.emit(event);
    } else {
      _socket!.emit(event, data);
    }
  }

  // ===========================================================================
  // CLEAR ACTIVE ASSIGNMENTS
  // ===========================================================================

  void clearActiveOrders() {
    logger.i('SocketManager: Clearing all active assignments');
    for (final id in _subscribedOrderIds) {
      _emitUnsubscribe(id);
    }
    _activeOrderIds.clear();
    _subscribedOrderIds.clear();
    _currentSubscribedOrderId = null;
    _pendingSubscriptionOrderId = null;
    _confirmedSubscriptionOrderId = null;
    _persistState();
    stopTracking();
  }

  // ===========================================================================
  // DISCONNECT & DISPOSE
  // ===========================================================================

  void disconnect() {
    logger.i('SocketManager: Manual disconnect requested');
    _manuallyDisconnected = true;
    _isConnecting = false;

    stopTracking();

    _activeOrderIds.clear();
    _subscribedOrderIds.clear();
    _currentSubscribedOrderId = null;
    _pendingSubscriptionOrderId = null;
    _confirmedSubscriptionOrderId = null;
    _deliveryId = null;

    try {
      _socket?.disconnect();
      _socket?.dispose();
    } catch (_) {}
    _socket = null;

    _connectionController.add(false);
  }

  void dispose() {
    if (_disposed) return;
    _disposed = true;

    logger.i('SocketManager: Disposing service');
    _connectivityDebounceTimer?.cancel();
    _connectivityDebounceTimer = null;
    _connectivitySubscription?.cancel();
    _connectivitySubscription = null;

    disconnect();

    _messageController.close();
    _connectionController.close();
    _subscriptionController.close();
  }
}

/// Type alias providing clean SocketManager naming while preserving backwards compatibility
typedef SocketManager = TrackingSocketService;
