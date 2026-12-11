import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import '../../core/theme/app_theme.dart';
import '../../controllers/station_controller.dart';
import '../../controllers/vehicle_controller.dart';
import '../../services/location_service.dart';
import '../../models/station_model.dart';
import '../../models/charger_model.dart';
import 'notifications_bottom_sheet.dart';
import 'favorite_stations_screen.dart';
import 'profile_screen.dart';
import 'station_detail_screen.dart';

class MapViewScreen extends StatefulWidget {
  const MapViewScreen({super.key});

  @override
  State<MapViewScreen> createState() => _MapViewScreenState();
}

class _MapViewScreenState extends State<MapViewScreen> {
  final StationController _stationController = StationController();
  final VehicleController _vehicleController = VehicleController();
  final LocationService _locationService = LocationService();
  final DraggableScrollableController _stationSheetController =
      DraggableScrollableController();

  GoogleMapController? _mapController;
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  int _selectedFilterIndex = 0;
  double _selectedRadius = 50.0;

  LatLng get _currentLocation =>
      LatLng(_locationService.latitude, _locationService.longitude);

  Station? _selectedStation;
  final Set<Marker> _markers = {};
  final Set<Circle> _circles = {};

  static const String _darkMapStyle = '''
  [
    {"elementType": "geometry", "stylers": [{"color": "#071915"}]},
    {"elementType": "labels.icon", "stylers": [{"visibility": "off"}]},
    {"elementType": "labels.text.fill", "stylers": [{"color": "#88B3A8"}]},
    {"elementType": "labels.text.stroke", "stylers": [{"color": "#071915"}]},
    {"featureType": "administrative", "elementType": "geometry", "stylers": [{"color": "#16392F"}]},
    {"featureType": "administrative.country", "elementType": "geometry.stroke", "stylers": [{"color": "#1D4539"}]},
    {"featureType": "administrative.land_parcel", "stylers": [{"visibility": "off"}]},
    {"featureType": "administrative.locality", "elementType": "labels.text.fill", "stylers": [{"color": "#B4DDD4"}]},
    {"featureType": "poi", "elementType": "labels.text.fill", "stylers": [{"color": "#76A99A"}]},
    {"featureType": "poi.park", "elementType": "geometry", "stylers": [{"color": "#0B261F"}]},
    {"featureType": "poi.park", "elementType": "labels.text.fill", "stylers": [{"color": "#00D27F"}]},
    {"featureType": "road", "elementType": "geometry", "stylers": [{"color": "#0E2A22"}]},
    {"featureType": "road", "elementType": "labels.text.fill", "stylers": [{"color": "#A0C5BC"}]},
    {"featureType": "road", "elementType": "geometry.stroke", "stylers": [{"color": "#153E32"}]},
    {"featureType": "road.highway", "elementType": "geometry", "stylers": [{"color": "#12392E"}]},
    {"featureType": "road.highway", "elementType": "geometry.stroke", "stylers": [{"color": "#00D27F"}, {"weight": 0.8}]},
    {"featureType": "road.highway", "elementType": "labels.text.fill", "stylers": [{"color": "#00D27F"}]},
    {"featureType": "transit", "elementType": "geometry", "stylers": [{"color": "#0F3227"}]},
    {"featureType": "water", "elementType": "geometry", "stylers": [{"color": "#04100D"}]},
    {"featureType": "water", "elementType": "labels.text.fill", "stylers": [{"color": "#4A7C70"}]}
  ]
  ''';

  @override
  void initState() {
    super.initState();
    _updateMarkersAndCircles();
    _vehicleController.addListener(_onVehicleChanged);
    _stationController.addListener(_onStationsChanged);
    _locationService.addListener(_onLocationChanged);
    ThemeController().addListener(_onThemeChanged);
    _locationService.fetchLocation();
    _fetchStations();
  }

  @override
  void dispose() {
    _vehicleController.removeListener(_onVehicleChanged);
    _stationController.removeListener(_onStationsChanged);
    _locationService.removeListener(_onLocationChanged);
    ThemeController().removeListener(_onThemeChanged);
    _searchController.dispose();
    _stationSheetController.dispose();
    _mapController?.dispose();
    super.dispose();
  }

  void _onThemeChanged() {
    if (mounted) {
      setState(() {});
    }
  }

  void _onVehicleChanged() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _fetchStations();
    });
  }

  void _onStationsChanged() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _updateMarkersAndCircles();
        setState(() {});
      }
    });
  }

  void _onLocationChanged() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _updateMarkersAndCircles();
        _mapController?.animateCamera(
          CameraUpdate.newLatLngZoom(_currentLocation, 13.0),
        );
        _fetchStations();
        setState(() {});
      }
    });
  }

  Future<void> _fetchStations() async {
    final vehicle = _vehicleController.activeVehicle;
    await _stationController.fetchNearby(
      latitude: _currentLocation.latitude,
      longitude: _currentLocation.longitude,
      radius: _selectedRadius,
      vehicleId: vehicle?.id,
    );
  }

  List<Station> get _stationsForDisplay {
    final stations = List<Station>.from(_stationController.stations);
    if (stations.length >= 4) return stations.take(6).toList();

    const names = [
      'Central Hub',
      'City Square',
      'Metro Point',
      'Riverside Plaza',
      'Market Lane',
      'Express Hub',
    ];
    const offsets = <List<double>>[
      [0.012, 0.010],
      [-0.014, 0.006],
      [0.005, -0.018],
      [-0.021, -0.012],
      [0.026, -0.004],
      [0.018, -0.023],
    ];

    for (var i = 0; stations.length < 6; i++) {
      final demoIndex = i % names.length;
      final isDcFast = demoIndex.isEven;
      final distance = 1.2 + demoIndex * 0.8;
      stations.add(
        Station(
          id: 'demo_station_${demoIndex + 1}',
          name: 'Demo · ChargeNexx ${names[demoIndex]}',
          stationCode: 'DEMO-${demoIndex + 1}',
          operatorName: 'ChargeNexx Demo',
          address: 'Sample nearby location',
          latitude: _currentLocation.latitude + offsets[demoIndex][0],
          longitude: _currentLocation.longitude + offsets[demoIndex][1],
          stationType: 'Demo charging station',
          chargers: [
            Charger(
              id: 'demo_charger_${demoIndex + 1}',
              chargerName: isDcFast ? 'DC Fast Charger' : 'AC Charger',
              chargerCode: 'DEMO-C${demoIndex + 1}',
              chargingType: isDcFast ? 'DC Fast Charging' : 'AC Charging',
              connectorType: isDcFast ? 'CCS2' : 'Type 2',
              powerKw: isDcFast ? 60 : 22,
              totalPorts: 4,
              availablePorts: 2,
              pricePerKwh: 18,
            ),
          ],
          distanceKm: distance,
          distanceText: '${distance.toStringAsFixed(1)} km',
          durationText: 'Nearby',
          availability: '2/4 Available',
          price: '₹18/kWh',
          availabilityColor: const Color(0xFF18864B),
          description:
              'Sample station shown until live nearby station data is available.',
          totalPorts: 4,
          availablePorts: 2,
        ),
      );
    }
    return stations;
  }

  List<Station> get _matchingStations {
    var stations = _stationsForDisplay;
    final query = _searchQuery.trim().toLowerCase();
    if (query.isNotEmpty) {
      stations = stations.where((station) {
        return station.name.toLowerCase().contains(query) ||
            station.address.toLowerCase().contains(query) ||
            station.operatorName.toLowerCase().contains(query) ||
            station.chargers.any(
              (charger) => charger.connectorType.toLowerCase().contains(query),
            );
      }).toList();
    }
    if (_selectedFilterIndex == 1) {
      stations = stations
          .where(
            (station) => station.chargers.any((charger) => charger.isDcFast),
          )
          .toList();
    } else if (_selectedFilterIndex == 2) {
      stations = stations
          .where(
            (station) => station.chargers.any((charger) => !charger.isDcFast),
          )
          .toList();
    } else if (_selectedFilterIndex == 3) {
      stations = stations
          .where((station) => station.availablePorts > 0)
          .toList();
    }
    return stations;
  }

  void _updateMarkersAndCircles() {
    final activeVehicle = _vehicleController.activeVehicle;
    final stations = _matchingStations;

    _markers.clear();
    _circles.clear();

    _circles.add(
      Circle(
        circleId: const CircleId('search_radius'),
        center: _currentLocation,
        radius: _selectedRadius * 1000,
        fillColor: const Color(0xFF00D27F).withValues(alpha: 0.05),
        strokeColor: const Color(0xFF00D27F).withValues(alpha: 0.35),
        strokeWidth: 1,
      ),
    );

    _markers.add(
      Marker(
        markerId: const MarkerId('user_location'),
        position: _currentLocation,
        icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueCyan),
        infoWindow: const InfoWindow(title: 'Your Current Location'),
      ),
    );

    for (final station in stations) {
      final comp = station.checkCompatibility(activeVehicle);
      final hue = comp.isCompatible
          ? (station.availablePorts > 0
                ? BitmapDescriptor.hueGreen
                : BitmapDescriptor.hueOrange)
          : BitmapDescriptor.hueRose;

      _markers.add(
        Marker(
          markerId: MarkerId('station_${station.id}'),
          position: LatLng(station.latitude, station.longitude),
          icon: BitmapDescriptor.defaultMarkerWithHue(hue),
          infoWindow: InfoWindow(
            title: station.name,
            snippet: '${station.distanceText} • ${comp.statusText}',
          ),
          onTap: () {
            setState(() => _selectedStation = station);
            _mapController?.animateCamera(
              CameraUpdate.newLatLngZoom(
                LatLng(station.latitude, station.longitude),
                14.5,
              ),
            );
          },
        ),
      );
    }

    if (_selectedStation == null && stations.isNotEmpty) {
      _selectedStation = stations.first;
    }
  }

  void _showRadiusDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.card,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: AppColors.border),
        ),
        title: Text(
          'Search Radius',
          style: TextStyle(
            color: AppColors.text,
            fontWeight: FontWeight.w800,
            fontSize: 16,
          ),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [10.0, 25.0, 50.0, 100.0].map((r) {
            final isSel = _selectedRadius == r;
            return ListTile(
              title: Text(
                '${r.toInt()} Kilometers',
                style: TextStyle(
                  color: isSel ? AppColors.primary : AppColors.secondaryText,
                  fontWeight: isSel ? FontWeight.w800 : FontWeight.w500,
                ),
              ),
              trailing: isSel
                  ? Icon(Icons.check_circle_rounded, color: AppColors.primary)
                  : null,
              onTap: () {
                setState(() => _selectedRadius = r);
                Navigator.pop(context);
                _fetchStations();
              },
            );
          }).toList(),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = ThemeController().isDarkMode;
    final mapActionsBottom = MediaQuery.sizeOf(context).height * 0.32;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle(
        statusBarColor: AppColors.background,
        statusBarIconBrightness: isDark ? Brightness.light : Brightness.dark,
        statusBarBrightness: isDark ? Brightness.dark : Brightness.light,
      ),
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: Container(
          decoration: BoxDecoration(gradient: AppColors.backgroundGradient),
          child: Stack(
            children: [
              // Base canvas so tiles never flash wrong color
              Positioned.fill(child: Container(color: AppColors.background)),
              Positioned.fill(
                child: SafeArea(
                  bottom: false,
                  child: GoogleMap(
                    initialCameraPosition: CameraPosition(
                      target: _currentLocation,
                      zoom: 13.0,
                    ),
                    mapType: MapType.normal,
                    style: ThemeController().isDarkMode ? _darkMapStyle : null,
                    markers: _markers,
                    circles: _circles,
                    myLocationEnabled: true,
                    myLocationButtonEnabled: false,
                    zoomControlsEnabled: false,
                    compassEnabled: true,
                    mapToolbarEnabled: false,
                    onMapCreated: (controller) {
                      _mapController = controller;
                      _updateMarkersAndCircles();
                      controller.animateCamera(
                        CameraUpdate.newLatLngZoom(_currentLocation, 13.0),
                      );
                    },
                  ),
                ),
              ),

              // Compact map header inspired by the reference app.
              SafeArea(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Container(
                              height: 48,
                              decoration: BoxDecoration(
                                color: AppColors.card,
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(color: AppColors.border),
                              ),
                              child: Row(
                                children: [
                                  const SizedBox(width: 14),
                                  Icon(
                                    Icons.search_rounded,
                                    color: AppColors.secondaryText,
                                    size: 20,
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: TextField(
                                      controller: _searchController,
                                      style: TextStyle(
                                        color: AppColors.text,
                                        fontSize: 13,
                                      ),
                                      cursorColor: AppColors.primary,
                                      onChanged: (value) {
                                        setState(() => _searchQuery = value);
                                        _updateMarkersAndCircles();
                                      },
                                      decoration: InputDecoration(
                                        hintText: 'Search location',
                                        hintStyle: TextStyle(
                                          color: AppColors.secondaryText,
                                          fontSize: 13,
                                        ),
                                        border: InputBorder.none,
                                        contentPadding: EdgeInsets.zero,
                                        isDense: true,
                                      ),
                                    ),
                                  ),
                                  IconButton(
                                    tooltip: 'Filters',
                                    onPressed: _showFilterSheet,
                                    icon: Icon(
                                      Icons.tune_rounded,
                                      color: AppColors.text,
                                      size: 19,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          _headerAction(
                            icon: Icons.notifications_none_rounded,
                            onTap: () => NotificationsBottomSheet.show(context),
                          ),
                          const SizedBox(width: 8),
                          GestureDetector(
                            onTap: () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => const ProfileScreen(),
                              ),
                            ),
                            child: CircleAvatar(
                              radius: 23,
                              backgroundColor: const Color(0xFF18864B),
                              child: const Icon(
                                Icons.person_rounded,
                                color: Colors.white,
                                size: 22,
                              ),
                            ),
                          ),
                        ],
                      ),

                      // Search suggestions stay hidden until the user starts typing.
                      if (_searchQuery.trim().isNotEmpty) ...[
                        const SizedBox(height: 6),
                        Container(
                          constraints: const BoxConstraints(maxHeight: 200),
                          decoration: BoxDecoration(
                            color: AppColors.card,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: AppColors.border),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(
                                  alpha: ThemeController().isDarkMode
                                      ? 0.5
                                      : 0.1,
                                ),
                                blurRadius: 12,
                              ),
                            ],
                          ),
                          child: Builder(
                            builder: (context) {
                              final matches = _matchingStations
                                  .take(4)
                                  .toList();

                              if (matches.isEmpty) {
                                return Padding(
                                  padding: const EdgeInsets.all(16.0),
                                  child: Row(
                                    children: [
                                      Icon(
                                        Icons.info_outline_rounded,
                                        color: AppColors.primary,
                                        size: 16,
                                      ),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: Text(
                                          'No matching hubs found for this search',
                                          style: TextStyle(
                                            color: AppColors.secondaryText,
                                            fontSize: 12.5,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                );
                              }

                              return ListView.separated(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 4,
                                ),
                                shrinkWrap: true,
                                itemCount: matches.length,
                                separatorBuilder: (_, _) =>
                                    Divider(color: AppColors.border, height: 1),
                                itemBuilder: (context, i) {
                                  final st = matches[i];
                                  return ListTile(
                                    dense: true,
                                    visualDensity: VisualDensity.compact,
                                    leading: Container(
                                      padding: const EdgeInsets.all(6),
                                      decoration: BoxDecoration(
                                        color: AppColors.primary.withValues(
                                          alpha: 0.15,
                                        ),
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: Icon(
                                        Icons.ev_station_rounded,
                                        color: AppColors.primary,
                                        size: 18,
                                      ),
                                    ),
                                    title: Text(
                                      st.name,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        color: AppColors.text,
                                        fontWeight: FontWeight.w700,
                                        fontSize: 13,
                                      ),
                                    ),
                                    subtitle: Text(
                                      '${st.address} • ${st.distanceText}',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        color: AppColors.secondaryText,
                                        fontSize: 11.5,
                                      ),
                                    ),
                                    trailing: Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 7,
                                        vertical: 3,
                                      ),
                                      decoration: BoxDecoration(
                                        color: AppColors.primary.withValues(
                                          alpha: 0.15,
                                        ),
                                        borderRadius: BorderRadius.circular(6),
                                      ),
                                      child: Text(
                                        '${st.availablePorts}/${st.totalPorts} free',
                                        style: TextStyle(
                                          color: AppColors.primary,
                                          fontWeight: FontWeight.w800,
                                          fontSize: 11,
                                        ),
                                      ),
                                    ),
                                    onTap: () {
                                      FocusScope.of(context).unfocus();
                                      setState(() {
                                        _selectedStation = st;
                                        _searchController.text = st.name;
                                        _searchQuery = st.name;
                                      });
                                      _mapController?.animateCamera(
                                        CameraUpdate.newLatLngZoom(
                                          LatLng(st.latitude, st.longitude),
                                          15.0,
                                        ),
                                      );
                                      _updateMarkersAndCircles();
                                    },
                                  );
                                },
                              );
                            },
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),

              Positioned(
                right: 16,
                bottom: mapActionsBottom + 52,
                child: _mapActionButton(
                  icon: Icons.my_location_rounded,
                  onTap: () async {
                    await _locationService.fetchLocation();
                    _updateMarkersAndCircles();
                    _mapController?.animateCamera(
                      CameraUpdate.newLatLngZoom(_currentLocation, 14.0),
                    );
                    _fetchStations();
                  },
                ),
              ),
              Positioned(
                right: 16,
                bottom: mapActionsBottom,
                child: _mapActionButton(
                  icon: Icons.star_outline_rounded,
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const FavoriteStationsScreen(),
                    ),
                  ),
                ),
              ),
              DraggableScrollableSheet(
                controller: _stationSheetController,
                initialChildSize: 0.34,
                minChildSize: 0.30,
                maxChildSize: 0.82,
                snap: true,
                snapSizes: const [0.34, 0.82],
                builder: (context, scrollController) =>
                    _buildStationListSheet(scrollController: scrollController),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _headerAction({required IconData icon, required VoidCallback onTap}) {
    return Material(
      color: AppColors.card,
      shape: CircleBorder(side: BorderSide(color: AppColors.border)),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: SizedBox(
          width: 46,
          height: 46,
          child: Icon(icon, color: AppColors.text, size: 21),
        ),
      ),
    );
  }

  Widget _mapActionButton({
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return Material(
      color: AppColors.card,
      elevation: 1,
      shape: CircleBorder(side: BorderSide(color: AppColors.border)),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: SizedBox(
          width: 46,
          height: 46,
          child: Icon(icon, color: AppColors.primary, size: 21),
        ),
      ),
    );
  }

  void _showFilterSheet() {
    const filters = [
      ('All stations', Icons.map_outlined),
      ('DC fast', Icons.bolt_outlined),
      ('AC charging', Icons.power_outlined),
      ('Available now', Icons.check_circle_outline_rounded),
    ];
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
        decoration: BoxDecoration(
          color: AppColors.card,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 34,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.border,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ),
            const SizedBox(height: 18),
            Text(
              'Filter stations',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: AppColors.text,
              ),
            ),
            const SizedBox(height: 8),
            for (var i = 0; i < filters.length; i++)
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Icon(
                  filters[i].$2,
                  color: i == _selectedFilterIndex
                      ? AppColors.primary
                      : AppColors.secondaryText,
                ),
                title: Text(
                  filters[i].$1,
                  style: TextStyle(
                    color: AppColors.text,
                    fontWeight: i == _selectedFilterIndex
                        ? FontWeight.w700
                        : FontWeight.w500,
                  ),
                ),
                trailing: i == _selectedFilterIndex
                    ? Icon(Icons.check_rounded, color: AppColors.primary)
                    : null,
                onTap: () {
                  setState(() => _selectedFilterIndex = i);
                  _updateMarkersAndCircles();
                  Navigator.pop(context);
                },
              ),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Icon(
                Icons.radar_rounded,
                color: AppColors.secondaryText,
              ),
              title: Text(
                'Search radius',
                style: TextStyle(color: AppColors.text),
              ),
              subtitle: Text(
                '${_selectedRadius.toInt()} km',
                style: TextStyle(color: AppColors.secondaryText),
              ),
              trailing: Icon(
                Icons.chevron_right_rounded,
                color: AppColors.secondaryText,
              ),
              onTap: _showRadiusDialog,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStationListSheet({required ScrollController scrollController}) {
    final stations = _matchingStations;
    final sampleCount = stations
        .where((station) => station.id.startsWith('demo_station_'))
        .length;
    final liveCount = stations.length - sampleCount;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 4),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        border: Border(top: BorderSide(color: AppColors.border)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.08),
            blurRadius: 14,
            offset: const Offset(0, -3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () {
              if (!_stationSheetController.isAttached) return;
              final target = _stationSheetController.size < 0.6 ? 0.82 : 0.34;
              _stationSheetController.animateTo(
                target,
                duration: const Duration(milliseconds: 280),
                curve: Curves.easeOutCubic,
              );
            },
            onVerticalDragUpdate: (details) {
              if (!_stationSheetController.isAttached) return;
              final nextSize =
                  (_stationSheetController.size -
                          details.delta.dy / MediaQuery.sizeOf(context).height)
                      .clamp(0.30, 0.82)
                      .toDouble();
              _stationSheetController.jumpTo(nextSize);
            },
            child: Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Center(
                child: Container(
                  width: 38,
                  height: 5,
                  decoration: BoxDecoration(
                    color: AppColors.border,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
            ),
          ),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Stations',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: AppColors.text,
                      ),
                    ),
                    Text(
                      sampleCount > 0
                          ? '$liveCount live · $sampleCount sample locations'
                          : '${stations.length} stations found',
                      style: TextStyle(
                        fontSize: 12,
                        color: AppColors.secondaryText,
                      ),
                    ),
                  ],
                ),
              ),
              TextButton(
                onPressed: stations.isEmpty ? null : _showAllStations,
                child: const Text(
                  'See all',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
          const SizedBox(height: 2),
          Expanded(
            child: stations.isEmpty
                ? ListView(
                    controller: scrollController,
                    children: [
                      SizedBox(
                        height: 52,
                        child: Center(
                          child: Text(
                            _stationController.isLoading
                                ? 'Finding nearby chargers…'
                                : 'No chargers found nearby',
                            style: TextStyle(
                              fontSize: 13,
                              color: AppColors.secondaryText,
                            ),
                          ),
                        ),
                      ),
                    ],
                  )
                : ListView.separated(
                    controller: scrollController,
                    padding: EdgeInsets.zero,
                    itemCount: stations.length,
                    separatorBuilder: (_, _) =>
                        Divider(height: 1, color: AppColors.border),
                    itemBuilder: (context, index) =>
                        _stationListTile(stations[index]),
                  ),
          ),
        ],
      ),
    );
  }

  void _showAllStations() {
    final stations = _matchingStations;
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => SafeArea(
        top: false,
        child: Container(
          height: MediaQuery.of(context).size.height * 0.78,
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          decoration: BoxDecoration(
            color: AppColors.card,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: Column(
            children: [
              Center(
                child: Container(
                  width: 34,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.border,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'Nearby stations',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    color: AppColors.text,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Expanded(
                child: ListView.separated(
                  itemCount: stations.length,
                  separatorBuilder: (_, _) =>
                      Divider(height: 1, color: AppColors.border),
                  itemBuilder: (context, index) =>
                      _stationListTile(stations[index], closeSheetOnTap: true),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _stationListTile(Station station, {bool closeSheetOnTap = false}) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(vertical: 3),
      leading: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: SizedBox(
          width: 58,
          height: 58,
          child: station.imageUrl == null
              ? Container(
                  color: AppColors.surface,
                  child: Icon(
                    Icons.ev_station_rounded,
                    color: AppColors.primary,
                  ),
                )
              : Image.network(
                  station.imageUrl!,
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) => Container(
                    color: AppColors.surface,
                    child: Icon(
                      Icons.ev_station_rounded,
                      color: AppColors.primary,
                    ),
                  ),
                ),
        ),
      ),
      title: Text(
        station.name,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          color: AppColors.text,
          fontSize: 13,
          fontWeight: FontWeight.w700,
        ),
      ),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            station.address,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(color: AppColors.secondaryText, fontSize: 11),
          ),
          const SizedBox(height: 3),
          Text(
            '${station.distanceText}  ·  ${station.availablePorts} available',
            style: TextStyle(
              color: AppColors.primary,
              fontSize: 10.5,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
      trailing: Icon(
        Icons.chevron_right_rounded,
        color: AppColors.secondaryText,
      ),
      onTap: () {
        if (closeSheetOnTap) Navigator.pop(context);
        setState(() => _selectedStation = station);
        _mapController?.animateCamera(
          CameraUpdate.newLatLngZoom(
            LatLng(station.latitude, station.longitude),
            15,
          ),
        );
        if (station.id.startsWith('demo_station_')) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                'This is a sample station. Live details are not connected yet.',
              ),
              behavior: SnackBarBehavior.floating,
            ),
          );
          return;
        }
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => StationDetailScreen(stationId: station.id),
          ),
        );
      },
    );
  }
}
