import 'dart:async';

import 'package:flutter/services.dart';
import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';

enum LocationStatus {
  success,
  serviceDisabled,
  permissionDenied,
  permissionDeniedForever,
  error,
}

class LocationInfo {
  const LocationInfo({
    required this.latitude,
    required this.longitude,
    required this.address,
    required this.area,
    required this.street,
    required this.city,
    required this.state,
    required this.country,
    required this.postalCode,
  });

  final double latitude;
  final double longitude;
  final String address;
  final String? area;
  final String? street;
  final String? city;
  final String? state;
  final String? country;
  final String? postalCode;
}

class LocationResult {
  const LocationResult._({required this.status, this.location, this.message});

  const LocationResult.success(LocationInfo location)
    : this._(status: LocationStatus.success, location: location);

  const LocationResult.failure(LocationStatus status, String message)
    : this._(status: status, message: message);

  final LocationStatus status;
  final LocationInfo? location;
  final String? message;

  bool get isSuccess => status == LocationStatus.success;
}

class LocationService {
  LocationService._();

  static final LocationService instance = LocationService._();
  static final Geocoding _geocoding = Geocoding();

  Future<LocationResult>? _locationRequest;
  LocationInfo? _currentLocation;

  LocationInfo? get currentLocation => _currentLocation;

  Future<LocationResult> getCurrentLocation() {
    return _locationRequest ??= _fetchCurrentLocation();
  }

  Future<LocationResult> refreshCurrentLocation() {
    _locationRequest = null;
    _currentLocation = null;
    return getCurrentLocation();
  }

  Future<bool> openAppSettings() => Geolocator.openAppSettings();

  

  Future<LocationResult> _fetchCurrentLocation() async {
    try {
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.unableToDetermine) {
        permission = await Geolocator.requestPermission();
      }

      if (permission == LocationPermission.denied) {
        return const LocationResult.failure(
          LocationStatus.permissionDenied,
          'Location permission was denied.',
        );
      }
      if (permission == LocationPermission.deniedForever) {
        return const LocationResult.failure(
          LocationStatus.permissionDeniedForever,
          'Location permission is permanently denied. Enable it in app settings.',
        );
      }

      if (!await Geolocator.isLocationServiceEnabled()) {
        return const LocationResult.failure(
          LocationStatus.serviceDisabled,
          'Location services are turned off.',
        );
      }

      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
        ),
      );
      final placemarks = await _geocoding.placemarkFromCoordinates(
        position.latitude,
        position.longitude,
      );
      final placemark = placemarks.isEmpty ? null : placemarks.first;
      final location = LocationInfo(
        latitude: position.latitude,
        longitude: position.longitude,
        address: _formatAddress(placemark),
        area: _firstNonEmpty([placemark?.subLocality, placemark?.name]),
        street: _firstNonEmpty([placemark?.thoroughfare, placemark?.street]),
        city: _firstNonEmpty([
          placemark?.locality,
          placemark?.subAdministrativeArea,
          placemark?.subLocality,
        ]),
        state: _nonEmpty(placemark?.administrativeArea),
        country: _nonEmpty(placemark?.country),
        postalCode: _nonEmpty(placemark?.postalCode),
      );
      _currentLocation = location;
      return LocationResult.success(location);
    } on TimeoutException {
      return const LocationResult.failure(
        LocationStatus.error,
        'Getting the current location timed out.',
      );
    } on LocationServiceDisabledException {
      return const LocationResult.failure(
        LocationStatus.serviceDisabled,
        'Location services are turned off.',
      );
    } on PermissionDeniedException {
      return const LocationResult.failure(
        LocationStatus.permissionDenied,
        'Location permission was denied.',
      );
    } on PlatformException catch (error) {
      return LocationResult.failure(
        LocationStatus.error,
        error.message ?? 'The location could not be determined.',
      );
    } on MissingPluginException {
      return const LocationResult.failure(
        LocationStatus.error,
        'Location services are not available on this device.',
      );
    }


  }



  static String _formatAddress(Placemark? placemark) {
    if (placemark == null) return 'Address unavailable';

    final parts = <String?>[
      placemark.name,
      placemark.subThoroughfare,
      placemark.thoroughfare,
      placemark.street,
      placemark.subLocality,
      placemark.locality,
      placemark.subAdministrativeArea,
      placemark.administrativeArea,
      placemark.postalCode,
      placemark.country,
    ];
    final address = <String>[];
    for (final part in parts) {
      final value = _nonEmpty(part);
      if (value != null && !address.contains(value)) {
        address.add(value);
      }
    }
    return address.isEmpty ? 'Address unavailable' : address.join(', ');
  }

  static String? _firstNonEmpty(Iterable<String?> values) {
    for (final value in values) {
      final result = _nonEmpty(value);
      if (result != null) return result;
    }
    return null;
  }

  static String? _nonEmpty(String? value) {
    final trimmedValue = value?.trim();
    return trimmedValue == null || trimmedValue.isEmpty ? null : trimmedValue;
  }
}
