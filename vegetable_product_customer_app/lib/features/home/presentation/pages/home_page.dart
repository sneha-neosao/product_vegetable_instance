import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:vegetable_product_app/routes/app_route_path.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:geolocator/geolocator.dart';
import 'package:vegetable_product_app/features/grocery_subCtegory/bloc/homePage/homePage_bloc.dart';
import 'package:vegetable_product_app/features/grocery_subCtegory/bloc/homePage/homePage_event.dart';
import 'package:vegetable_product_app/features/grocery_subCtegory/bloc/homePage/homePage_state.dart';
import 'package:vegetable_product_app/features/mainCetegories/bloc/mainCategories_bloc.dart';
import 'package:vegetable_product_app/features/mainCetegories/bloc/mainCategories_event.dart';
import 'package:vegetable_product_app/features/mainCetegories/bloc/mainCategories_state.dart';

import '../../../../widgets/custom_app_bar.dart';
import '../../../../widgets/custom_bottom_nav_bar.dart';
import '../../../../core/utils/location_service.dart';
import '../../../../core/utils/logger.dart';
import '../../../mainCetegories/presentation/category_cards.dart';
import '../widgets/section1_mind.dart';
import '../widgets/section2_groceries.dart';

import 'package:vegetable_product_app/remote/models/category_model/entity_category_model.dart';
import 'package:vegetable_product_app/remote/models/category_model/grocery_category_model.dart';

import '../../../../core/utils/responsive_utils.dart';
import '../../../../widgets/shimmer_placeholder.dart';
import '../../bloc/entity_category/entity_category_bloc.dart';
import '../../bloc/entity_category/entity_category_event.dart';
import '../../bloc/entity_category/entity_category_state.dart';
import '../../bloc/grocery_category/grocery_category_bloc.dart';
import '../../bloc/grocery_category/grocery_category_event.dart';
import '../../bloc/grocery_category/grocery_category_state.dart';
import '../../bloc/tag_products/tag_products_bloc.dart';
import '../../bloc/tag_products/tag_products_event.dart';
import '../../../cart/bloc/cart_bloc.dart';
import '../../../cart/bloc/food_cart_bloc.dart';
import '../../../cart/bloc/cart_event.dart';

import 'package:vegetable_product_app/core/storage/secure_storage.dart';
import 'package:vegetable_product_app/core/services/notification_service.dart';
import 'package:vegetable_product_app/core/api/api/api_helper.dart';
import 'package:vegetable_product_app/core/api/api/api_url.dart';
import 'package:vegetable_product_app/core/models/app_update_model.dart';
import 'package:vegetable_product_app/config/injector_conf.dart';
import 'package:vegetable_product_app/remote/models/address_model/address_model.dart';
import 'package:vegetable_product_app/features/address/domain/usecase/address_usecases.dart';
import 'package:vegetable_product_app/features/address/presentation/widgets/swiggy_location_sheet.dart';
import 'package:vegetable_product_app/features/profile/domain/usecase/profile_usecases.dart';
import 'package:vegetable_product_app/core/usecase/usecase.dart';

import '../widgets/tag_products_section.dart';
import '../widgets/home_slider_section.dart';
import '../../bloc/sliders/sliders_bloc.dart';
import '../../bloc/sliders/sliders_event.dart';

class HomePage extends StatefulWidget {
  final bool fromCart;
  final bool isFood;
  const HomePage({super.key, this.fromCart = false, this.isFood = false});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  static bool _hasShownSwiggySheetThisLaunch = false;
  static bool _hasCompletedInitialLocationCheck = false;
  StreamSubscription<ServiceStatus>? _serviceStatusStream;
  bool _isDialogOpen = false;
  double? _lastFetchedLat;
  double? _lastFetchedLng;
  final TextEditingController _searchController = TextEditingController();
  final String _searchQuery = '';

  @override
  void initState() {
    super.initState();

    _updateFirebaseToken();
    _checkAppUpdate();
    _checkProfileStatus();
    context.read<SlidersBloc>().add(const FetchSlidersEvent());

    _startLocationInitialization();
    _listenLocationService();
  }

  Future<void> _updateFirebaseToken() async {
    try {
      final token = await NoficationService.getToken();
      if (token != null && token.isNotEmpty) {
        await SecureStorage.saveFirebaseToken(token);
        await NoficationService.updateTokenOnServer();
      }
    } catch (e) {
      logger.e('Error updating Firebase token on HomePage init: $e');
    }
  }

  bool _isServerVersionHigher(String current, String server) {
    if (server.trim().isEmpty) return false;
    try {
      final cleanCurrent = current
          .split('+')
          .first
          .replaceAll(RegExp(r'[^0-9.]'), '')
          .split('.');
      final cleanServer = server
          .split('+')
          .first
          .replaceAll(RegExp(r'[^0-9.]'), '')
          .split('.');

      final maxLen = cleanCurrent.length > cleanServer.length
          ? cleanCurrent.length
          : cleanServer.length;

      for (int i = 0; i < maxLen; i++) {
        final currentPart = i < cleanCurrent.length
            ? int.tryParse(cleanCurrent[i]) ?? 0
            : 0;
        final serverPart = i < cleanServer.length
            ? int.tryParse(cleanServer[i]) ?? 0
            : 0;

        if (serverPart > currentPart) return true;
        if (serverPart < currentPart) return false;
      }
      return false;
    } catch (_) {
      return server.trim() != current.trim();
    }
  }

  /// Calls GET /web/profile/list on init. If status == 300 (maintenance mode),
  /// shows a blocking maintenance-mode dialog.
  Future<void> _checkProfileStatus() async {
    try {
      final useCase = getIt<GetProfileUseCase>();
      final result = await useCase(const NoParams());

      result.fold(
        (failure) {
          // Network / server error — do nothing, profile API failure is non-critical
          logger.w(
            '🏠 HomePage: Profile status check failed — ${failure.message}',
          );
        },
        (profileResponse) {
          if (profileResponse.status == 300) {
            logger.w('🏠 HomePage: Maintenance mode detected (status 300)');
            if (mounted) {
              WidgetsBinding.instance.addPostFrameCallback((_) {
                if (mounted) {
                  _showMaintenanceModeDialog(
                    profileResponse.message ?? 'The app is currently under maintenance. Please try again later.',
                  );
                }
              });
            }
          }
        },
      );
    } catch (e) {
      logger.e('🏠 HomePage: Error checking profile status — $e');
    }
  }

  void _showMaintenanceModeDialog(String message) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        bool isLoggingOut = false;

        return StatefulBuilder(
          builder: (context, setState) {
            return PopScope(
              canPop: false,
              child: Dialog(
                backgroundColor: Colors.white,
                surfaceTintColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(24),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 24,
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // 🔧 Icon Circle
                      Container(
                        height: 70,
                        width: 70,
                        decoration: BoxDecoration(
                          color: Colors.orange.withValues(alpha: 0.1),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.build_circle_outlined,
                          color: Colors.orange,
                          size: 30,
                        ),
                      ),

                      SizedBox(height: 20.h),

                      // Title
                      Text(
                        'Maintenance Mode',
                        style: TextStyle(
                          fontSize: 18.sp,
                          fontWeight: FontWeight.bold,
                        ),
                      ),

                      SizedBox(height: 10.h),

                      // API message
                      Text(
                        message,
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: Colors.grey),
                      ),

                      const SizedBox(height: 24),

                      if (isLoggingOut)
                        const Padding(
                          padding: EdgeInsets.only(bottom: 8),
                          child: CircularProgressIndicator(
                            color: Colors.orange,
                            strokeWidth: 2.5,
                          ),
                        )
                      else
                        // Buttons row
                        Row(
                          children: [
                            // Exit button
                            Expanded(
                              child: OutlinedButton(
                                onPressed: () {
                                  SystemNavigator.pop();
                                },
                                style: OutlinedButton.styleFrom(
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 14,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                ),
                                child: const Text('Exit'),
                              ),
                            ),

                            SizedBox(width: 12.w),

                            // Logout button
                            Expanded(
                              child: ElevatedButton(
                                onPressed: () async {
                                  setState(() => isLoggingOut = true);
                                  logger.i(
                                    '🏠 HomePage: Maintenance logout confirmed',
                                  );
                                  await SecureStorage.clearAll();
                                  if (dialogContext.mounted) {
                                    Navigator.pop(dialogContext);
                                  }
                                  // ignore: use_build_context_synchronously
                                  context.go(AppRoutePath.login);
                                },
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.orange,
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 14,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                ),
                                child: Text(
                                  'Logout',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 14.sp,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  Future<void> _checkAppUpdate() async {
    try {
      final apiHelper = getIt<ApiHelper>();
      final response = await apiHelper.execute(
        method: Method.get,
        url: ApiUrl.appVersion,
      );
      final appUpdateResponse = AppUpdateResponse.fromJson(response);

      if (appUpdateResponse.data == null) return;

      final packageInfo = await PackageInfo.fromPlatform();
      final currentVersion = packageInfo.version;

      AppVersion? serverVersion;
      if (Platform.isAndroid) {
        serverVersion = appUpdateResponse.data!.androidAppVersion;
      } else if (Platform.isIOS) {
        serverVersion = appUpdateResponse.data!.iosAppVersion;
      }

      if (serverVersion != null &&
          serverVersion.version.isNotEmpty &&
          _isServerVersionHigher(currentVersion, serverVersion.version)) {
        if (mounted) {
          _showUpdateDialog(serverVersion);
        }
      }
    } catch (e) {
      logger.e('Error checking app update: $e');
    }
  }

  void _showUpdateDialog(AppVersion serverVersion) {
    showDialog(
      context: context,
      barrierDismissible: !serverVersion.forceUpdate,
      builder: (context) {
        return PopScope(
          canPop: !serverVersion.forceUpdate,
          child: Dialog(
            backgroundColor: Colors.white,
            surfaceTintColor: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(24),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    height: 70.w,
                    width: 70.w,
                    decoration: BoxDecoration(
                      color: const Color(0xFFFC8019).withValues(alpha: 0.1),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.system_update,
                      color: const Color(0xFFFC8019),
                      size: 30.w,
                    ),
                  ),

                  SizedBox(height: 20.h),

                  Text(
                    "Update Available",
                    style: TextStyle(
                      fontSize: 18.sp,
                      fontWeight: FontWeight.bold,
                    ),
                  ),

                  SizedBox(height: 10.h),

                  Text(
                    serverVersion.updateMessage.isNotEmpty
                        ? serverVersion.updateMessage
                        : "A new version of the app is available. Please update for a better experience.",
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Colors.grey),
                  ),

                  const SizedBox(height: 24),

                  Row(
                    children: [
                      if (!serverVersion.forceUpdate)
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () {
                              Navigator.pop(context);
                            },
                            style: OutlinedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                            child: const Text("Cancel"),
                          ),
                        ),

                      if (!serverVersion.forceUpdate) SizedBox(width: 12.w),

                      Expanded(
                        child: ElevatedButton(
                          onPressed: () async {
                            if (serverVersion.storeLink.isNotEmpty) {
                              final uri = Uri.tryParse(serverVersion.storeLink);
                              if (uri != null && await canLaunchUrl(uri)) {
                                await launchUrl(
                                  uri,
                                  mode: LaunchMode.externalApplication,
                                );
                              }
                            }
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFFFC8019),
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          child: Text(
                            "Update",
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 14.sp,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  void _fetchAllHomeData(double lat, double lng) {
    _lastFetchedLat = lat;
    _lastFetchedLng = lng;
    logger.i(
      '🏠 HomePage: Location active (lat=$lat, lng=$lng) — calling MainCategories API first',
    );

    // 🔥 1. Call Main Categories API first on location selection
    context.read<MainCategoriesBloc>().add(FetchMainCategories());

    // 🔥 2. Call Cart API to update cart counts for bottom nav badge
    context.read<FoodCartBloc>().add(GetCartListEvent(lat: lat, lng: lng));
    context.read<CartBloc>().add(GetCartListEvent(lat: lat, lng: lng));
  }

  Future<void> _startLocationInitialization() async {
    locationService.locationNotifier.removeListener(_onLocationChanged);
    locationService.locationNotifier.addListener(_onLocationChanged);

    // If initial location check was already completed for this app session,
    // do NOT run auto GPS check again! Keep the user's current selected address.
    if (_hasCompletedInitialLocationCheck) {
      final currentLoc =
          locationService.locationNotifier.value ??
          await locationService.loadSavedLocation();
      if (currentLoc != null) {
        logger.i(
          '📍 HomePage: Session already initialized. Keeping current location: ${currentLoc.label} (${currentLoc.lat}, ${currentLoc.lng}). Skipping auto GPS check.',
        );
        _fetchAllHomeData(currentLoc.lat, currentLoc.lng);
        return;
      }
    }

    // 1. Check if device location service is enabled
    final bool isEnabled = await locationService.isServiceEnabled();
    if (!isEnabled) {
      final savedLoc = await locationService.loadSavedLocation();
      if (savedLoc != null) {
        _fetchAllHomeData(savedLoc.lat, savedLoc.lng);
      }
      if (mounted) _showEnableLocationDialog();
      return;
    }

    // 2. Check and request location permissions
    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }

    if (permission == LocationPermission.denied ||
        permission == LocationPermission.deniedForever) {
      _hasCompletedInitialLocationCheck = true;
      final savedLoc = await locationService.loadSavedLocation();
      if (savedLoc != null) {
        _fetchAllHomeData(savedLoc.lat, savedLoc.lng);
      }
      if (!_hasShownSwiggySheetThisLaunch && mounted) {
        _hasShownSwiggySheetThisLaunch = true;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) SwiggyLocationSheet.show(context);
        });
      }
      return;
    }

    // 3. Auto-check user's current GPS position
    Position? currentPosition;
    try {
      currentPosition = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.medium,
          timeLimit: Duration(seconds: 4),
        ),
      );
    } catch (e) {
      logger.w(
        '📍 HomePage: Fresh GPS position lock timed out/failed ($e), trying last known position...',
      );
      currentPosition = await Geolocator.getLastKnownPosition();
    }

    // Fallback to last known if currentPosition was null
    currentPosition ??= await Geolocator.getLastKnownPosition();

    if (currentPosition == null) {
      _hasCompletedInitialLocationCheck = true;
      logger.w(
        '📍 HomePage: Could not acquire any GPS position, falling back to saved location',
      );
      final savedLoc = await locationService.loadSavedLocation();
      if (savedLoc != null) {
        _fetchAllHomeData(savedLoc.lat, savedLoc.lng);
      }
      if (!_hasShownSwiggySheetThisLaunch && mounted) {
        _hasShownSwiggySheetThisLaunch = true;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) SwiggyLocationSheet.show(context);
        });
      }
      return;
    }

    // 4. Fetch user's previously saved locations (addresses)
    List<AddressModel> savedAddresses = [];
    final bool isLoggedIn = await SecureStorage.isLoggedIn();
    if (isLoggedIn) {
      try {
        final addressUseCase = getIt<GetAddressListUseCase>();
        final result = await addressUseCase(const NoParams());
        result.fold(
          (failure) {
            logger.w(
              '📍 HomePage: Failed to fetch saved addresses: ${failure.message}',
            );
          },
          (response) {
            savedAddresses = response.addresses;
          },
        );
      } catch (e) {
        logger.w('📍 HomePage: Error fetching saved addresses: $e');
      }
    }

    // 5. Compare current GPS position with previously saved locations
    AddressModel? matchedAddress;
    double minDistance = double.infinity;
    const double proximityThresholdMeters = 250.0; // 250 meters

    for (final addr in savedAddresses) {
      if (addr.lat != null && addr.lng != null) {
        final distance = Geolocator.distanceBetween(
          currentPosition.latitude,
          currentPosition.longitude,
          addr.lat!,
          addr.lng!,
        );
        if (distance <= proximityThresholdMeters && distance < minDistance) {
          minDistance = distance;
          matchedAddress = addr;
        }
      }
    }

    // 6. If matched: auto-select matched location and do NOT open bottom sheet
    if (matchedAddress != null) {
      _hasCompletedInitialLocationCheck = true;
      logger.i(
        '📍 HomePage: User GPS (${currentPosition.latitude}, ${currentPosition.longitude}) matches saved address "${matchedAddress.label}" (${minDistance.toStringAsFixed(1)}m away). Auto-selecting!',
      );
      final matchedState = LocationState(
        lat: matchedAddress.lat!,
        lng: matchedAddress.lng!,
        address: matchedAddress.addressLine,
        label: matchedAddress.label,
        city: matchedAddress.city,
        pincode: matchedAddress.pincode,
      );
      await locationService.setLocation(matchedState, isManual: true);
      if (matchedAddress.uuId != null || matchedAddress.id != null) {
        await SecureStorage.saveSelectedAddressUuid(
          matchedAddress.uuId ?? matchedAddress.id.toString(),
        );
      }
      _fetchAllHomeData(matchedState.lat, matchedState.lng);
      return;
    }

    // 7. If user is on a different location: update location & open bottom sheet
    _hasCompletedInitialLocationCheck = true;
    logger.i(
      '📍 HomePage: User is on a DIFFERENT location than saved locations (min distance: ${minDistance.isFinite ? "${minDistance.toStringAsFixed(1)}m" : "none"}). Prompting bottom sheet to add or select location.',
    );
    await locationService.updateLocation(
      currentPosition.latitude,
      currentPosition.longitude,
    );
    _fetchAllHomeData(currentPosition.latitude, currentPosition.longitude);

    if (!_hasShownSwiggySheetThisLaunch && mounted) {
      _hasShownSwiggySheetThisLaunch = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          SwiggyLocationSheet.show(context);
        }
      });
    }
  }

  /// 🔥 NEW: Real-time listener
  void _listenLocationService() {
    _serviceStatusStream = Geolocator.getServiceStatusStream().listen((
      ServiceStatus status,
    ) async {
      logger.i('📍 Service Status Changed: $status');

      if (status == ServiceStatus.enabled) {
        logger.i('📍 Location turned ON');

        // ✅ Auto close dialog immediately
        if (_isDialogOpen && mounted) {
          // Use rootNavigator: true to ensure we target the dialog
          if (Navigator.of(context, rootNavigator: true).canPop()) {
            Navigator.of(context, rootNavigator: true).pop();
            _isDialogOpen = false;
          }
        }

        // Only run initial check if user has not already manually selected an address and initial check not yet done
        if (!_hasCompletedInitialLocationCheck &&
            !locationService.isManuallySelected) {
          await _startLocationInitialization();
        }
      } else {
        logger.w('📍 Location turned OFF');

        // Show dialog only if not already open
        if (!_isDialogOpen && mounted) {
          _showEnableLocationDialog();
        }
      }
    });
  }

  void _showEnableLocationDialog() {
    if (_isDialogOpen) return; // 🔥 prevent duplicate dialogs

    _isDialogOpen = true;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20.w),
        ),
        title: Row(
          children: [
            const Icon(Icons.location_off, color: Colors.deepOrange),
            SizedBox(width: 10.w),
            const Text('Location is Off'),
          ],
        ),
        content: const Text(
          'Your device location is disabled. Please enable it to help us find the best veggies near you!',
        ),
        actions: [
          TextButton(
            onPressed: () {
              logger.i('📍 HomePage: Location prompt dismissed');
              Navigator.pop(context);
            },
            child: Text(
              'MAYBE LATER',
              style: TextStyle(color: Colors.grey.shade600),
            ),
          ),
          ElevatedButton(
            onPressed: () async {
              logger.i('📍 HomePage: User clicked Enable Location');
              Navigator.pop(context);
              await Geolocator.openLocationSettings();
              // No need to call _initLocation() here; the stream listener
              // in _listenLocationService will handle the status change.
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.deepOrange,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10.w),
              ),
            ),
            child: const Text(
              'ENABLE',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    ).then((_) {
      // Safety reset
      _isDialogOpen = false;
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    _serviceStatusStream?.cancel();
    locationService.locationNotifier.removeListener(_onLocationChanged);
    super.dispose();
  }

  void _onLocationChanged() {
    if (!mounted) return;

    final loc = locationService.locationNotifier.value;
    if (loc != null) {
      if (_lastFetchedLat == loc.lat && _lastFetchedLng == loc.lng) {
        logger.d(
          '🏠 HomePage: Location coordinates unchanged (${loc.lat}, ${loc.lng}), skipping duplicate fetch',
        );
        return;
      }
      logger.i(
        '🏠 HomePage: Location changed to ${loc.label} (${loc.lat}, ${loc.lng}) — reloading home data!',
      );
      _fetchAllHomeData(loc.lat, loc.lng);
    }
  }

  Future<void> _onRefresh() async {
    final loc = locationService.locationNotifier.value;
    final lat = loc?.lat ?? _lastFetchedLat ?? 0.0;
    final lng = loc?.lng ?? _lastFetchedLng ?? 0.0;
    context.read<FoodCartBloc>().add(GetCartListEvent(lat: lat, lng: lng));
    context.read<CartBloc>().add(GetCartListEvent(lat: lat, lng: lng));
    context.read<SlidersBloc>().add(const FetchSlidersEvent());

    // 🔥 Call Main Categories first on refresh; its listener immediately calls HomePageBloc
    context.read<MainCategoriesBloc>().add(FetchMainCategories());
    try {
      await context
          .read<HomePageBloc>()
          .stream
          .firstWhere(
            (state) => state is HomePageLoaded || state is HomePageError,
          )
          .timeout(const Duration(seconds: 5));
    } catch (_) {}
  }

  static const _orangeScatteredGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [
      Color(0xFFFFCDAC), // warm peach-orange glow at top
      Color(0xFFFFD9C2),
      Color(0xFFFFE8DA),
      Color(0xFFFFF4EC),
      Colors.white,
    ],
    stops: [0.0, 0.12, 0.24, 0.38, 0.55],
  );

  @override
  Widget build(BuildContext context) {
    // isFoodCart = false; // Removed to prevent resetting global cart mode on every build
    // logger.d('🏗️ HomePage: build() called');
    final homePageState = context.watch<HomePageBloc>().state;
    final categoriesState = context.watch<MainCategoriesBloc>().state;
    final isNotServiceable =
        homePageState is HomePageError &&
        homePageState.message.toLowerCase().contains('area is not serviceable');

    return MultiBlocListener(
      listeners: [
        BlocListener<MainCategoriesBloc, MainCategoriesState>(
          listener: (context, state) {
            if (state is MainCategoriesLoaded) {
              final categories = (state.data.data ?? []);
              if (categories.isNotEmpty) {
                // Get the main category slug of first category in the main_categories/list API response
                final firstCategory = categories.first;
                final firstSlug = firstCategory.slug;
                logger.i(
                  '🏠 HomePage: Main categories loaded! Immediately calling web/homepage with first category slug: $firstSlug',
                );
                final loc = locationService.locationNotifier.value;
                final lat = loc?.lat ?? _lastFetchedLat ?? 0.0;
                final lng = loc?.lng ?? _lastFetchedLng ?? 0.0;
                context.read<HomePageBloc>().add(
                  FetchHomePageData(
                    mainCategorySlug: firstSlug,
                    lat: lat,
                    lng: lng,
                  ),
                );
              }
            } else if (state is MainCategoriesError) {
              logger.w(
                '🏠 HomePage: Main categories error, attempting homepage call without slug',
              );
              final loc = locationService.locationNotifier.value;
              final lat = loc?.lat ?? _lastFetchedLat ?? 0.0;
              final lng = loc?.lng ?? _lastFetchedLng ?? 0.0;
              context.read<HomePageBloc>().add(
                FetchHomePageData(mainCategorySlug: '', lat: lat, lng: lng),
              );
            }
          },
        ),
        BlocListener<HomePageBloc, HomePageState>(
          listener: (context, state) {
            if (state is HomePageLoaded) {
              final loc = locationService.locationNotifier.value;
              final lat = loc?.lat ?? _lastFetchedLat;
              final lng = loc?.lng ?? _lastFetchedLng;
              if (lat != null && lng != null) {
                context.read<HomeTagProductsBloc>().add(
                  FetchHomeTagProductsEvent(lat: lat, lng: lng),
                );
              }

              // If area is serviceable, fetch the rest of the home sections
              context.read<EntityCategoryBloc>().add(
                const FetchEntityCategoriesEvent(),
              );

              String? grocerySlug;
              final mainCatState = context.read<MainCategoriesBloc>().state;
              if (mainCatState is MainCategoriesLoaded) {
                final categories = (mainCatState.data.data ?? [])
                    .where((c) => c.isActive)
                    .toList();
                for (final c in categories) {
                  final s = c.slug.toLowerCase();
                  final n = c.mainCategoryName.toLowerCase();
                  if (s.contains('veg') ||
                      s.contains('grocery') ||
                      s.contains('mart') ||
                      n.contains('veg') ||
                      n.contains('grocery') ||
                      n.contains('mart')) {
                    grocerySlug = c.slug;
                    break;
                  }
                }
                if (grocerySlug == null && categories.isNotEmpty) {
                  grocerySlug = categories.first.slug;
                }
              }

              context.read<GroceryCategoryBloc>().add(
                FetchGroceryCategoriesEvent(mainCategorySlug: grocerySlug),
              );
            }
          },
        ),
      ],
      child: isNotServiceable
          ? PopScope(
              canPop: false,
              onPopInvokedWithResult: (didPop, result) {
                if (didPop) return;
                if (widget.fromCart) {
                  context.go(AppRoutePath.cart, extra: widget.isFood);
                } else {
                  SystemNavigator.pop();
                }
              },
              child: Container(
                decoration: const BoxDecoration(
                  color: Colors.white,
                  gradient: _orangeScatteredGradient,
                ),
                child: const Scaffold(
                  backgroundColor: Colors.transparent,
                  appBar: CustomHomeAppBar(showSearch: false),
                  body: _NotServiceableBody(),
                  bottomNavigationBar: CustomBottomNavBar(currentIndex: 0),
                ),
              ),
            )
          : Builder(
              builder: (context) {
                if (categoriesState is MainCategoriesLoading ||
                    categoriesState is MainCategoriesInitial) {
                  return PopScope(
                    canPop: false,
                    onPopInvokedWithResult: (didPop, result) {
                      if (didPop) return;
                      if (widget.fromCart) {
                        context.go(AppRoutePath.cart, extra: widget.isFood);
                      } else {
                        SystemNavigator.pop();
                      }
                    },
                    child: Container(
                      decoration: const BoxDecoration(
                        color: Colors.white,
                        gradient: _orangeScatteredGradient,
                      ),
                      child: const Scaffold(
                        backgroundColor: Colors.transparent,
                        appBar: CustomHomeAppBar(showSearch: false),
                        body: _HomeShimmer(),
                        bottomNavigationBar: CustomBottomNavBar(
                          currentIndex: 0,
                        ),
                      ),
                    ),
                  );
                }

                // Default Home Layout
                return PopScope(
                  canPop: false,
                  onPopInvokedWithResult: (didPop, result) {
                    if (didPop) return;
                    if (widget.fromCart) {
                      context.go(AppRoutePath.cart, extra: widget.isFood);
                    } else {
                      SystemNavigator.pop();
                    }
                  },
                  child: Container(
                    decoration: const BoxDecoration(
                      color: Colors.white,
                      gradient: _orangeScatteredGradient,
                    ),
                    child: Scaffold(
                      backgroundColor: Colors.transparent,
                      appBar: const CustomHomeAppBar(showSearch: false),
                      body: RefreshIndicator(
                        onRefresh: _onRefresh,
                        child: SingleChildScrollView(
                          physics: const AlwaysScrollableScrollPhysics(),
                          child: _HomeBody(searchQuery: _searchQuery),
                        ),
                      ),
                      bottomNavigationBar: const CustomBottomNavBar(
                        currentIndex: 0,
                      ),
                    ),
                  ),
                );
              },
            ),
    );
  }
}

class _HomeShimmer extends StatelessWidget {
  const _HomeShimmer();

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      physics: const NeverScrollableScrollPhysics(),
      child: Padding(
        padding: EdgeInsets.symmetric(vertical: 16.h),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Category Cards Shimmer (Vertical Stacked Cards matching CategoryCards)
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 8.w),
              child: Column(
                children: [
                  ShimmerPlaceholder.rounded(height: 96.h, borderRadius: 16.w),
                  SizedBox(height: 10.h),
                  ShimmerPlaceholder.rounded(height: 96.h, borderRadius: 16.w),
                  SizedBox(height: 10.h),
                  ShimmerPlaceholder.rounded(height: 96.h, borderRadius: 16.w),
                ],
              ),
            ),
            SizedBox(height: 24.h),

            // Section 1: What's on your mind? Shimmer
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 16.w),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ShimmerPlaceholder.rounded(height: 20.h, width: 220.w),
                  SizedBox(height: 8.h),
                  ShimmerPlaceholder.rounded(height: 14.h, width: 280.w),
                ],
              ),
            ),
            SizedBox(height: 16.h),
            SizedBox(
              height: 110.h,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                padding: EdgeInsets.symmetric(horizontal: 12.w),
                itemCount: 5,
                physics: const NeverScrollableScrollPhysics(),
                itemBuilder: (context, index) {
                  return Padding(
                    padding: EdgeInsets.symmetric(horizontal: 8.w),
                    child: Column(
                      children: [
                        ShimmerPlaceholder.circular(width: 72.w, height: 72.w),
                        SizedBox(height: 8.h),
                        ShimmerPlaceholder.rounded(height: 12.h, width: 55.w),
                      ],
                    ),
                  );
                },
              ),
            ),
            SizedBox(height: 24.h),

            // Section 2: Groceries Shimmer
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 16.w),
              child: ShimmerPlaceholder.rounded(height: 18.h, width: 180.w),
            ),
            SizedBox(height: 16.h),
            SizedBox(
              height: 130.h,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                padding: EdgeInsets.symmetric(horizontal: 12.w),
                itemCount: 4,
                physics: const NeverScrollableScrollPhysics(),
                itemBuilder: (context, index) {
                  return Padding(
                    padding: EdgeInsets.symmetric(horizontal: 8.w),
                    child: Column(
                      children: [
                        ShimmerPlaceholder.rounded(
                          height: 85.w,
                          width: 105.w,
                          borderRadius: 16.w,
                        ),
                        SizedBox(height: 8.h),
                        ShimmerPlaceholder.rounded(height: 12.h, width: 85.w),
                      ],
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    ).animate().fade(duration: 400.ms);
  }
}

/// Extracted widget so [flutter_animate] runs only once on mount,
/// not on every parent rebuild (e.g., location change, refresh).
class EmptySearchState extends StatelessWidget {
  final String query;
  const EmptySearchState({super.key, required this.query});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 32.w, vertical: 60.h),
      width: double.infinity,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.search_off_rounded,
            size: 64.w,
            color: Colors.grey.shade300,
          ),
          SizedBox(height: 16.h),
          Text(
            "No results found",
            style: TextStyle(
              fontSize: 16.sp,
              fontWeight: FontWeight.bold,
              color: Colors.black87,
            ),
          ),
          SizedBox(height: 8.h),
          Text(
            "We couldn't find anything matching '$query'.\nTry checking your spelling or using different keywords.",
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13.sp,
              color: Colors.grey.shade500,
              height: 1.3,
            ),
          ),
        ],
      ),
    );
  }
}

/// Extracted widget so [flutter_animate] runs only once on mount,
/// not on every parent rebuild (e.g., location change, refresh).
class _HomeBody extends StatelessWidget {
  final String searchQuery;
  const _HomeBody({required this.searchQuery});

  @override
  Widget build(BuildContext context) {
    final categoriesState = context.watch<MainCategoriesBloc>().state;
    final foodState = context.watch<EntityCategoryBloc>().state;
    final groceryState = context.watch<GroceryCategoryBloc>().state;

    if (searchQuery.isNotEmpty) {
      bool hasCategoryMatch = false;
      if (categoriesState is MainCategoriesLoaded) {
        hasCategoryMatch = (categoriesState.data.data ?? []).any(
          (c) => (c.mainCategoryName).toLowerCase().contains(
            searchQuery.toLowerCase(),
          ),
        );
      }

      bool hasFoodMatch = false;
      if (foodState is EntityCategoryLoaded) {
        hasFoodMatch = foodState.categories.any(
          (cat) => (cat.entityCategory ?? '').toLowerCase().contains(
            searchQuery.toLowerCase(),
          ),
        );
      }

      bool hasGroceryMatch = false;
      if (groceryState is GroceryCategoryLoaded) {
        hasGroceryMatch = groceryState.categories.any(
          (cat) => (cat.categoryName ?? '').toLowerCase().contains(
            searchQuery.toLowerCase(),
          ),
        );
      }

      if (!hasCategoryMatch && !hasFoodMatch && !hasGroceryMatch) {
        return EmptySearchState(query: searchQuery);
      }
    }

    bool showFoodSection = true;
    if (categoriesState is MainCategoriesLoaded) {
      final activeCategories = (categoriesState.data.data ?? [])
          .where((c) => c.isActive)
          .toList();
      final hasFoodCategory = activeCategories.any((c) {
        final slug = c.slug.toLowerCase();
        final name = c.mainCategoryName.toLowerCase();
        return slug.contains('food') ||
            name.contains('food') ||
            slug.contains('meal') ||
            name.contains('meal') ||
            slug.contains('restaurant') ||
            name.contains('restaurant');
      });
      if (!hasFoodCategory) {
        showFoodSection = false;
      }
    }

    if (showFoodSection && foodState is EntityCategoryLoaded) {
      List<EntityCategoryModel> items = foodState.categories;
      if (searchQuery.isNotEmpty) {
        items = items
            .where(
              (item) => (item.entityCategory ?? '').toLowerCase().contains(
                searchQuery.toLowerCase(),
              ),
            )
            .toList();
      }
      showFoodSection = items.isNotEmpty;
    } else if (foodState is EntityCategoryError) {
      showFoodSection = false;
    }

    bool showGrocerySection = true;
    if (categoriesState is MainCategoriesLoaded) {
      final activeCategories = (categoriesState.data.data ?? [])
          .where((c) => c.isActive)
          .toList();
      final hasGroceryCategory = activeCategories.any((c) {
        final slug = c.slug.toLowerCase();
        final name = c.mainCategoryName.toLowerCase();
        return slug.contains('veg') ||
            name.contains('veg') ||
            slug.contains('fruit') ||
            name.contains('fruit') ||
            slug.contains('grocery') ||
            name.contains('grocery') ||
            slug.contains('mart') ||
            name.contains('mart');
      });
      if (!hasGroceryCategory) {
        showGrocerySection = false;
      }
    }

    if (showGrocerySection && groceryState is GroceryCategoryLoaded) {
      List<GroceryCategoryModel> items = groceryState.categories;
      if (searchQuery.isNotEmpty) {
        items = items
            .where(
              (item) => (item.categoryName ?? '').toLowerCase().contains(
                searchQuery.toLowerCase(),
              ),
            )
            .toList();
      }
      showGrocerySection = items.isNotEmpty;
    } else if (groceryState is GroceryCategoryError) {
      showGrocerySection = false;
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children:
          [
                SizedBox(height: 12.h),
                const HomeSliderSection(),
                SizedBox(height: 16.h),
                // Category Cards
                CategoryCards(searchQuery: searchQuery),

                if (showFoodSection) ...[
                  SizedBox(height: 16.h),
                  Section1Mind(searchQuery: searchQuery),
                ],

                if (showGrocerySection) ...[
                  SizedBox(height: 16.h),
                  Section2Groceries(searchQuery: searchQuery),
                  SizedBox(height: 16.h),
                ],

                const TagProductsSection(),
              ]
              .animate(interval: 50.ms)
              .fade(duration: 400.ms)
              .slideY(begin: 0.1, end: 0, curve: Curves.easeOutQuad),
    );
  }
}

class _NotServiceableBody extends StatelessWidget {
  const _NotServiceableBody();

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      child: Container(
        width: double.infinity,
        padding: EdgeInsets.symmetric(horizontal: 32.w),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            SizedBox(height: 60.h),
            Stack(
              alignment: Alignment.center,
              children: [
                Container(
                  width: 200.w,
                  height: 200.w,
                  decoration: BoxDecoration(
                    color: const Color(0xFFFC8019).withValues(alpha: 0.05),
                    shape: BoxShape.circle,
                  ),
                ),
                Icon(
                  Icons.shopping_bag,
                  size: 100.w,
                  color: const Color(0xFFFC8019),
                ),
                Positioned(
                  top: 20.h,
                  right: 40.w,
                  child: Container(
                    padding: EdgeInsets.all(4.w),
                    decoration: const BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(Icons.cancel, color: Colors.red, size: 24.w),
                  ),
                ),
              ],
            ),
            SizedBox(height: 40.h),
            Text(
              'Delivery not available here',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 22.sp,
                fontWeight: FontWeight.bold,
                color: const Color(0xFF0D1B2A),
              ),
            ),
            SizedBox(height: 16.h),
            Text(
              'Your selected address is outside our current delivery zones. Choose a different location to start shopping.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 15.sp,
                color: Colors.grey.shade600,
                height: 1.5,
              ),
            ),
            SizedBox(height: 40.h),
            SizedBox(
              width: double.infinity,
              height: 50.h,
              child: ElevatedButton.icon(
                onPressed: () {
                  context.push(AppRoutePath.selectLocation);
                },
                icon: Icon(Icons.location_on, color: Colors.white, size: 20.w),
                label: Text(
                  'Change Location',
                  style: TextStyle(
                    fontSize: 16.sp,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF1B9B4B),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10.w),
                  ),
                  elevation: 0,
                ),
              ),
            ),
            SizedBox(height: 100.h),
          ],
        ),
      ),
    );
  }
}
