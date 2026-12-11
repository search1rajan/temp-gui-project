class VehicleType {
  final int id;
  final String name;
  final String icon;
  final String description;

  const VehicleType({
    required this.id,
    required this.name,
    required this.icon,
    required this.description,
  });
}

class VehicleBrand {
  final int id;
  final int vehicleTypeId;
  final String brandName;

  const VehicleBrand({
    required this.id,
    required this.vehicleTypeId,
    required this.brandName,
  });
}

class VehicleModelSpec {
  final int id;
  final int brandId;
  final String modelName;
  final String variant;
  final int modelYear;
  final double batteryCapacity; // kWh
  final int rangeKm;
  final String connectorType; // CCS2, Type 2, CHAdeMO, GB/T, Ather Proprietary
  final bool acCharging;
  final bool dcCharging;
  final double maxAcPowerKw;
  final double maxDcPowerKw;

  const VehicleModelSpec({
    required this.id,
    required this.brandId,
    required this.modelName,
    required this.variant,
    required this.modelYear,
    required this.batteryCapacity,
    required this.rangeKm,
    required this.connectorType,
    this.acCharging = true,
    this.dcCharging = true,
    this.maxAcPowerKw = 7.2,
    this.maxDcPowerKw = 50.0,
  });
}

class UserVehicle {
  final int id;
  final int vehicleTypeId;
  final int brandId;
  final int? modelId;
  final String vehicleName;
  final String variant;
  final String registrationNumber;
  final double batteryCapacity;
  final String connectorType;
  final bool acCharging;
  final bool dcCharging;
  final double maxDcPowerKw;
  final bool isPrimary;

  const UserVehicle({
    required this.id,
    required this.vehicleTypeId,
    required this.brandId,
    this.modelId,
    required this.vehicleName,
    required this.variant,
    required this.registrationNumber,
    required this.batteryCapacity,
    required this.connectorType,
    this.acCharging = true,
    this.dcCharging = true,
    this.maxDcPowerKw = 50.0,
    this.isPrimary = false,
  });

  UserVehicle copyWith({
    int? id,
    int? vehicleTypeId,
    int? brandId,
    int? modelId,
    String? vehicleName,
    String? variant,
    String? registrationNumber,
    double? batteryCapacity,
    String? connectorType,
    bool? acCharging,
    bool? dcCharging,
    double? maxDcPowerKw,
    bool? isPrimary,
  }) {
    return UserVehicle(
      id: id ?? this.id,
      vehicleTypeId: vehicleTypeId ?? this.vehicleTypeId,
      brandId: brandId ?? this.brandId,
      modelId: modelId ?? this.modelId,
      vehicleName: vehicleName ?? this.vehicleName,
      variant: variant ?? this.variant,
      registrationNumber: registrationNumber ?? this.registrationNumber,
      batteryCapacity: batteryCapacity ?? this.batteryCapacity,
      connectorType: connectorType ?? this.connectorType,
      acCharging: acCharging ?? this.acCharging,
      dcCharging: dcCharging ?? this.dcCharging,
      maxDcPowerKw: maxDcPowerKw ?? this.maxDcPowerKw,
      isPrimary: isPrimary ?? this.isPrimary,
    );
  }
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'vehicleTypeId': vehicleTypeId,
      'brandId': brandId,
      'modelId': modelId,
      'vehicleName': vehicleName,
      'variant': variant,
      'registrationNumber': registrationNumber,
      'batteryCapacity': batteryCapacity,
      'connectorType': connectorType,
      'acCharging': acCharging,
      'dcCharging': dcCharging,
      'maxDcPowerKw': maxDcPowerKw,
      'isPrimary': isPrimary,
    };
  }

  factory UserVehicle.fromJson(Map<String, dynamic> json) {
    return UserVehicle(
      id: json['id'] is int ? json['id'] : (int.tryParse(json['id']?.toString() ?? '') ?? 0),
      vehicleTypeId: json['vehicleTypeId'] is int
          ? json['vehicleTypeId']
          : (int.tryParse(json['vehicleTypeId']?.toString() ?? '') ?? 1),
      brandId: json['brandId'] is int
          ? json['brandId']
          : (int.tryParse(json['brandId']?.toString() ?? '') ?? 1),
      modelId: json['modelId'] == null
          ? null
          : (json['modelId'] is int
              ? json['modelId']
              : int.tryParse(json['modelId'].toString())),
      vehicleName: json['vehicleName']?.toString() ?? 'EV Vehicle',
      variant: json['variant']?.toString() ?? 'Standard',
      registrationNumber: json['registrationNumber']?.toString() ?? '',
      batteryCapacity: double.tryParse(json['batteryCapacity']?.toString() ?? '') ?? 40.5,
      connectorType: json['connectorType']?.toString() ?? 'CCS2',
      acCharging: json['acCharging'] ?? true,
      dcCharging: json['dcCharging'] ?? true,
      maxDcPowerKw: double.tryParse(json['maxDcPowerKw']?.toString() ?? '') ?? 50.0,
      isPrimary: json['isPrimary'] ?? false,
    );
  }
}

// ----------------------------------------------------
// PRE-SEEDED VEHICLE MASTER DATABASE (ALIGNED WITH BACKEND)
// ----------------------------------------------------
class VehicleMasterData {
  static const List<VehicleType> types = [
    VehicleType(
      id: 1,
      name: 'Electric Car / SUV',
      icon: 'directions_car_filled_rounded',
      description: 'Passenger electric cars and SUVs (CCS2, Type 2, GB/T)',
    ),
    VehicleType(
      id: 2,
      name: 'Electric 2-Wheeler',
      icon: 'two_wheeler_rounded',
      description: 'Electric scooters and motorcycles',
    ),
    VehicleType(
      id: 3,
      name: 'Electric Bus',
      icon: 'directions_bus_rounded',
      description: 'Heavy transit passenger buses (CCS2 150kW+)',
    ),
    VehicleType(
      id: 4,
      name: 'Electric Commercial Truck / Van',
      icon: 'local_shipping_rounded',
      description: 'Commercial cargo & logistics EV fleet',
    ),
  ];

  static const List<VehicleBrand> brands = [
    VehicleBrand(id: 1, vehicleTypeId: 1, brandName: 'Tata Motors EV'),
    VehicleBrand(id: 2, vehicleTypeId: 1, brandName: 'MG Motor'),
    VehicleBrand(id: 3, vehicleTypeId: 1, brandName: 'Mahindra Electric'),
    VehicleBrand(id: 4, vehicleTypeId: 1, brandName: 'Hyundai EV'),
    VehicleBrand(id: 5, vehicleTypeId: 2, brandName: 'Ather Energy'),
    VehicleBrand(id: 6, vehicleTypeId: 2, brandName: 'Ola Electric'),
    VehicleBrand(id: 7, vehicleTypeId: 3, brandName: 'Switch Mobility (Ashok Leyland)'),
  ];

  static const List<VehicleModelSpec> models = [
    VehicleModelSpec(
      id: 1,
      brandId: 1,
      modelName: 'Nexon EV',
      variant: 'Empowered+ Long Range',
      modelYear: 2025,
      batteryCapacity: 40.5,
      rangeKm: 465,
      connectorType: 'CCS2',
      maxAcPowerKw: 7.2,
      maxDcPowerKw: 50.0,
    ),
    VehicleModelSpec(
      id: 6,
      brandId: 1,
      modelName: 'Punch EV',
      variant: 'Empowered+ LR',
      modelYear: 2025,
      batteryCapacity: 35.0,
      rangeKm: 421,
      connectorType: 'CCS2',
      maxAcPowerKw: 7.2,
      maxDcPowerKw: 50.0,
    ),
    VehicleModelSpec(
      id: 2,
      brandId: 2,
      modelName: 'ZS EV',
      variant: 'Exclusive Pro',
      modelYear: 2025,
      batteryCapacity: 50.3,
      rangeKm: 461,
      connectorType: 'CCS2',
      maxAcPowerKw: 7.4,
      maxDcPowerKw: 60.0,
    ),
    VehicleModelSpec(
      id: 3,
      brandId: 3,
      modelName: 'XUV400 EV',
      variant: 'EL Pro',
      modelYear: 2025,
      batteryCapacity: 39.4,
      rangeKm: 456,
      connectorType: 'CCS2',
      maxAcPowerKw: 7.2,
      maxDcPowerKw: 50.0,
    ),
    VehicleModelSpec(
      id: 7,
      brandId: 4,
      modelName: 'Ioniq 5',
      variant: 'RWD Ultra',
      modelYear: 2025,
      batteryCapacity: 72.6,
      rangeKm: 631,
      connectorType: 'CCS2',
      maxAcPowerKw: 11.0,
      maxDcPowerKw: 350.0,
    ),
    VehicleModelSpec(
      id: 4,
      brandId: 5,
      modelName: '450X Gen 3',
      variant: 'HR Performance',
      modelYear: 2025,
      batteryCapacity: 3.7,
      rangeKm: 150,
      connectorType: 'Ather Proprietary',
      maxAcPowerKw: 1.5,
      maxDcPowerKw: 3.3,
    ),
    VehicleModelSpec(
      id: 8,
      brandId: 6,
      modelName: 'S1 Pro Gen 2',
      variant: '4kWh Hyper',
      modelYear: 2025,
      batteryCapacity: 4.0,
      rangeKm: 195,
      connectorType: 'Type 2',
      maxAcPowerKw: 1.5,
      maxDcPowerKw: 3.0,
    ),
    VehicleModelSpec(
      id: 5,
      brandId: 7,
      modelName: 'EiV 12 Ultra Transit Bus',
      variant: 'Electric Low Floor City Bus',
      modelYear: 2025,
      batteryCapacity: 240.0,
      rangeKm: 300,
      connectorType: 'CCS2',
      acCharging: false,
      dcCharging: true,
      maxAcPowerKw: 0.0,
      maxDcPowerKw: 150.0,
    ),
  ];
}
