class Charger {
  final String id; // UUID from backend
  final String chargerName;
  final String chargerCode;
  final String chargingType;
  final String connectorType;
  final double powerKw;
  final int voltage;
  final int current;
  final int totalPorts;
  final int availablePorts;
  final String status;
  final double pricePerKwh;
  final double taxPercent;

  const Charger({
    required this.id,
    required this.chargerName,
    required this.chargerCode,
    required this.chargingType,
    required this.connectorType,
    required this.powerKw,
    this.voltage = 400,
    this.current = 150,
    this.totalPorts = 1,
    this.availablePorts = 1,
    this.status = 'AVAILABLE',
    this.pricePerKwh = 18.0,
    this.taxPercent = 18.0,
  });

  factory Charger.fromJson(Map<String, dynamic> j) => Charger(
        id: j['id']?.toString() ?? '',
        chargerName: j['name']?.toString() ?? '',
        chargerCode: j['chargerCode']?.toString() ?? '',
        chargingType: j['chargerType']?['name']?.toString() ?? 'DC Fast Charging',
        connectorType: j['chargerType']?['code']?.toString() ?? 'CCS2',
        powerKw: double.tryParse(j['powerKw']?.toString() ?? '') ?? 0.0,
        voltage: int.tryParse(j['voltage']?.toString() ?? '') ?? 400,
        current: int.tryParse(j['current']?.toString() ?? '') ?? 150,
        totalPorts: int.tryParse(j['totalPorts']?.toString() ?? '') ?? 1,
        availablePorts: int.tryParse(j['availablePorts']?.toString() ?? '') ?? 0,
        status: j['status']?.toString() ?? 'AVAILABLE',
        pricePerKwh: double.tryParse(j['pricing']?['pricePerKwh']?.toString() ?? '') ?? 18.0,
        taxPercent: double.tryParse(j['pricing']?['taxPercent']?.toString() ?? '') ?? 18.0,
      );

  bool get isDcFast => powerKw >= 30 || chargingType.toUpperCase().contains('DC');
}
