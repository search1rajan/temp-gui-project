import 'dart:async';
import 'package:flutter/material.dart';
import '../services/api_service.dart';

class LiveChargingSession {
  final String id;
  final bool isCharging;
  final double chargePercentage; // 0.0 - 1.0
  final double energyDeliveredKwh;
  final double powerKw;
  final String timeRemaining;
  final double currentCost;
  final String stationName;
  final String chargerCode;

  const LiveChargingSession({
    required this.id,
    required this.isCharging,
    required this.chargePercentage,
    required this.energyDeliveredKwh,
    required this.powerKw,
    required this.timeRemaining,
    required this.currentCost,
    required this.stationName,
    required this.chargerCode,
  });

  factory LiveChargingSession.fromJson(Map<String, dynamic> json) {
    final soc = double.tryParse(json['currentSoc']?.toString() ?? '') ?? 0;
    final target = double.tryParse(json['targetSoc']?.toString() ?? '') ?? 100;
    final energy = double.tryParse(json['energyConsumedKwh']?.toString() ?? json['energyDeliveredKwh']?.toString() ?? '') ?? 0;
    final power = double.tryParse(json['chargingSpeedKw']?.toString() ?? json['powerKw']?.toString() ?? '') ?? 0;
    final cost = double.tryParse(json['totalAmount']?.toString() ?? json['currentCost']?.toString() ?? '') ?? 0;

    // Estimate time remaining
    String timeLeft = '--';
    if (power > 0 && target > soc) {
      final batteryKwh = double.tryParse(json['batteryCapacityKwh']?.toString() ?? json['vehicle']?['batteryCapacity']?.toString() ?? '') ?? 40.0;
      final remainingKwh = batteryKwh * (target - soc) / 100;
      final mins = (remainingKwh / power * 60).round();
      timeLeft = mins > 0 ? '$mins mins' : 'Almost done';
    }

    final isOngoing = json['status'] == 'IN_PROGRESS' || json['status'] == 'in_progress';

    return LiveChargingSession(
      id: json['id']?.toString() ?? '',
      isCharging: isOngoing,
      chargePercentage: (soc / 100).clamp(0.0, 1.0),
      energyDeliveredKwh: energy,
      powerKw: power,
      timeRemaining: timeLeft,
      currentCost: cost,
      stationName: json['chargingStation']?['name']?.toString() ?? json['charger']?['station']?['name']?.toString() ?? 'Charging Station',
      chargerCode: json['charger']?['chargerCode']?.toString() ?? json['sessionCode']?.toString() ?? '',
    );
  }
}

class ChargingController extends ChangeNotifier {
  final _api = ApiService();

  LiveChargingSession? _session;
  bool _isLoading = false;
  bool _isStarting = false;
  bool _isStopping = false;
  String? _error;
  Timer? _pollTimer;

  LiveChargingSession? get session => _session;
  bool get hasActiveSession => _session?.isCharging == true;
  bool get isLoading => _isLoading;
  bool get isStarting => _isStarting;
  bool get isStopping => _isStopping;
  String? get error => _error;

  /// Fetch live session once (call on init)
  Future<void> fetchLiveSession() async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    final res = await _api.getLiveChargingSession();
    _isLoading = false;

    if (res != null && res['data'] != null) {
      final data = res['data'] as Map<String, dynamic>;
      if (data['hasActiveSession'] == true && data['session'] != null) {
        _session = LiveChargingSession.fromJson(data['session'] as Map<String, dynamic>);
        _startPolling();
      } else {
        _session = null;
        _stopPolling();
      }
    }
    notifyListeners();
  }

  /// Start a new charging session
  Future<String?> startSession({
    required String chargerCode,
    int? vehicleId,
    int currentSoc = 20,
    int targetSoc = 80,
  }) async {
    _isStarting = true;
    _error = null;
    notifyListeners();

    final res = await _api.startChargingSession(
      chargerCodeOrId: chargerCode,
      vehicleId: vehicleId,
      currentSoc: currentSoc,
      targetSoc: targetSoc,
    );

    _isStarting = false;

    if (res != null && res['success'] == true) {
      final sessionData = res['data']?['session'] ?? res['data'];
      if (sessionData != null) {
        _session = LiveChargingSession.fromJson(sessionData as Map<String, dynamic>);
        _startPolling();
      }
      notifyListeners();
      return null; // success
    } else {
      _error = res?['message']?.toString() ?? 'Failed to start charging session';
      notifyListeners();
      return _error;
    }
  }

  /// Stop the active charging session
  Future<String?> stopSession() async {
    _isStopping = true;
    _error = null;
    notifyListeners();

    final res = await _api.stopChargingSession();

    _isStopping = false;

    if (res != null && res['success'] == true) {
      _session = null;
      _stopPolling();
      notifyListeners();
      return null; // success
    } else {
      _error = res?['message']?.toString() ?? 'Failed to stop charging session';
      notifyListeners();
      return _error;
    }
  }

  void _startPolling() {
    _pollTimer?.cancel();
    _pollTimer = Timer.periodic(const Duration(seconds: 10), (_) async {
      final res = await _api.getLiveChargingSession();
      if (res != null && res['data'] != null) {
        final data = res['data'] as Map<String, dynamic>;
        if (data['hasActiveSession'] == true && data['session'] != null) {
          _session = LiveChargingSession.fromJson(data['session'] as Map<String, dynamic>);
        } else {
          _session = null;
          _stopPolling();
        }
        notifyListeners();
      }
    });
  }

  void _stopPolling() {
    _pollTimer?.cancel();
    _pollTimer = null;
  }

  @override
  void dispose() {
    _stopPolling();
    super.dispose();
  }
}
