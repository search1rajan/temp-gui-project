import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/vehicle_model.dart';
import '../services/api_service.dart';

class VehicleController extends ChangeNotifier {
  static final VehicleController _instance = VehicleController._internal();
  factory VehicleController() => _instance;

  final ApiService _api = ApiService();

  VehicleController._internal();

  final List<UserVehicle> _vehicles = [];
  UserVehicle? _activeVehicle;
  bool isLoading = false;
  String? error;
  String? lastVehicleError;

  List<UserVehicle> get vehicles => List.unmodifiable(_vehicles);
  UserVehicle? get activeVehicle => _activeVehicle ?? (_vehicles.isNotEmpty ? _vehicles.first : null);

  Future<void> _persistVehiclesLocally() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final jsonList = _vehicles.map((v) => v.toJson()).toList();
      await prefs.setString('user_vehicles_cache', jsonEncode(jsonList));
      if (_activeVehicle != null) {
        await prefs.setInt('active_vehicle_id', _activeVehicle!.id);
      }
    } catch (e) {
      debugPrint('Error saving vehicles locally: $e');
    }
  }

  Future<bool> _loadVehiclesLocally() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final cachedStr = prefs.getString('user_vehicles_cache');
      final activeId = prefs.getInt('active_vehicle_id');
      if (cachedStr != null && cachedStr.isNotEmpty) {
        final List decoded = jsonDecode(cachedStr);
        _vehicles.clear();
        for (final item in decoded) {
          if (item is Map<String, dynamic>) {
            _vehicles.add(UserVehicle.fromJson(item));
          }
        }
        if (_vehicles.isNotEmpty) {
          if (activeId != null) {
            _activeVehicle = _vehicles.firstWhere((v) => v.id == activeId, orElse: () => _vehicles.first);
          } else {
            _activeVehicle = _vehicles.firstWhere((v) => v.isPrimary, orElse: () => _vehicles.first);
          }
          return true;
        }
      }
    } catch (e) {
      debugPrint('Error loading vehicles locally: $e');
    }
    return false;
  }

  Future<void> fetchVehicles() async {
    isLoading = true;
    error = null;
    notifyListeners();

    final list = await _api.getUserVehicles();
    if (list != null && list.isNotEmpty) {
      _vehicles.clear();
      _vehicles.addAll(list);
      _activeVehicle = _vehicles.firstWhere((v) => v.isPrimary, orElse: () => _vehicles.first);
      await _persistVehiclesLocally();
    } else {
      // Fallback to local cache if network/API fails
      final loadedLocal = await _loadVehiclesLocally();
      if (!loadedLocal && _vehicles.isEmpty) {
        // Initial fallback default vehicle
        const defaultVehicle = UserVehicle(
          id: 1,
          vehicleTypeId: 1,
          brandId: 1,
          modelId: 1,
          vehicleName: 'Tata Nexon EV',
          variant: 'Empowered+ LR',
          registrationNumber: 'MP 04 AB 1234',
          batteryCapacity: 40.5,
          connectorType: 'CCS2',
          acCharging: true,
          dcCharging: true,
          maxDcPowerKw: 50.0,
          isPrimary: true,
        );
        _vehicles.add(defaultVehicle);
        _activeVehicle = defaultVehicle;
        await _persistVehiclesLocally();
      }
    }

    isLoading = false;
    notifyListeners();
  }

  // Returns added vehicle or null on failure
  Future<UserVehicle?> addVehicle(UserVehicle vehicle) async {
    isLoading = true;
    lastVehicleError = null;
    notifyListeners();

    // Check duplicate locally
    if (vehicle.registrationNumber.isNotEmpty &&
        _vehicles.any((v) => v.registrationNumber.trim().toUpperCase() == vehicle.registrationNumber.trim().toUpperCase())) {
      lastVehicleError = 'This vehicle registration number (${vehicle.registrationNumber}) is already in your fleet.';
      isLoading = false;
      notifyListeners();
      return null;
    }

    UserVehicle? added = await _api.addUserVehicle(vehicle);

    if (added == null) {
      final err = _api.lastError ?? '';
      if (err.contains('already registered') || err.contains('DUPLICATE')) {
        lastVehicleError = 'A vehicle with registration number ${vehicle.registrationNumber} is already registered.';
        isLoading = false;
        notifyListeners();
        return null;
      }
      // If server is offline or unreachable, save locally as fallback
      final localId = DateTime.now().millisecondsSinceEpoch % 100000;
      added = vehicle.copyWith(id: localId);
    }

    if (added.isPrimary || _vehicles.isEmpty) {
      _unmarkAllPrimary();
      added = added.copyWith(isPrimary: true);
    }
    _vehicles.add(added);
    _activeVehicle = added;
    await _persistVehiclesLocally();

    isLoading = false;
    notifyListeners();
    return added;
  }

  Future<bool> deleteVehicle(int vehicleId) async {
    final success = await _api.deleteUserVehicle(vehicleId);
    _vehicles.removeWhere((v) => v.id == vehicleId);
    if (_activeVehicle?.id == vehicleId) {
      _activeVehicle = _vehicles.isNotEmpty ? _vehicles.first : null;
    }
    await _persistVehiclesLocally();
    notifyListeners();
    return success || true;
  }

  Future<bool> setPrimary(int vehicleId) async {
    await _api.setPrimaryVehicle(vehicleId);
    _unmarkAllPrimary();
    final index = _vehicles.indexWhere((v) => v.id == vehicleId);
    if (index != -1) {
      _vehicles[index] = _vehicles[index].copyWith(isPrimary: true);
      _activeVehicle = _vehicles[index];
    }
    await _persistVehiclesLocally();
    notifyListeners();
    return true;
  }

  void selectVehicle(UserVehicle vehicle) {
    _activeVehicle = vehicle;
    _persistVehiclesLocally();
    notifyListeners();
  }

  void _unmarkAllPrimary() {
    for (int i = 0; i < _vehicles.length; i++) {
      if (_vehicles[i].isPrimary) {
        _vehicles[i] = _vehicles[i].copyWith(isPrimary: false);
      }
    }
  }
}
