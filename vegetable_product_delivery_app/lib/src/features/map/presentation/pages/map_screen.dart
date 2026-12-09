import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'dart:ui' as ui;
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:vegetable_product_delivery_app/src/remote/models/order_model/food_order_model/order_list_response.dart';
import 'package:vegetable_product_delivery_app/src/core/theme/app_color.dart';
import 'package:go_router/go_router.dart';
import 'package:geolocator/geolocator.dart';
import 'package:dio/dio.dart';
import 'dart:async';
import 'package:vegetable_product_delivery_app/src/configs/injector/injector.dart';
import 'package:vegetable_product_delivery_app/src/configs/injector/injector_conf.dart';
import 'package:vegetable_product_delivery_app/src/core/session/session_manager.dart';

class MapScreen extends StatefulWidget {
  final List<Order> orders;

  const MapScreen({super.key, required this.orders});

  @override
  State<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends State<MapScreen> with TickerProviderStateMixin {
  late GoogleMapController _mapController;
  final Map<MarkerId, Marker> _markers = {};
  final Set<Polyline> _polylines = {};
  bool _isLoading = true;
  Position? _currentPosition;
  StreamSubscription<Position>? _positionStreamSubscription;
  BitmapDescriptor? _userMarkerIcon;

  AnimationController? _markerAnimController;
  LatLng? _oldLocation;

  static const String _googleApiKey = "AIzaSyCZw4DVNyJwP85ZeDG1y_x8DLQ7bF8J0EU";

  @override
  void initState() {
    super.initState();
    _initMapData(); // _startLocationUpdates is called inside after icon loads
    _initSocket();
  }

  @override
  void dispose() {
    _markerAnimController?.dispose();
    _positionStreamSubscription?.cancel();
    super.dispose();
  }

  void _startLocationUpdates() {
    _positionStreamSubscription = Geolocator.getPositionStream(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
        distanceFilter: 10,
      ),
    ).listen((Position position) {
      if (mounted) {
        setState(() {
          _currentPosition = position;
          _updateUserMarker(position);
        });
      }
    });
  }

  Future<void> _initSocket() async {
    try {
      final firstOrder = _getFirstOrder();
      if (firstOrder == null) {
        logger.w("MapScreen: No active order found to track.");
        return;
      }

      final token = await SessionManager.getAuthToken();
      if (token == null || token.isEmpty) {
        logger.e("MapScreen: Auth token is missing.");
        return;
      }

      final session = await SessionManager.getUserSession();
      final deliveryType = session?.data?.deliveryBoy?.deliveryType;

      final socketService = getIt<TrackingSocketService>();
      if (socketService.isConnected) {
        logger.i("MapScreen: Centralized socket already connected.");
      } else {
        final wsUrl = "${ApiUrl.socketUrl}?token=$token";
        logger.i("MapScreen: Ensuring centralized socket is connected at $wsUrl");
        await socketService.startTracking(
          socketUrl: wsUrl,
          jwtToken: token,
        );
      }
    } catch (e) {
      logger.e("MapScreen: Error initializing socket: $e");
    }
  }

  /// Loads map_marker.png via raw bytes so the icon is guaranteed to be
  /// available before any location update can trigger the azure fallback.
  Future<BitmapDescriptor> _loadMarkerIcon() async {
    final byteData = await rootBundle.load('assets/images/map_marker.png');
    final bytes = byteData.buffer.asUint8List();
    final codec = await ui.instantiateImageCodec(bytes, targetWidth: 50);
    final frame = await codec.getNextFrame();
    final resizedBytes = (await frame.image.toByteData(format: ui.ImageByteFormat.png))!.buffer.asUint8List();
    return BitmapDescriptor.bytes(resizedBytes);
  }

  Future<void> _initMapData() async {
    // Load custom marker icon FIRST — before any location updates start
    try {
      _userMarkerIcon = await _loadMarkerIcon();
    } catch (e) {
      debugPrint('Failed to load map_marker.png: $e');
    }
    _createMarkers();
    _currentPosition = await _determinePosition();
    if (_currentPosition != null) {
      _updateUserMarker(_currentPosition!);
    }
    // Start location stream only after icon is ready
    _startLocationUpdates();
    _fetchRoadPath();
    _printDebugInfo();
  }

  void _updateUserMarker(Position pos) {
    if (!mounted) return;
    
    final newLocation = LatLng(pos.latitude, pos.longitude);
    
    if (_oldLocation != null && _oldLocation != newLocation) {
      _markerAnimController?.dispose();
      _markerAnimController = AnimationController(
        duration: const Duration(milliseconds: 1500),
        vsync: this,
      );
      
      final tween = Tween<double>(begin: 0, end: 1);
      final oldLat = _oldLocation!.latitude;
      final oldLng = _oldLocation!.longitude;
      
      _markerAnimController!.addListener(() {
        final double t = tween.evaluate(_markerAnimController!);
        final lat = oldLat + (newLocation.latitude - oldLat) * t;
        final lng = oldLng + (newLocation.longitude - oldLng) * t;
        
        if (mounted) {
          setState(() {
            _markers[const MarkerId('user_location')] = Marker(
              markerId: const MarkerId('user_location'),
              position: LatLng(lat, lng),
              rotation: pos.heading,
              flat: true,
              icon: _userMarkerIcon ?? BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueAzure),
              infoWindow: const InfoWindow(title: 'Your Location'),
              anchor: const Offset(0.5, 0.5),
            );
          });
        }
      });
      _markerAnimController!.forward();
    } else {
      setState(() {
        _markers[const MarkerId('user_location')] = Marker(
          markerId: const MarkerId('user_location'),
          position: newLocation,
          rotation: pos.heading,
          flat: true,
          icon: _userMarkerIcon ?? BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueAzure),
          infoWindow: const InfoWindow(title: 'Your Location'),
          anchor: const Offset(0.5, 0.5),
        );
      });
    }
    
    _oldLocation = newLocation;
  }

  Future<void> _printDebugInfo() async {
    debugPrint("=== MAP SCREEN DEBUG INFO ===");
    LatLng? storeLoc = _getStoreLocation();
    debugPrint("STORE LOCATION: ${storeLoc?.latitude}, ${storeLoc?.longitude}");
    
    Order? firstOrder = _getFirstOrder();
    debugPrint("1ST ORDER LOCATION: ${firstOrder?.deliveryLat}, ${firstOrder?.deliveryLng} (ID: ${firstOrder?.id})");
    debugPrint("DELIVERY BOY LIVE LOCATION: ${_currentPosition?.latitude}, ${_currentPosition?.longitude}");
    debugPrint("==============================");
  }

  LatLng? _getStoreLocation() {
    for (var order in widget.orders) {
      if (order.storeLatitude != null && order.storeLongitude != null && order.storeLatitude != 0 && order.storeLongitude != 0) {
        return LatLng(order.storeLatitude!, order.storeLongitude!);
      }
    }
    return null;
  }

  Order? _getFirstOrder() {
    for (var order in widget.orders) {
      if (order.deliveryLat != 0 && order.deliveryLng != 0) {
        return order;
      }
    }
    return null;
  }

  void _createMarkers() {
    final userMarker = _markers[const MarkerId('user_location')];
    _markers.clear();
    if (userMarker != null) _markers[const MarkerId('user_location')] = userMarker;
    
    _polylines.removeWhere((p) => p.polylineId.value == 'delivery_path_fallback');
    
    LatLng? storeLocation = _getStoreLocation();
    if (storeLocation != null) {
      _markers[const MarkerId('store')] = Marker(
        markerId: const MarkerId('store'),
        position: storeLocation,
        icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueOrange),
        infoWindow: const InfoWindow(title: 'Store', snippet: 'Pick-up point'),
      );
    }

    Order? ongoingOrder = _getFirstOrder();
    LatLng? ongoingLocation;
    if (ongoingOrder != null) {
      ongoingLocation = LatLng(ongoingOrder.deliveryLat, ongoingOrder.deliveryLng);
      final String mId = ongoingOrder.uuId.isNotEmpty ? ongoingOrder.uuId : "order_${ongoingOrder.id}";
      _markers[MarkerId(mId)] = Marker(
        markerId: MarkerId(mId),
        position: ongoingLocation,
        icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueRed),
        infoWindow: InfoWindow(
          title: ongoingOrder.customerName.isNotEmpty ? ongoingOrder.customerName : 'Customer',
          snippet: ongoingOrder.deliveryAddress,
        ),
      );
    }

    if (_polylines.isEmpty) {
      List<LatLng> fallbackPoints = [];
      if (_currentPosition != null) fallbackPoints.add(LatLng(_currentPosition!.latitude, _currentPosition!.longitude));
      if (storeLocation != null) fallbackPoints.add(storeLocation);
      if (ongoingLocation != null) fallbackPoints.add(ongoingLocation);

      if (fallbackPoints.length > 1) {
        _polylines.add(
          Polyline(
            polylineId: const PolylineId('delivery_path_fallback'),
            points: fallbackPoints,
            color: AppColor.darkOrange.withOpacity(0.5),
            width: 3,
            patterns: [PatternItem.dash(10), PatternItem.gap(10)],
          ),
        );
      }
    }
  }

  Future<void> _fetchRoadPath() async {
    if (widget.orders.isEmpty) return;
    try {
      LatLng? storeLocation = _getStoreLocation();
      Order? ongoingOrder = _getFirstOrder();
      if (ongoingOrder == null) return;
      
      final destination = "${ongoingOrder.deliveryLat},${ongoingOrder.deliveryLng}";
      String url = "";

      if (_currentPosition != null) {
        final origin = "${_currentPosition!.latitude},${_currentPosition!.longitude}";
        url = "https://maps.googleapis.com/maps/api/directions/json?origin=$origin&destination=$destination&key=$_googleApiKey";
        if (storeLocation != null) {
          url += "&waypoints=optimize:true|${storeLocation.latitude},${storeLocation.longitude}";
        }
      } else if (storeLocation != null) {
        url = "https://maps.googleapis.com/maps/api/directions/json?origin=${storeLocation.latitude},${storeLocation.longitude}&destination=$destination&key=$_googleApiKey";
      } else {
        return;
      }

      final response = await Dio().get(url);
      if (response.data['status'] == 'OK') {
        final String encodedPolyline = response.data['routes'][0]['overview_polyline']['points'];
        final List<LatLng> decodedPoints = _decodePolyline(encodedPolyline);
        if (mounted) {
          setState(() {
            _polylines.removeWhere((p) => p.polylineId.value == 'delivery_path_fallback');
            _polylines.add(Polyline(
              polylineId: const PolylineId('delivery_path'),
              points: decodedPoints,
              color: Colors.blue.shade700,
              width: 6,
              jointType: JointType.round,
              startCap: Cap.roundCap,
              endCap: Cap.roundCap,
            ));
          });
          _fitBounds(_currentPosition);
        }
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Road path error: ${response.data['status']}")));
        }
      }
    } catch (e) {
      debugPrint("Error fetching road path: $e");
    }
  }

  List<LatLng> _decodePolyline(String encoded) {
    List<LatLng> poly = [];
    int index = 0, len = encoded.length;
    int lat = 0, lng = 0;
    while (index < len) {
      int b, shift = 0, result = 0;
      do {
        b = encoded.codeUnitAt(index++) - 63;
        result |= (b & 0x1f) << shift;
        shift += 5;
      } while (b >= 0x20);
      int dlat = ((result & 1) != 0 ? ~(result >> 1) : (result >> 1));
      lat += dlat;
      shift = 0;
      result = 0;
      do {
        b = encoded.codeUnitAt(index++) - 63;
        result |= (b & 0x1f) << shift;
        shift += 5;
      } while (b >= 0x20);
      int dlng = ((result & 1) != 0 ? ~(result >> 1) : (result >> 1));
      lng += dlng;
      poly.add(LatLng(lat / 1E5, lng / 1E5));
    }
    return poly;
  }

  void _onMapCreated(GoogleMapController controller) {
    _mapController = controller;
    _setInitialLocation();
  }

  Future<void> _setInitialLocation() async {
    try {
      if (_currentPosition == null) _currentPosition = await _determinePosition();
      if (_currentPosition != null) {
        _updateUserMarker(_currentPosition!);
        _fitBounds(_currentPosition);
      } else if (_markers.isNotEmpty) {
        _fitBounds(null);
      }
    } catch (e) {
      debugPrint("Error setting initial location: $e");
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<Position?> _determinePosition() async {
    bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) return null;
    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) return null;
    }
    if (permission == LocationPermission.deniedForever) return null;
    try {
      Position? lastKnown = await Geolocator.getLastKnownPosition();
      if (lastKnown != null) return lastKnown;
      return await Geolocator.getCurrentPosition(desiredAccuracy: LocationAccuracy.high, timeLimit: const Duration(seconds: 5));
    } catch (e) {
      return null;
    }
  }

  void _fitBounds(Position? userPosition) {
    List<LatLng> points = _markers.values.map((m) => m.position).toList();
    if (userPosition != null) points.add(LatLng(userPosition.latitude, userPosition.longitude));
    if (points.isEmpty) return;
    double? minLat, maxLat, minLng, maxLng;
    for (var point in points) {
      if (minLat == null || point.latitude < minLat) minLat = point.latitude;
      if (maxLat == null || point.latitude > maxLat) maxLat = point.latitude;
      if (minLng == null || point.longitude < minLng) minLng = point.longitude;
      if (maxLng == null || point.longitude > maxLng) maxLng = point.longitude;
    }
    if (minLat != null && maxLat != null && minLng != null && maxLng != null) {
      _mapController.animateCamera(CameraUpdate.newLatLngBounds(LatLngBounds(southwest: LatLng(minLat, minLng), northeast: LatLng(maxLat, maxLng)), 70.0));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Delivery Path', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        backgroundColor: AppColor.darkOrange,
        leading: IconButton(icon: const Icon(Icons.arrow_back, color: Colors.white), onPressed: () => context.pop()),
      ),
      body: Stack(
        children: [
          GoogleMap(
            onMapCreated: _onMapCreated,
            initialCameraPosition: const CameraPosition(target: LatLng(20.5937, 78.9629), zoom: 12),
            markers: Set<Marker>.of(_markers.values),
            polylines: _polylines,
            myLocationEnabled: false,      // Disables the native blue circle
            myLocationButtonEnabled: false, // Hides the my-location button
          ),
          if (_isLoading) Container(color: Colors.white.withOpacity(0.8), child: const Center(child: CircularProgressIndicator(color: AppColor.darkOrange))),
        ],
      ),
    );
  }
}
