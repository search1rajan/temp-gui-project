import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../core/theme/app_theme.dart';
import '../../controllers/station_controller.dart';
import '../../controllers/vehicle_controller.dart';
import '../../controllers/user_controller.dart';
import '../../controllers/charging_controller.dart';
import '../../services/location_service.dart';
import '../../models/station_model.dart';
import '../../models/vehicle_model.dart';
import 'notifications_bottom_sheet.dart';
import 'station_detail_screen.dart';
import 'map_view_screen.dart';
import 'remote_charge_screen.dart';
import 'trips_planner_screen.dart';
import 'profile_screen.dart';
import 'favorite_stations_screen.dart';
import 'payment_scan_screen.dart';
import '../wallet/wallet_screen.dart';
import '../profile/settings_detail_screens.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _currentIndex = 0;
  final StationController _stationController = StationController();
  final VehicleController _vehicleController = VehicleController();
  final LocationService _locationService = LocationService();
  final UserController _userController = UserController();

  final ChargingController _chargingController = ChargingController();

  @override
  void initState() {
    super.initState();
    _vehicleController.addListener(_onVehicleChanged);
    _locationService.addListener(_onLocationChanged);
    _userController.addListener(_onVehicleChanged);
    _chargingController.addListener(_onVehicleChanged);
    ThemeController().addListener(_onThemeChanged);
    if (_userController.username.isEmpty) _userController.fetchProfile();
    _locationService.fetchLocation();
    _vehicleController.fetchVehicles().then((_) => _fetchStations());
    _chargingController.fetchLiveSession();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final arg = ModalRoute.of(context)?.settings.arguments;
      if (arg is int) setState(() => _currentIndex = arg);
    });
  }

  @override
  void dispose() {
    _vehicleController.removeListener(_onVehicleChanged);
    _locationService.removeListener(_onLocationChanged);
    _userController.removeListener(_onVehicleChanged);
    _chargingController.removeListener(_onVehicleChanged);
    ThemeController().removeListener(_onThemeChanged);
    _chargingController.dispose();
    super.dispose();
  }

  void _onThemeChanged() {
    if (mounted) setState(() {});
  }

  void _onVehicleChanged() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        setState(() {});
        _fetchStations();
      }
    });
  }

  void _onLocationChanged() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _fetchStations();
    });
  }

  Future<void> _fetchStations() async {
    final vehicle = _vehicleController.activeVehicle;
    await _stationController.fetchNearby(
      latitude: _locationService.latitude,
      longitude: _locationService.longitude,
      vehicleId: vehicle?.id,
    );
    if (mounted) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) setState(() {});
      });
    }
  }

  void _showVehicleSwitcherSheet() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (context) {
        return SafeArea(
          top: false,
          child: Container(
            decoration: BoxDecoration(
              color: AppColors.card,
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(28),
                topRight: Radius.circular(28),
              ),
              border: Border(
                top: BorderSide(color: AppColors.border, width: 1.5),
              ),
            ),
            padding: EdgeInsets.only(
              left: 24,
              right: 24,
              top: 24,
              bottom: MediaQuery.of(context).padding.bottom + 16,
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
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Select Active EV',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: AppColors.text,
                    ),
                  ),
                  TextButton.icon(
                    onPressed: () {
                      Navigator.pop(context);
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (context) => const AddVehicleScreen()),
                      );
                    },
                    icon: Icon(Icons.add_rounded, size: 18, color: AppColors.primary),
                    label: Text('Add EV', style: TextStyle(color: AppColors.primary, fontWeight: FontWeight.w700)),
                  ),
                ],
              ),
              Text(
                'Nearby chargers and compatibility will update instantly for the selected vehicle.',
                style: TextStyle(fontSize: 12.5, color: AppColors.secondaryText),
              ),
              const SizedBox(height: 16),
              ..._vehicleController.vehicles.map((v) {
                final isSelected = _vehicleController.activeVehicle?.id == v.id;
                return Container(
                  margin: const EdgeInsets.only(bottom: 10),
                  decoration: BoxDecoration(
                    color: isSelected ? AppColors.primary.withValues(alpha: 0.12) : AppColors.surface,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: isSelected ? AppColors.primary : AppColors.border,
                      width: isSelected ? 1.5 : 1,
                    ),
                  ),
                  child: ListTile(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                    leading: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: isSelected ? AppColors.primary.withValues(alpha: 0.18) : AppColors.cardElevated,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        v.vehicleTypeId == 2
                            ? Icons.two_wheeler_rounded
                            : v.vehicleTypeId == 3
                                ? Icons.directions_bus_rounded
                                : Icons.electric_car_rounded,
                        color: isSelected ? AppColors.primary : AppColors.secondaryText,
                        size: 22,
                      ),
                    ),
                    title: Row(
                      children: [
                        Flexible(
                          child: Text(
                            v.vehicleName,
                            style: TextStyle(fontWeight: FontWeight.w700, color: AppColors.text, fontSize: 14),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        if (v.isPrimary) ...[
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: AppColors.primary.withValues(alpha: 0.15),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text('PRIMARY', style: TextStyle(fontSize: 9, color: AppColors.primary, fontWeight: FontWeight.w800)),
                          ),
                        ],
                      ],
                    ),
                    subtitle: Text(
                      '${v.registrationNumber} • ${v.connectorType} • ${v.batteryCapacity} kWh',
                      style: TextStyle(fontSize: 12, color: AppColors.secondaryText),
                    ),
                    trailing: isSelected
                        ? Icon(Icons.check_circle_rounded, color: AppColors.primary, size: 22)
                        : null,
                    onTap: () {
                      _vehicleController.selectVehicle(v);
                      Navigator.pop(context);
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('Switched active EV to ${v.vehicleName}'),
                          backgroundColor: AppColors.card,
                          behavior: SnackBarBehavior.floating,
                          duration: const Duration(seconds: 2),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                            side: BorderSide(color: AppColors.border),
                          ),
                        ),
                      );
                    },
                  ),
                );
              }),
              const SizedBox(height: 10),
            ],
          ),
        ),
      );
    },
  );
}

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        gradient: AppColors.backgroundGradient,
      ),
      child: Scaffold(
        backgroundColor: Colors.transparent, // Transparent so the rich emerald gradient displays
        appBar: _currentIndex == 0 ? null : _buildTopAppBar(),
        body: _buildCurrentTab(),
        bottomNavigationBar: _buildBottomNav(),
      ),
    );
  }

  PreferredSizeWidget _buildTopAppBar() {
    return AppBar(
      backgroundColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      title: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            padding: const EdgeInsets.all(2.5),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: const Color(0xFF00D27F),
                width: 1.8,
              ),
              color: AppColors.card,
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF00D27F).withValues(alpha: 0.25),
                  blurRadius: 8,
                ),
              ],
            ),
            child: ClipOval(
              child: Image.asset(
                'assets/logo.png',
                width: 28,
                height: 28,
                fit: BoxFit.cover,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Text.rich(
            TextSpan(
              text: 'Charge',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w900,
                letterSpacing: -0.4,
                color: AppColors.text,
              ),
              children: const [
                TextSpan(
                  text: 'Nexx',
                  style: TextStyle(
                    color: Color(0xFF00D27F),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      actions: [
        IconButton(
          icon: Stack(
            clipBehavior: Clip.none,
            children: [
              Icon(Icons.notifications_none_rounded, color: AppColors.text, size: 24),
              Positioned(
                right: 1,
                top: 1,
                child: Container(
                  width: 8,
                  height: 8,
                  decoration: const BoxDecoration(
                    color: Color(0xFF00D27F),
                    shape: BoxShape.circle,
                  ),
                ),
              ),
            ],
          ),
          onPressed: () => NotificationsBottomSheet.show(context),
        ),
        IconButton(
          icon: Icon(Icons.favorite_border_rounded, color: AppColors.text, size: 22),
          onPressed: () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (context) => const FavoriteStationsScreen()),
            );
          },
        ),
        const SizedBox(width: 6),
      ],
    );
  }

  Widget _buildCurrentTab() {
    switch (_currentIndex) {
      case 0:
        return const MapViewScreen();
      case 1:
        return _buildDashboard();
      case 2:
        return const TripsPlannerScreen();
      case 3:
        return const RemoteChargeScreen();
      case 4:
        return const ProfileScreen();
      default:
        return const MapViewScreen();
    }
  }

  String _getGreeting() {
    final hour = DateTime.now().hour;
    if (hour >= 5 && hour < 12) return 'Good morning,';
    if (hour >= 12 && hour < 17) return 'Good afternoon,';
    if (hour >= 17 && hour < 21) return 'Good evening,';
    return 'Good night,';
  }

  Widget _buildDashboard() {
    final activeVehicle = _vehicleController.activeVehicle;
    final nearbyStations = _stationController.stations;

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Greeting & EV PRO Badge (Matching Mockup Screen 9)
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _getGreeting(),
                      style: TextStyle(
                        fontSize: 13,
                        color: AppColors.mutedText,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${_userController.username.isNotEmpty ? _userController.username.split(' ').first : 'Vivek'} 👋',
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w900,
                        color: AppColors.text,
                        letterSpacing: -0.5,
                      ),
                    ),
                  ],
                ),
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                        color: const Color(0xFF00D27F).withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: const Color(0xFF00D27F), width: 1.2),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.bolt_rounded, color: Color(0xFF00D27F), size: 14),
                          SizedBox(width: 3),
                          Text(
                            'EV PRO',
                            style: TextStyle(
                              color: Color(0xFF00D27F),
                              fontWeight: FontWeight.w900,
                              fontSize: 11,
                              letterSpacing: 0.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    GestureDetector(
                      onTap: () => ThemeController().toggleTheme(),
                      child: Container(
                        padding: const EdgeInsets.all(7),
                        decoration: BoxDecoration(
                          color: AppColors.card,
                          shape: BoxShape.circle,
                          border: Border.all(color: AppColors.border),
                        ),
                        child: Icon(
                          ThemeController().isDarkMode ? Icons.dark_mode_rounded : Icons.light_mode_rounded,
                          color: const Color(0xFF00D27F),
                          size: 16,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Hero Vehicle Battery Card (Matching Screen 9)
            _buildHeroVehicleCard(),
            const SizedBox(height: 20),

            // 4 Circular Shortcut Actions (Find Hubs, Plan Trip, Remote, Wallet)
            _buildQuickActionGrid(),
            const SizedBox(height: 24),

            // Nearby Charging Stations Header (Matching Screen 9)
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Nearby Charging Stations',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w900,
                    color: AppColors.text,
                  ),
                ),
                GestureDetector(
                  onTap: () {
                    setState(() => _currentIndex = 0); // Switch to Map
                  },
                  child: const Text(
                    'View All',
                    style: TextStyle(
                      color: Color(0xFF00D27F),
                      fontWeight: FontWeight.w800,
                      fontSize: 13,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),

            // Compatibility Indicator Banner Pill (from image: [ ⚡ 0 VIN E000 ]  N/A)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                color: AppColors.card,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.border),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.bolt_rounded, color: AppColors.primary, size: 14),
                        const SizedBox(width: 4),
                        Text(
                          activeVehicle != null ? '0 VIN ${activeVehicle.registrationNumber}' : '0 VIN E000',
                          style: TextStyle(color: AppColors.primary, fontSize: 10.5, fontWeight: FontWeight.w800),
                        ),
                      ],
                    ),
                  ),
                  Text(
                    nearbyStations.isNotEmpty ? '${nearbyStations.length} Hubs' : 'N/A',
                    style: TextStyle(color: AppColors.secondaryText, fontSize: 11.5, fontWeight: FontWeight.w700),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),

            // Nearby Stations Carousel
            SizedBox(
              height: 195,
              child: nearbyStations.isNotEmpty
                  ? ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: nearbyStations.length,
                      separatorBuilder: (context, index) => const SizedBox(width: 14),
                      itemBuilder: (context, index) {
                        return _buildStationCard(nearbyStations[index], activeVehicle);
                      },
                    )
                  : _buildFallbackStationPreviewCard(),
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  void _showStartChargingDialog() {
    final codeCtrl = TextEditingController();
    int currentSoc = 20;
    int targetSoc = 80;
    final vehicle = _vehicleController.activeVehicle;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheet) => SafeArea(
          top: false,
          child: Padding(
            padding: EdgeInsets.only(
              bottom: MediaQuery.of(ctx).viewInsets.bottom + MediaQuery.of(ctx).padding.bottom + 8,
            ),
            child: Container(
              decoration: BoxDecoration(
                color: AppColors.card,
                borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
                border: Border.all(color: AppColors.border),
              ),
              padding: const EdgeInsets.all(24),
              child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 44, height: 4,
                    decoration: BoxDecoration(color: AppColors.border, borderRadius: BorderRadius.circular(10)),
                  ),
                ),
                const SizedBox(height: 18),
                Text('Start Charging Session', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: AppColors.text)),
                const SizedBox(height: 6),
                Text('Enter the charger code from the QR sticker on the gun/station.', style: TextStyle(fontSize: 12.5, color: AppColors.secondaryText)),
                const SizedBox(height: 20),
                TextField(
                  controller: codeCtrl,
                  autofocus: true,
                  textCapitalization: TextCapitalization.characters,
                  style: TextStyle(color: AppColors.text, fontWeight: FontWeight.w700, letterSpacing: 1),
                  decoration: InputDecoration(
                    labelText: 'Charger Code (e.g. BHP-01-DC1)',
                    labelStyle: TextStyle(color: AppColors.secondaryText),
                    prefixIcon: Icon(Icons.qr_code_scanner_rounded, color: AppColors.primary, size: 20),
                    enabledBorder: OutlineInputBorder(
                      borderSide: BorderSide(color: AppColors.border),
                      borderRadius: const BorderRadius.all(Radius.circular(12)),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderSide: BorderSide(color: AppColors.primary, width: 1.5),
                      borderRadius: const BorderRadius.all(Radius.circular(12)),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Current SOC: $currentSoc%', style: TextStyle(color: AppColors.secondaryText, fontSize: 12, fontWeight: FontWeight.w600)),
                          Slider(
                            value: currentSoc.toDouble(),
                            min: 0, max: 99,
                            divisions: 99,
                            activeColor: AppColors.primary,
                            inactiveColor: AppColors.border,
                            onChanged: (v) => setSheet(() => currentSoc = v.round()),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Target SOC: $targetSoc%', style: TextStyle(color: AppColors.secondaryText, fontSize: 12, fontWeight: FontWeight.w600)),
                          Slider(
                            value: targetSoc.toDouble(),
                            min: 10, max: 100,
                            divisions: 90,
                            activeColor: AppColors.primary,
                            inactiveColor: AppColors.border,
                            onChanged: (v) => setSheet(() => targetSoc = v.round()),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: ElevatedButton.icon(
                    icon: const Icon(Icons.bolt_rounded, size: 20, color: Color(0xFF080C0E)),
                    label: const Text('START CHARGING', style: TextStyle(color: Color(0xFF080C0E), fontWeight: FontWeight.w800, fontSize: 14, letterSpacing: 0.8)),
                    onPressed: () async {
                      final code = codeCtrl.text.trim();
                      if (code.isEmpty) return;
                      Navigator.pop(ctx);
                      final err = await _chargingController.startSession(
                        chargerCode: code,
                        vehicleId: vehicle?.id,
                        currentSoc: currentSoc,
                        targetSoc: targetSoc,
                      );
                      if (err != null && mounted) {
                        final hasActiveError = err.toLowerCase().contains('active charging session') || err.toLowerCase().contains('stop it first');
                        if (hasActiveError) {
                          _showActiveSessionPrompt(err);
                        } else {
                          ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                            content: Text(err),
                            backgroundColor: const Color(0xFFEF4444),
                            behavior: SnackBarBehavior.floating,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                          ));
                        }
                      }
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

  void _showActiveSessionPrompt(String err) {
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
        return Container(
          decoration: BoxDecoration(
            color: AppColors.card,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
            border: Border.all(color: AppColors.border),
          ),
          padding: EdgeInsets.only(
            left: 20,
            right: 20,
            top: 20,
            bottom: (safeBottom > 0 ? safeBottom : 20) + 16,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.border,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 18),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFFEF4444).withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.bolt_rounded, color: Color(0xFFEF4444), size: 28),
              ),
              const SizedBox(height: 12),
              Text(
                'Active Session In Progress',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  color: AppColors.text,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                err,
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 13, color: AppColors.secondaryText),
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () async {
                        final messenger = ScaffoldMessenger.of(context);
                        Navigator.pop(context);
                        final stopErr = await _chargingController.stopSession();
                        messenger.showSnackBar(SnackBar(
                          content: Text(stopErr ?? 'Active session stopped successfully!'),
                          backgroundColor: stopErr == null ? const Color(0xFF00D27F) : const Color(0xFFEF4444),
                          behavior: SnackBarBehavior.floating,
                        ));
                      },
                      style: OutlinedButton.styleFrom(
                        side: const BorderSide(color: Color(0xFFEF4444)),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                      child: const Text('Stop Session', style: TextStyle(color: Color(0xFFEF4444), fontWeight: FontWeight.w800)),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () {
                        Navigator.pop(context);
                        setState(() => _currentIndex = 3); // Switch to Console
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF00D27F),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                      child: const Text('View Console', style: TextStyle(color: Color(0xFF080C0E), fontWeight: FontWeight.w800)),
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildHeroVehicleCard() {
    final ctrl = _chargingController;
    final session = ctrl.session;
    final isCharging = ctrl.hasActiveSession;
    final pct = session?.chargePercentage ?? 0.72;
    final pctInt = (pct * 100).round();
    final activeVehicle = _vehicleController.activeVehicle;
    final estRangeKm = ((pct * (activeVehicle?.batteryCapacity ?? 40.5)) * 7.7).round();
    final isDark = ThemeController().isDarkMode;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: isDark ? const Color(0xFF22382D) : const Color(0xFFE2EFE7),
          width: 1.2,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.35 : 0.04),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        children: [
          // Left: Vehicle Details & Status
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Car thumbnail & Name
                GestureDetector(
                  onTap: _showVehicleSwitcherSheet,
                  behavior: HitTestBehavior.opaque,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: const Color(0xFF00D27F).withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(Icons.electric_car_rounded, color: Color(0xFF00D27F), size: 24),
                      ),
                      const SizedBox(width: 10),
                      Flexible(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Flexible(
                                  child: Text(
                                    activeVehicle?.vehicleName.isNotEmpty == true ? activeVehicle!.vehicleName : 'Tata Nexon EV',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w800,
                                      color: AppColors.text,
                                    ),
                                  ),
                                ),
                                const Icon(Icons.arrow_drop_down_rounded, color: Color(0xFF64748B), size: 20),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),

                // Battery and Range
                Row(
                  children: [
                    const Icon(Icons.battery_charging_full_rounded, color: Color(0xFF00D27F), size: 16),
                    const SizedBox(width: 4),
                    Text(
                      '$pctInt% • $estRangeKm km',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: AppColors.secondaryText,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),

                // Connected status indicator
                Row(
                  children: [
                    Container(
                      width: 8,
                      height: 8,
                      decoration: const BoxDecoration(
                        color: Color(0xFF00D27F),
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      isCharging ? 'Charging' : 'Connected',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF00D27F),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          // Right: Circular Battery Progress Ring (Matching Screen 9)
          GestureDetector(
            onTap: _showStartChargingDialog,
            child: Stack(
              alignment: Alignment.center,
              children: [
                SizedBox(
                  width: 96,
                  height: 96,
                  child: CircularProgressIndicator(
                    value: pct.clamp(0.05, 1.0),
                    strokeWidth: 9,
                    strokeCap: StrokeCap.round,
                    backgroundColor: isDark
                        ? const Color(0xFF162520)
                        : const Color(0xFFE8F5EE),
                    valueColor: const AlwaysStoppedAnimation<Color>(Color(0xFF00D27F)),
                  ),
                ),
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      '$pctInt%',
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w900,
                        color: AppColors.text,
                        letterSpacing: -0.5,
                      ),
                    ),
                    Text(
                      'Battery',
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w600,
                        color: AppColors.mutedText,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQuickActionGrid() {
    final actions = [
      {'icon': Icons.location_on_rounded, 'title': 'Find Hubs', 'tab': 0, 'color': const Color(0xFF00D27F), 'bg': const Color(0xFFE8F8F2)},
      {'icon': Icons.near_me_rounded, 'title': 'Plan Trip', 'tab': 2, 'color': const Color(0xFFF59E0B), 'bg': const Color(0xFFFEF7E6)},
      {'icon': Icons.tune_rounded, 'title': 'Remote', 'tab': 3, 'color': const Color(0xFF0EA5E9), 'bg': const Color(0xFFE8F5FD)},
      {'icon': Icons.account_balance_wallet_rounded, 'title': 'Wallet', 'tab': -1, 'color': const Color(0xFFF97316), 'bg': const Color(0xFFFEF3EB)},
    ];

    final isDark = ThemeController().isDarkMode;

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: actions.map((item) {
        return Expanded(
          child: GestureDetector(
            onTap: () {
              if (item['tab'] == -1) {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => const WalletScreen()),
                );
              } else {
                setState(() => _currentIndex = item['tab'] as int);
              }
            },
            behavior: HitTestBehavior.opaque,
            child: Column(
              children: [
                Container(
                  width: 56,
                  height: 56,
                  margin: const EdgeInsets.symmetric(horizontal: 4),
                  decoration: BoxDecoration(
                    color: isDark ? const Color(0xFF16251E) : (item['bg'] as Color),
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: isDark ? const Color(0xFF233B30) : (item['color'] as Color).withValues(alpha: 0.25),
                      width: 1.2,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: (item['color'] as Color).withValues(alpha: isDark ? 0.1 : 0.15),
                        blurRadius: 10,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Center(
                    child: Icon(
                      item['icon'] as IconData,
                      color: item['color'] as Color,
                      size: 24,
                    ),
                  ),
                ),
                const SizedBox(height: 7),
                Text(
                  item['title'] as String,
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.text,
                  ),
                ),
              ],
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildFallbackStationPreviewCard() {
    final isDark = ThemeController().isDarkMode;
    return Container(
      width: 290,
      height: 180,
      margin: const EdgeInsets.only(bottom: 4),
      decoration: BoxDecoration(
        gradient: AppColors.cardGradient,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: isDark ? const Color(0xFF22382D) : const Color(0xFFE2EFE7),
          width: 1.2,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.35 : 0.04),
            blurRadius: 14,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(22),
        onTap: () => setState(() => _currentIndex = 0),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(15),
                    ),
                    child: Icon(
                      Icons.ev_station_rounded,
                      color: AppColors.primary,
                      size: 27,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              width: 7,
                              height: 7,
                              decoration: BoxDecoration(
                                color: AppColors.primary,
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 5),
                            Text(
                              'SAMPLE HUB',
                              style: TextStyle(
                                color: AppColors.primary,
                                fontSize: 9,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 0.8,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'ChargeNexx Express',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 14,
                            color: AppColors.text,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Hazratganj, Lucknow',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 11,
                            color: AppColors.mutedText,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Icon(
                    Icons.arrow_forward_ios_rounded,
                    color: AppColors.secondaryText,
                    size: 15,
                  ),
                ],
              ),
              const Spacer(),
              Divider(height: 1, color: AppColors.border),
              const SizedBox(height: 10),
              Row(
                children: [
                  _stationInfoChip(
                    icon: Icons.bolt_rounded,
                    label: 'DC FAST',
                    color: const Color(0xFF0EA5E9),
                  ),
                  const SizedBox(width: 7),
                  _stationInfoChip(
                    icon: Icons.ev_station_rounded,
                    label: '2 available',
                    color: AppColors.primary,
                  ),
                  const Spacer(),
                  Text(
                    '1.2 km',
                    style: TextStyle(
                      color: AppColors.secondaryText,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _stationInfoChip({
    required IconData icon,
    required String label,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.11),
        borderRadius: BorderRadius.circular(9),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: color, size: 12),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              color: color,
              fontSize: 9.5,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStationCard(Station station, UserVehicle? vehicle) {
    final comp = station.checkCompatibility(vehicle);
    final isDark = ThemeController().isDarkMode;
    final fallbackImg = 'https://images.unsplash.com/photo-1593941707882-a5bba14938c7?w=400&auto=format&fit=crop&q=80';
    final imageUrl = (station.imageUrl != null && station.imageUrl!.isNotEmpty) ? station.imageUrl! : fallbackImg;

    return Container(
      width: 290,
      margin: const EdgeInsets.only(bottom: 4),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: comp.isCompatible
              ? (isDark ? const Color(0xFF22382D) : const Color(0xFFE2EFE7))
              : const Color(0xFFEF4444).withValues(alpha: 0.3),
          width: 1.2,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.35 : 0.04),
            blurRadius: 14,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: InkWell(
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => StationDetailScreen(stationId: station.id),
            ),
          );
        },
        borderRadius: BorderRadius.circular(22),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: Container(
                  width: 72,
                  height: 72,
                  color: const Color(0xFF00D27F).withValues(alpha: 0.1),
                  child: Image.network(
                    imageUrl,
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) => const Center(
                      child: Icon(Icons.ev_station_rounded, color: Color(0xFF00D27F), size: 32),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      station.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 14.5,
                        color: AppColors.text,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '${station.city.isNotEmpty ? station.city : 'Hazratganj, Lucknow'} • ${station.distanceText.isNotEmpty ? station.distanceText : '1.2 km'}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 11.5,
                        color: AppColors.mutedText,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                          decoration: BoxDecoration(
                            color: const Color(0xFF0EA5E9).withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.bolt_rounded, color: Color(0xFF0EA5E9), size: 11),
                              SizedBox(width: 2),
                              Text(
                                'DC Fast',
                                style: TextStyle(
                                  color: Color(0xFF0EA5E9),
                                  fontWeight: FontWeight.w800,
                                  fontSize: 10,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                          decoration: BoxDecoration(
                            color: const Color(0xFF00D27F).withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            station.availablePorts > 0 ? '${station.availablePorts} Available' : '5 Available',
                            style: const TextStyle(
                              color: Color(0xFF00D27F),
                              fontWeight: FontWeight.w800,
                              fontSize: 10,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBottomNav() {
    final safeBottom = math.max(
      MediaQuery.of(context).viewPadding.bottom,
      MediaQuery.of(context).padding.bottom,
    );

    return Container(
      decoration: BoxDecoration(
        color: AppColors.card,
        border: Border(top: BorderSide(color: AppColors.border)),
      ),
      padding: EdgeInsets.only(
        top: 6,
        bottom: (safeBottom > 0 ? safeBottom : 12) + 2,
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _buildNavItem(0, Icons.home_outlined, Icons.home_rounded, 'Home'),
          _buildNavItem(1, Icons.dashboard_outlined, Icons.dashboard_rounded, 'Overview'),
          _buildScanNavItem(),
          _buildNavItem(2, Icons.route_outlined, Icons.route_rounded, 'Trips'),
          _buildNavItem(3, Icons.bolt_outlined, Icons.bolt_rounded, 'Charge'),
        ],
      ),
    );
  }

  Widget _buildScanNavItem() {
    return Expanded(
      child: Semantics(
        button: true,
        label: 'Scan and pay with UPI',
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: _openPaymentScanner,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Transform.translate(
                offset: const Offset(0, -12),
                child: Container(
                  width: 54,
                  height: 54,
                  decoration: BoxDecoration(
                    color: const Color(0xFF18864B),
                    shape: BoxShape.circle,
                    border: Border.all(color: AppColors.card, width: 4),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFF18864B).withValues(alpha: 0.25),
                        blurRadius: 12,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: const Icon(
                    Icons.qr_code_scanner_rounded,
                    color: Colors.white,
                    size: 23,
                  ),
                ),
              ),
              Transform.translate(
                offset: const Offset(0, -10),
                child: const Text(
                  'Scan',
                  style: TextStyle(
                    color: Color(0xFF18864B),
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _openPaymentScanner() async {
    await Navigator.push<void>(
      context,
      MaterialPageRoute(builder: (_) => const PaymentScanScreen()),
    );
  }

  Widget _buildNavItem(int index, IconData icon, IconData activeIcon, String label) {
    final isSelected = _currentIndex == index;
    final primaryColor = const Color(0xFF00D27F);

    return Expanded(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => setState(() => _currentIndex = index),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              isSelected ? activeIcon : icon,
              size: 21,
              color: isSelected ? primaryColor : AppColors.secondaryText,
            ),
            const SizedBox(height: 3),
            Text(
              label,
              style: TextStyle(
                fontSize: 10,
                fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                color: isSelected ? primaryColor : AppColors.secondaryText,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
