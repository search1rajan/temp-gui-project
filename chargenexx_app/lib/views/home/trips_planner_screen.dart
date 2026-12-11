import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/theme/app_theme.dart';
import '../../controllers/vehicle_controller.dart';
import '../../controllers/charging_controller.dart';
import '../../controllers/station_controller.dart';

class TripCorridor {
  final String id;
  final String name;
  final String origin;
  final String destination;
  final double distanceKm;
  final String highway;
  final List<String> defaultStopNames;

  const TripCorridor({
    required this.id,
    required this.name,
    required this.origin,
    required this.destination,
    required this.distanceKm,
    required this.highway,
    required this.defaultStopNames,
  });
}

class TripsPlannerScreen extends StatefulWidget {
  const TripsPlannerScreen({super.key});

  @override
  State<TripsPlannerScreen> createState() => _TripsPlannerScreenState();
}

class _TripsPlannerScreenState extends State<TripsPlannerScreen> {
  final _vehicleController = VehicleController();
  final _chargingController = ChargingController();
  final _stationController = StationController();

  static const List<TripCorridor> _corridors = [
    TripCorridor(
      id: 'lucknow_varanasi',
      name: 'Lucknow → Varanasi',
      origin: 'Lucknow, Uttar Pradesh',
      destination: 'Varanasi, Uttar Pradesh',
      distanceKm: 312.0,
      highway: 'Purvanchal Expressway & NH31',
      defaultStopNames: ['ChargeNexx Kanpur', 'Prayagraj Supercharge Hub'],
    ),
    TripCorridor(
      id: 'delhi_jaipur',
      name: 'Delhi → Jaipur',
      origin: 'Delhi (Connaught Place)',
      destination: 'Jaipur (MI Road Hub)',
      distanceKm: 268.0,
      highway: 'NH48 Express Corridor',
      defaultStopNames: ['Manesar Supercharger Hub', 'Dharuhera Highway Oasis'],
    ),
    TripCorridor(
      id: 'bhopal_indore',
      name: 'Bhopal → Indore',
      origin: 'Bhopal (MP Nagar)',
      destination: 'Indore (Vijay Nagar)',
      distanceKm: 195.0,
      highway: 'Bhopal-Indore 4-Lane State Corridor',
      defaultStopNames: ['Ashta Highway EV Rest Stop', 'Dewas Bypass Fast Hub'],
    ),
    TripCorridor(
      id: 'mumbai_pune',
      name: 'Mumbai → Pune',
      origin: 'Mumbai (Bandra Kurla Complex)',
      destination: 'Pune (Shivaji Nagar)',
      distanceKm: 148.0,
      highway: 'Yashwantrao Chavan Expressway',
      defaultStopNames: ['Khalapur Toll Plaza DC Fast', 'Urse Food Mall Super Hub'],
    ),
    TripCorridor(
      id: 'bengaluru_mysuru',
      name: 'Bengaluru → Mysuru',
      origin: 'Bengaluru (Koramangala)',
      destination: 'Mysuru (Palace Grounds)',
      distanceKm: 145.0,
      highway: 'Bengaluru-Mysuru Access-Controlled Expressway',
      defaultStopNames: ['Bidadi Expressway Oasis', 'Mandya Express DC Hub'],
    ),
  ];

  late TripCorridor _selectedCorridor;
  final _originCtrl = TextEditingController();
  final _destCtrl = TextEditingController();
  final int _currentSoc = 72;
  bool _isCustomRoute = false;
  final double _customDistance = 312.0;

  @override
  void initState() {
    super.initState();
    _selectedCorridor = _corridors.first;
    _originCtrl.text = _selectedCorridor.origin;
    _destCtrl.text = _selectedCorridor.destination;

    ThemeController().addListener(_onChanged);
    _vehicleController.addListener(_onChanged);
    _chargingController.addListener(_onChanged);
    _stationController.addListener(_onChanged);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_vehicleController.vehicles.isEmpty) _vehicleController.fetchVehicles();
      _chargingController.fetchLiveSession();
      if (_stationController.stations.isEmpty) {
        _stationController.fetchNearby(latitude: 26.8500, longitude: 80.9499);
      }
    });
  }

  @override
  void dispose() {
    ThemeController().removeListener(_onChanged);
    _vehicleController.removeListener(_onChanged);
    _chargingController.removeListener(_onChanged);
    _stationController.removeListener(_onChanged);
    _originCtrl.dispose();
    _destCtrl.dispose();
    super.dispose();
  }

  void _onChanged() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) setState(() {});
    });
  }

  void _selectCorridor(TripCorridor corridor) {
    setState(() {
      _isCustomRoute = false;
      _selectedCorridor = corridor;
      _originCtrl.text = corridor.origin;
      _destCtrl.text = corridor.destination;
    });
  }

  void _swapLocations() {
    setState(() {
      final temp = _originCtrl.text;
      _originCtrl.text = _destCtrl.text;
      _destCtrl.text = temp;
      _isCustomRoute = true;
    });
  }

  // Real vehicle specs & calculations
  double get _batteryKwh => _vehicleController.activeVehicle?.batteryCapacity ?? 40.5;
  double get _effKmPerKwh => 6.2; // Standard average consumption: 6.2 km/kWh
  double get _totalTripDistance => _isCustomRoute ? _customDistance : _selectedCorridor.distanceKm;

  // Max range on full charge
  double get _fullChargeRangeKm => _batteryKwh * _effKmPerKwh;

  // Available range with current departure SOC
  double get _currentRangeKm => (_currentSoc / 100.0) * _fullChargeRangeKm;

  // Total energy needed for trip in kWh
  double get _tripEnergyKwh => _totalTripDistance / _effKmPerKwh;

  // Trip duration in hours (avg highway driving speed 75 km/h)
  double get _driveDurationHours => _totalTripDistance / 60.0;

  // Determine needed stops
  int get _requiredStops {
    if (_currentRangeKm >= _totalTripDistance * 1.15) {
      return 0; // Can reach safely with 15% reserve buffer
    }
    final deficitKm = _totalTripDistance - _currentRangeKm;
    return (deficitKm / (_fullChargeRangeKm * 0.65)).ceil().clamp(1, 3);
  }

  /// Launch Google Maps navigation route directly
  Future<void> _launchMapNavigation({String? specificLocation}) async {
    final origin = _originCtrl.text.trim();
    final dest = _destCtrl.text.trim();

    Uri mapUri;
    if (specificLocation != null && specificLocation.isNotEmpty) {
      final query = Uri.encodeComponent(specificLocation);
      mapUri = Uri.parse('https://www.google.com/maps/search/?api=1&query=$query');
    } else if (dest.isNotEmpty && origin.isNotEmpty) {
      final o = Uri.encodeComponent(origin);
      final d = Uri.encodeComponent(dest);
      mapUri = Uri.parse('https://www.google.com/maps/dir/?api=1&origin=$o&destination=$d');
    } else if (dest.isNotEmpty) {
      final d = Uri.encodeComponent(dest);
      mapUri = Uri.parse('https://www.google.com/maps/dir/?api=1&destination=$d');
    } else {
      mapUri = Uri.parse('https://www.google.com/maps');
    }

    try {
      if (await canLaunchUrl(mapUri)) {
        await launchUrl(mapUri, mode: LaunchMode.externalApplication);
      } else {
        await launchUrl(mapUri, mode: LaunchMode.inAppBrowserView);
      }
    } catch (_) {
      try {
        await launchUrl(mapUri, mode: LaunchMode.inAppBrowserView);
      } catch (err) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Could not open map: $err'),
              backgroundColor: const Color(0xFFEF4444),
              behavior: SnackBarBehavior.floating,
            ),
          );
        }
      }
    }
  }

  void _startNavigation() {
    final origin = _originCtrl.text.trim();
    final dest = _destCtrl.text.trim();
    if (origin.isEmpty || dest.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Please enter origin and destination'),
        backgroundColor: Color(0xFFEF4444),
        behavior: SnackBarBehavior.floating,
      ));
      return;
    }

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (context) {
        final safeBottom = math.max(
          MediaQuery.of(context).viewPadding.bottom,
          MediaQuery.of(context).padding.bottom,
        );

        return SafeArea(
          top: false,
          child: Container(
            decoration: BoxDecoration(
              color: AppColors.card,
              borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
              border: Border.all(color: AppColors.border),
            ),
            padding: EdgeInsets.only(
              left: 24,
              right: 24,
              top: 24,
              bottom: (safeBottom > 0 ? safeBottom : 24) + 16,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 44,
                    height: 4,
                    decoration: BoxDecoration(
                      color: AppColors.border,
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: const Color(0xFF00D27F).withValues(alpha: 0.15),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.navigation_rounded, color: Color(0xFF00D27F), size: 24),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Smart EV Navigation Ready',
                            style: TextStyle(color: AppColors.text, fontWeight: FontWeight.w800, fontSize: 16),
                          ),
                          Text(
                            '$origin → $dest',
                            style: TextStyle(color: AppColors.secondaryText, fontSize: 12),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Column(
                    children: [
                      _modalStatRow('Total Highway Distance', '${_totalTripDistance.toInt()} km'),
                      Divider(color: AppColors.border, height: 16),
                      _modalStatRow('Estimated Driving Time', '${_driveDurationHours.toInt()}h ${((_driveDurationHours % 1) * 60).round()}m'),
                      Divider(color: AppColors.border, height: 16),
                      _modalStatRow('Estimated Energy Needed', '${_tripEnergyKwh.toStringAsFixed(1)} kWh'),
                      Divider(color: AppColors.border, height: 16),
                      _modalStatRow('Suggested Charging Stops', '$_requiredStops ${_requiredStops == 1 ? 'Stop' : 'Stops'}'),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                Container(
                  width: double.infinity,
                  height: 54,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFF00D27F), Color(0xFF00A86B)],
                      begin: Alignment.centerLeft,
                      end: Alignment.centerRight,
                    ),
                    borderRadius: BorderRadius.circular(27),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFF00D27F).withValues(alpha: 0.35),
                        blurRadius: 16,
                        offset: const Offset(0, 6),
                      ),
                    ],
                  ),
                  child: ElevatedButton.icon(
                    onPressed: () {
                      Navigator.pop(context);
                      _launchMapNavigation();
                    },
                    icon: const Icon(Icons.map_rounded, color: Colors.white, size: 20),
                    label: const Text(
                      'START NAVIGATION ON MAP',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w900,
                        fontSize: 14,
                        letterSpacing: 0.5,
                      ),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.transparent,
                      shadowColor: Colors.transparent,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(27)),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _modalStatRow(String title, String val) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(title, style: TextStyle(color: AppColors.secondaryText, fontSize: 13)),
        Text(val, style: TextStyle(color: AppColors.text, fontWeight: FontWeight.w800, fontSize: 13.5)),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final vehicle = _vehicleController.activeVehicle;
    final isDark = ThemeController().isDarkMode;
    final canPop = Navigator.canPop(context);

    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: canPop
            ? IconButton(
                icon: Icon(Icons.arrow_back_ios_new_rounded, color: AppColors.text, size: 18),
                onPressed: () => Navigator.pop(context),
              )
            : null,
        title: Text(
          'Plan Your Trip',
          style: TextStyle(
            color: AppColors.text,
            fontWeight: FontWeight.w900,
            fontSize: 20,
            letterSpacing: -0.4,
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.map_rounded, color: Color(0xFF00D27F), size: 22),
            tooltip: 'Open Live Google Maps',
            onPressed: () => _launchMapNavigation(),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 1. Origin & Destination Card (Matching Mockup Screen 11)
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: AppColors.card,
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(
                    color: isDark ? const Color(0xFF22382D) : const Color(0xFFE2EFE7),
                    width: 1.2,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: isDark ? 0.35 : 0.04),
                      blurRadius: 16,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // From Input Row
                          Row(
                            children: [
                              Container(
                                width: 12,
                                height: 12,
                                decoration: const BoxDecoration(
                                  color: Color(0xFF00D27F),
                                  shape: BoxShape.circle,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'From',
                                      style: TextStyle(
                                        color: AppColors.mutedText,
                                        fontSize: 11,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    TextField(
                                      controller: _originCtrl,
                                      style: TextStyle(
                                        color: AppColors.text,
                                        fontSize: 14.5,
                                        fontWeight: FontWeight.w800,
                                      ),
                                      cursorColor: const Color(0xFF00D27F),
                                      decoration: InputDecoration(
                                        isDense: true,
                                        contentPadding: const EdgeInsets.symmetric(vertical: 4),
                                        border: InputBorder.none,
                                        hintText: 'Enter start city or address',
                                        hintStyle: TextStyle(color: AppColors.mutedText, fontSize: 13),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              IconButton(
                                icon: const Icon(Icons.location_searching_rounded, color: Color(0xFF00D27F), size: 18),
                                tooltip: 'View on Map',
                                visualDensity: VisualDensity.compact,
                                onPressed: () => _launchMapNavigation(specificLocation: _originCtrl.text),
                              ),
                            ],
                          ),

                          // Vertical Connecting Line
                          Padding(
                            padding: const EdgeInsets.only(left: 5, top: 4, bottom: 4),
                            child: Container(
                              width: 2,
                              height: 24,
                              color: const Color(0xFF00D27F).withValues(alpha: 0.4),
                            ),
                          ),

                          // To Input Row
                          Row(
                            children: [
                              const Icon(Icons.location_on_rounded, color: Color(0xFFEF4444), size: 15),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'To',
                                      style: TextStyle(
                                        color: AppColors.mutedText,
                                        fontSize: 11,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    TextField(
                                      controller: _destCtrl,
                                      style: TextStyle(
                                        color: AppColors.text,
                                        fontSize: 14.5,
                                        fontWeight: FontWeight.w800,
                                      ),
                                      cursorColor: const Color(0xFF00D27F),
                                      decoration: InputDecoration(
                                        isDense: true,
                                        contentPadding: const EdgeInsets.symmetric(vertical: 4),
                                        border: InputBorder.none,
                                        hintText: 'Enter destination city',
                                        hintStyle: TextStyle(color: AppColors.mutedText, fontSize: 13),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              IconButton(
                                icon: const Icon(Icons.map_rounded, color: Color(0xFF00D27F), size: 18),
                                tooltip: 'View on Map',
                                visualDensity: VisualDensity.compact,
                                onPressed: () => _launchMapNavigation(specificLocation: _destCtrl.text),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),

                    // Direction Swap Button
                    GestureDetector(
                      onTap: _swapLocations,
                      child: Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: const Color(0xFF00D27F).withValues(alpha: 0.12),
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: const Color(0xFF00D27F).withValues(alpha: 0.3),
                          ),
                        ),
                        child: const Icon(Icons.swap_vert_rounded, color: Color(0xFF00D27F), size: 22),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),

              // 2. Corridors quick presets
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    ..._corridors.map((c) {
                      final isSel = !_isCustomRoute && _selectedCorridor.id == c.id;
                      return Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          label: Text(c.name),
                          selected: isSel,
                          selectedColor: const Color(0xFF00D27F),
                          backgroundColor: AppColors.card,
                          labelStyle: TextStyle(
                            color: isSel ? Colors.white : AppColors.secondaryText,
                            fontWeight: FontWeight.w800,
                            fontSize: 12,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                            side: BorderSide(
                              color: isSel ? const Color(0xFF00D27F) : AppColors.border,
                            ),
                          ),
                          onSelected: (_) => _selectCorridor(c),
                        ),
                      );
                    }),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // 3. Vehicle Status Card (Matching Screen 11)
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.card,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: isDark ? const Color(0xFF22382D) : const Color(0xFFE2EFE7),
                    width: 1.2,
                  ),
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: const Color(0xFF00D27F).withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: const Icon(Icons.electric_car_rounded, color: Color(0xFF00D27F), size: 26),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            vehicle?.vehicleName.isNotEmpty == true ? vehicle!.vehicleName : 'Tata Nexon EV',
                            style: TextStyle(
                              color: AppColors.text,
                              fontWeight: FontWeight.w800,
                              fontSize: 15,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            'Range: ${_fullChargeRangeKm.toInt()} km • Battery: $_currentSoc%',
                            style: TextStyle(
                              color: AppColors.mutedText,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                        color: const Color(0xFF00D27F).withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        '$_currentSoc%',
                        style: const TextStyle(
                          color: Color(0xFF00D27F),
                          fontWeight: FontWeight.w900,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // 4. Trip Summary Card (Distance & Est Time - Screen 11)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
                decoration: BoxDecoration(
                  color: AppColors.card,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: isDark ? const Color(0xFF22382D) : const Color(0xFFE2EFE7),
                    width: 1.2,
                  ),
                ),
                child: Row(
                  children: [
                    // Distance
                    Expanded(
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: const Color(0xFF00D27F).withValues(alpha: 0.12),
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(Icons.explore_rounded, color: Color(0xFF00D27F), size: 20),
                          ),
                          const SizedBox(width: 10),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Distance',
                                style: TextStyle(color: AppColors.mutedText, fontSize: 11, fontWeight: FontWeight.w600),
                              ),
                              Text(
                                '${_totalTripDistance.toInt()} km',
                                style: TextStyle(color: AppColors.text, fontWeight: FontWeight.w900, fontSize: 15),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    Container(width: 1, height: 36, color: AppColors.border),
                    const SizedBox(width: 14),

                    // Est Time
                    Expanded(
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: const Color(0xFF0EA5E9).withValues(alpha: 0.12),
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(Icons.schedule_rounded, color: Color(0xFF0EA5E9), size: 20),
                          ),
                          const SizedBox(width: 10),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Est. Time',
                                style: TextStyle(color: AppColors.mutedText, fontSize: 11, fontWeight: FontWeight.w600),
                              ),
                              Text(
                                '${_driveDurationHours.toInt()} hr ${((_driveDurationHours % 1) * 60).round()} min',
                                style: TextStyle(color: AppColors.text, fontWeight: FontWeight.w900, fontSize: 15),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),

              // 5. Charging Stops Section (Matching Screen 11)
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Charging Stops ($_requiredStops)',
                    style: TextStyle(
                      color: AppColors.text,
                      fontWeight: FontWeight.w800,
                      fontSize: 16,
                    ),
                  ),
                  TextButton.icon(
                    onPressed: () => _launchMapNavigation(specificLocation: 'EV Charging Station on route ${_originCtrl.text} to ${_destCtrl.text}'),
                    icon: const Icon(Icons.add_rounded, color: Color(0xFF00D27F), size: 18),
                    label: const Text(
                      'Add Stop',
                      style: TextStyle(
                        color: Color(0xFF00D27F),
                        fontWeight: FontWeight.w800,
                        fontSize: 13,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),

              // Stop Card
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.card,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: isDark ? const Color(0xFF22382D) : const Color(0xFFE2EFE7),
                    width: 1.2,
                  ),
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: const Color(0xFF00D27F).withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(Icons.ev_station_rounded, color: Color(0xFF00D27F), size: 24),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _selectedCorridor.defaultStopNames.isNotEmpty
                                ? _selectedCorridor.defaultStopNames.first
                                : 'ChargeNexx Kanpur',
                            style: TextStyle(
                              color: AppColors.text,
                              fontWeight: FontWeight.w800,
                              fontSize: 14.5,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            'DC Fast • 60 kW  (At ${(_totalTripDistance * 0.52).toInt()} km)',
                            style: TextStyle(
                              color: AppColors.mutedText,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.directions_rounded, color: Color(0xFF00D27F), size: 24),
                      tooltip: 'Navigate to Station',
                      onPressed: () => _launchMapNavigation(
                        specificLocation: _selectedCorridor.defaultStopNames.isNotEmpty
                            ? _selectedCorridor.defaultStopNames.first
                            : 'ChargeNexx Kanpur',
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 26),

              // 6. Action Button (Confirm Trip & Start Navigation Map)
              Container(
                width: double.infinity,
                height: 54,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF00D27F), Color(0xFF00A86B)],
                    begin: Alignment.centerLeft,
                    end: Alignment.centerRight,
                  ),
                  borderRadius: BorderRadius.circular(27),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF00D27F).withValues(alpha: 0.35),
                      blurRadius: 16,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                child: ElevatedButton.icon(
                  onPressed: _startNavigation,
                  icon: const Icon(Icons.check_circle_rounded, color: Colors.white, size: 20),
                  label: const Text(
                    'Confirm Trip & Sync EV',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                      fontSize: 16,
                      letterSpacing: 0.3,
                    ),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.transparent,
                    shadowColor: Colors.transparent,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(27)),
                  ),
                ),
              ),
              const SizedBox(height: 28),
            ],
          ),
        ),
      ),
    );
  }
}
