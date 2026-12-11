import 'package:flutter/material.dart';
import '../models/station_model.dart';
import '../services/api_service.dart';

class StationController extends ChangeNotifier {
  static final StationController _instance = StationController._internal();
  factory StationController() => _instance;
  StationController._internal();

  final ApiService _api = ApiService();

  List<Station> stations = [];
  Station? selectedStation;
  bool isLoading = false;
  bool isDetailLoading = false;
  String? error;

  Future<void> fetchNearby({
    required double latitude,
    required double longitude,
    double radius = 50.0,
    int? vehicleId,
  }) async {
    isLoading = true;
    error = null;
    notifyListeners();

    final res = await _api.searchNearbyStations(
      latitude: latitude,
      longitude: longitude,
      radius: radius,
      vehicleId: vehicleId,
    );

    if (res != null && res['success'] == true) {
      final data = res['data'];
      final list = data['stations'] as List? ?? [];
      stations = list.map((s) => Station.fromNearbyJson(s)).toList();
      if (stations.isNotEmpty && selectedStation == null) {
        selectedStation = stations.first;
      }
    } else {
      error = 'Failed to load stations';
    }

    isLoading = false;
    notifyListeners();
  }

  Future<Station?> fetchDetail(String stationId, {int? vehicleId}) async {
    isDetailLoading = true;
    notifyListeners();

    final res = await _api.getStationDetail(stationId, vehicleId: vehicleId);
    Station? detail;

    if (res != null && res['success'] == true) {
      detail = Station.fromDetailJson(res['data']);
      // Update in list if present
      final idx = stations.indexWhere((s) => s.id == stationId);
      if (idx != -1) stations[idx] = detail;
    }

    isDetailLoading = false;
    notifyListeners();
    return detail;
  }

  void selectStation(Station station) {
    selectedStation = station;
    notifyListeners();
  }
}
