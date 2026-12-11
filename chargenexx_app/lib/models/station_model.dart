import 'package:flutter/material.dart';
import 'charger_model.dart';
import 'vehicle_model.dart';

class CompatibilityResult {
  final bool isCompatible;
  final String primaryConnector;
  final double maxPowerKw;
  final String statusText;
  final Color badgeColor;
  final String reason;
  final List<Charger> compatibleChargers;

  const CompatibilityResult({
    required this.isCompatible,
    required this.primaryConnector,
    required this.maxPowerKw,
    required this.statusText,
    required this.badgeColor,
    required this.reason,
    required this.compatibleChargers,
  });
}

class Station {
  final String id; // UUID
  final String name;
  final String stationCode;
  final String operatorName;
  final String address;
  final String city;
  final String state;
  final double latitude;
  final double longitude;
  final String stationType;
  final double rating;
  final int totalReviews;
  final List<String> amenities;
  final bool is24Hours;
  final List<Charger> chargers;
  final double distanceKm;
  final String distanceText;
  final String durationText;
  final String availability;
  final String price;
  final Color availabilityColor;
  final String? imageUrl;
  final String? contactNumber;
  final String? googleNavigationUrl;
  final String? description;
  final int totalPorts;
  final int availablePorts;

  const Station({
    required this.id,
    required this.name,
    this.stationCode = '',
    this.operatorName = 'ChargeNexx Grid',
    this.address = '',
    this.city = '',
    this.state = '',
    this.latitude = 0.0,
    this.longitude = 0.0,
    this.stationType = 'Public Charging Station',
    this.rating = 0.0,
    this.totalReviews = 0,
    this.amenities = const [],
    this.is24Hours = true,
    this.chargers = const [],
    this.distanceKm = 0.0,
    this.distanceText = '',
    this.durationText = '',
    required this.availability,
    required this.price,
    required this.availabilityColor,
    this.imageUrl,
    this.contactNumber,
    this.googleNavigationUrl,
    this.description,
    this.totalPorts = 0,
    this.availablePorts = 0,
  });

  // Build from nearby search response item
  factory Station.fromNearbyJson(Map<String, dynamic> j) {
    final chargers = (j['chargers'] as List? ?? [])
        .map((c) => Charger.fromJson(c))
        .toList();

    final avail = j['availablePorts'] ?? 0;
    final total = j['totalPorts'] ?? 0;
    final hasAvail = j['hasAvailableGuns'] == true;

    final availText = total > 0 ? '$avail/$total Available' : 'Unknown';
    final availColor = hasAvail
        ? const Color(0xFF00E599)
        : const Color(0xFFF59E0B);

    // Price from first charger
    double minPrice = 0;
    if (chargers.isNotEmpty) {
      minPrice = chargers.map((c) => c.pricePerKwh).reduce((a, b) => a < b ? a : b);
    }

    return Station(
      id: j['id']?.toString() ?? '',
      name: j['name']?.toString() ?? '',
      stationCode: j['stationCode']?.toString() ?? '',
      address: j['address']?.toString() ?? '',
      latitude: double.tryParse(j['latitude']?.toString() ?? '') ?? 0.0,
      longitude: double.tryParse(j['longitude']?.toString() ?? '') ?? 0.0,
      rating: double.tryParse(j['rating']?.toString() ?? '') ?? 0.0,
      totalReviews: int.tryParse(j['totalReviews']?.toString() ?? '') ?? 0,
      chargers: chargers,
      distanceKm: double.tryParse(j['distanceKm']?.toString() ?? '') ?? 0.0,
      distanceText: j['distanceText']?.toString() ?? '',
      durationText: j['durationText']?.toString() ?? '',
      availability: availText,
      price: minPrice > 0 ? '₹${minPrice.toInt()}/kWh' : 'N/A',
      availabilityColor: availColor,
      imageUrl: j['imageUrl']?.toString(),
      contactNumber: j['contactNumber']?.toString(),
      googleNavigationUrl: j['googleNavigationUrl']?.toString(),
      description: j['description']?.toString(),
      totalPorts: int.tryParse(j['totalPorts']?.toString() ?? '') ?? 0,
      availablePorts: int.tryParse(j['availablePorts']?.toString() ?? '') ?? 0,
      is24Hours: j['operatingSchedule']?['openTime'] == '00:00',
    );
  }

  // Build from detail response
  factory Station.fromDetailJson(Map<String, dynamic> j) => Station.fromNearbyJson(j);

  // Compatibility check against user vehicle
  CompatibilityResult checkCompatibility(UserVehicle? vehicle) {
    if (vehicle == null || chargers.isEmpty) {
      return CompatibilityResult(
        isCompatible: true,
        primaryConnector: chargers.isNotEmpty ? chargers.first.connectorType : 'CCS2',
        maxPowerKw: chargers.isNotEmpty ? chargers.first.powerKw : 0,
        statusText: 'Compatible',
        badgeColor: const Color(0xFF00E599),
        reason: 'General compatibility',
        compatibleChargers: chargers,
      );
    }

    final matched = <Charger>[];
    final vConnector = vehicle.connectorType.toUpperCase().trim();

    for (final charger in chargers) {
      final cConnector = charger.connectorType.toUpperCase().trim();
      var matches = vConnector == cConnector ||
          (vConnector.contains('CCS') && cConnector.contains('CCS')) ||
          (vConnector.contains('TYPE2') && cConnector.contains('TYPE2')) ||
          (vConnector.contains('TYPE 2') && cConnector.contains('TYPE2'));
      if (matches) matched.add(charger);
    }

    if (matched.isNotEmpty) {
      matched.sort((a, b) => b.powerKw.compareTo(a.powerKw));
      final best = matched.first;
      return CompatibilityResult(
        isCompatible: true,
        primaryConnector: best.connectorType,
        maxPowerKw: best.powerKw,
        statusText: '100% Compatible • ${best.connectorType} ${best.powerKw.toInt()}kW',
        badgeColor: const Color(0xFF00E599),
        reason: 'Supports ${best.connectorType} (${best.powerKw.toInt()} kW)',
        compatibleChargers: matched,
      );
    }

    return CompatibilityResult(
      isCompatible: false,
      primaryConnector: chargers.first.connectorType,
      maxPowerKw: 0,
      statusText: 'Incompatible for ${vehicle.vehicleName}',
      badgeColor: const Color(0xFFEF4444),
      reason: 'Connector mismatch: ${chargers.map((c) => c.connectorType).toSet().join('/')} vs ${vehicle.connectorType}',
      compatibleChargers: const [],
    );
  }
}
