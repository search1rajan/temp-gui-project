import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';

class LocationService extends ChangeNotifier {
  static final LocationService _instance = LocationService._internal();
  factory LocationService() => _instance;
  LocationService._internal();

  static const double defaultLat = 23.2599;
  static const double defaultLng = 77.4126;

  double latitude = defaultLat;
  double longitude = defaultLng;
  bool isLoading = false;
  bool hasRealLocation = false;
  String? error;

  Future<void> fetchLocation() async {
    isLoading = true;
    error = null;
    notifyListeners();

    try {
      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }

      if (permission == LocationPermission.deniedForever ||
          permission == LocationPermission.denied) {
        error = 'Location permission denied';
        isLoading = false;
        notifyListeners();
        return;
      }

      // Fast path: get last known position immediately
      try {
        final lastKnown = await Geolocator.getLastKnownPosition();
        if (lastKnown != null) {
          latitude = lastKnown.latitude;
          longitude = lastKnown.longitude;
          hasRealLocation = true;
          notifyListeners();
        }
      } catch (_) {}

      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled && !hasRealLocation) {
        error = 'Location services are disabled';
        isLoading = false;
        notifyListeners();
        return;
      }

      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 15),
        ),
      );

      latitude = position.latitude;
      longitude = position.longitude;
      hasRealLocation = true;
    } catch (e) {
      if (!hasRealLocation) {
        error = 'Could not get location';
      }
    }

    isLoading = false;
    notifyListeners();
  }
}
