import 'dart:convert';
import 'package:vegetable_product_app/core/storage/secure_storage.dart';
import 'package:vegetable_product_app/core/usecase/usecase.dart';
import 'package:vegetable_product_app/remote/models/address_model/address_model.dart';
import 'package:vegetable_product_app/remote/repositories/repository_impl.dart';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:geocoding/geocoding.dart';
import '../../config/injector_conf.dart';
import './logger.dart';

class LocationState {
  final double lat;
  final double lng;
  final String address;
  final String? label;
  final String? city;
  final String? pincode;

  LocationState({
    required this.lat,
    required this.lng,
    required this.address,
    this.label,
    this.city,
    this.pincode,
  });

  Map<String, dynamic> toJson() => {
    'lat': lat,
    'lng': lng,
    'address': address,
    'label': label,
    'city': city,
    'pincode': pincode,
  };

  factory LocationState.fromJson(Map<String, dynamic> json) {
    return LocationState(
      lat: (json['lat'] as num?)?.toDouble() ?? 0.0,
      lng: (json['lng'] as num?)?.toDouble() ?? 0.0,
      address: json['address'] as String? ?? '',
      label: json['label'] as String?,
      city: json['city'] as String?,
      pincode: json['pincode'] as String?,
    );
  }

  @override
  String toString() => 'LocationState(lat=$lat, lng=$lng, address="$address", label=$label, city=$city, pincode=$pincode)';
}

class LocationService {
  static final LocationService _instance = LocationService._internal();
  factory LocationService() => _instance;
  LocationService._internal();

  final ValueNotifier<LocationState?> locationNotifier = ValueNotifier(null);
  bool isManuallySelected = false;

  Future<LocationState?> loadSavedLocation() async {
    try {
      final jsonStr = await SecureStorage.getActiveLocationJson();
      if (jsonStr != null && jsonStr.isNotEmpty) {
        final Map<String, dynamic> decoded = jsonDecode(jsonStr);
        final state = LocationState.fromJson(decoded);
        locationNotifier.value = state;
        logger.i('📍 LocationService: Restored saved location: ${state.label} (${state.lat}, ${state.lng})');
        return state;
      }
    } catch (e) {
      logger.e('📍 LocationService: Error restoring saved location: $e');
    }
    return null;
  }

  Future<void> setLocation(LocationState state, {bool isManual = true}) async {
    isManuallySelected = isManual;
    locationNotifier.value = state;
    try {
      await SecureStorage.saveActiveLocationJson(jsonEncode(state.toJson()));
      await SecureStorage.saveLocationConfirmed(true);
      logger.i('📍 LocationService: Location set and saved (manual=$isManual) → ${state.label} (${state.lat}, ${state.lng})');
    } catch (e) {
      logger.e('📍 LocationService: Error saving active location: $e');
    }
  }

  Future<bool> isServiceEnabled() async {
    return await Geolocator.isLocationServiceEnabled();
  }

  Future<void> requestPermissionAndFetchLocation({bool force = false}) async {
    if (isManuallySelected && !force && locationNotifier.value != null) {
      logger.i('📍 LocationService: Sticky address active, skipping automatic GPS fetch');
      return;
    }
    logger.i('📍 LocationService: Requesting location permission and fetching... (force=$force)');

    bool serviceEnabled = await isServiceEnabled();
    if (!serviceEnabled) {
      logger.w('📍 LocationService: Location services are disabled on device');
      return Future.error('Location services are disabled.');
    }

    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      logger.d('📍 LocationService: Permission denied — requesting...');
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        logger.w('📍 LocationService: User denied location permission');
        return Future.error('Location permissions are denied');
      }
    }

    if (permission == LocationPermission.deniedForever) {
      logger.e('📍 LocationService: Permission permanently denied');
      return Future.error(
        'Location permissions are permanently denied. Please enable them in settings.',
      );
    }

    logger.i('📍 LocationService: Fetching fast location...');
    
    Position? position = await Geolocator.getLastKnownPosition();
    if (position != null) {
      logger.i('📍 LocationService: Using last known position (FAST) — lat=${position.latitude}, lng=${position.longitude}');
      await updateLocation(position.latitude, position.longitude);
    }

    try {
      logger.i('📍 LocationService: Requesting fresh GPS lock (Medium accuracy)...');
      final freshPosition = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.medium,
          timeLimit: Duration(seconds: 5),
        ),
      );
      logger.i('📍 LocationService: Fresh GPS acquired — lat=${freshPosition.latitude}, lng=${freshPosition.longitude}');
      await updateLocation(freshPosition.latitude, freshPosition.longitude);
    } catch (e) {
      logger.w('📍 LocationService: Fresh GPS fetch failed or timed out — $e');
      if (locationNotifier.value == null) {
        return Future.error('Could not acquire location: $e');
      }
    }
  }

  bool _isAutoSaving = false;

  Future<void> autoSaveLocationAddress({
    required double lat,
    required double lng,
    required String address,
    String? city,
    String? pincode,
  }) async {
    if (_isAutoSaving) return;
    _isAutoSaving = true;
    try {
      final isLoggedIn = await SecureStorage.isLoggedIn();
      if (!isLoggedIn) {
        logger.d('📍 LocationService: User not logged in, skipping auto-save');
        _isAutoSaving = false;
        return;
      }

      final addressRepo = getIt<Repository>();
      final result = await addressRepo.getAddressList(NoParams());
      
      await result.fold(
        (failure) async {},
        (response) async {
          bool alreadyExists = false;
          AddressModel? matchingAddress;
          for (var addr in response.addresses) {
            if (addr.lat != null && addr.lng != null) {
              final latDiff = (addr.lat! - lat).abs();
              final lngDiff = (addr.lng! - lng).abs();
              if (latDiff < 0.001 && lngDiff < 0.001) {
                alreadyExists = true;
                matchingAddress = addr;
                break;
              }
            }
          }

          if (alreadyExists && matchingAddress != null) {
            logger.i('📍 LocationService: Address already exists in saved addresses: ${matchingAddress.label}');
            
            final currentVal = locationNotifier.value;
            if (currentVal != null) {
              locationNotifier.value = LocationState(
                lat: currentVal.lat,
                lng: currentVal.lng,
                address: currentVal.address,
                label: matchingAddress.label,
                city: currentVal.city,
                pincode: currentVal.pincode,
              );
            }
            
            await SecureStorage.saveSelectedAddressUuid(
              matchingAddress.uuId ?? matchingAddress.id.toString(),
            );
            
            _isAutoSaving = false;
            return;
          }

          logger.d('📍 LocationService: Location does not match any saved address.');
          _isAutoSaving = false;
          return;
        },
      );
    } catch (e) {
      logger.e('📍 LocationService: Error during auto-save: $e');
    } finally {
      _isAutoSaving = false;
    }
  }

  Future<void> updateLocation(double lat, double lng) async {
    logger.d('📍 LocationService: Reverse-geocoding lat=$lat, lng=$lng...');
    String addressString = 'Unknown Location';
    String? city;
    String? pincode;
    try {
      final placemarks = await Geocoding().placemarkFromCoordinates(lat, lng);
      if (placemarks.isNotEmpty) {
        final place = placemarks.first;
        final parts = [
          place.street,
          place.subLocality,
          place.locality,
          place.administrativeArea,
          place.postalCode,
          place.country,
        ].where((e) => e != null && e.isNotEmpty).toList();
        addressString = parts.join(', ');
        city = place.locality ?? place.subAdministrativeArea;
        pincode = place.postalCode;
      }
    } catch (e) {
      logger.w('📍 LocationService: Reverse-geocoding failed — $e');
    }

    final newState = LocationState(
      lat: lat,
      lng: lng,
      address: addressString,
      label: 'Other',
      city: city,
      pincode: pincode,
    );
    locationNotifier.value = newState;
    try {
      await SecureStorage.saveActiveLocationJson(jsonEncode(newState.toJson()));
    } catch (_) {}
    logger.i('📍 LocationService: Location updated → $locationNotifier.value');

    autoSaveLocationAddress(
      lat: lat,
      lng: lng,
      address: addressString,
      city: city,
      pincode: pincode,
    );
  }
}

final locationService = LocationService();
