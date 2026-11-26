import 'package:flutter/material.dart';
import 'package:weather_app/services/location_service.dart';
import 'package:weather_app/screen/weather_bottom_navigation.dart';
import 'package:weather_app/weather_theme.dart';

class MapsScreen extends StatefulWidget {
  const MapsScreen({super.key});

  @override
  State<MapsScreen> createState() => _MapsScreenState();
}

class _MapsScreenState extends State<MapsScreen> {
  int _zoomLevel = 0;
  late Future<LocationResult> _locationRequest;

  @override
  void initState() {
    super.initState();
    _locationRequest = LocationService.instance.getCurrentLocation();
  }

  void _refreshLocation() {
    setState(() {
      _locationRequest = LocationService.instance.refreshCurrentLocation();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: WeatherPalette.page(context),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        foregroundColor: Colors.white,
        elevation: 0,
        title: const Text('Weather Map'),
        actions: [
          IconButton(
            tooltip: 'Refresh current location',
            onPressed: _refreshLocation,
            icon: const Icon(Icons.my_location),
          ),
        ],
      ),
      body: SafeArea(
        child: FutureBuilder<LocationResult>(
          future: _locationRequest,
          builder: (context, snapshot) {
            final location = snapshot.data?.location;
            return Column(
              children: [
                _buildMapPanel(context, location, snapshot),
                _buildLocationCard(context, location, snapshot),
                const WeatherBottomNavigation(selectedIndex: 2),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildMapPanel(
    BuildContext context,
    LocationInfo? location,
    AsyncSnapshot<LocationResult> snapshot,
  ) {
    final title = _locationTitle(location);
    final coordinateText = location == null
        ? snapshot.data?.message ?? 'Getting your GPS location...'
        : _coordinates(location);

    return Expanded(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 8, 14, 12),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(24),
          child: Stack(
            fit: StackFit.expand,
            children: [
              Transform.scale(
                scale: 1 + _zoomLevel * 0.12,
                child: const _MapBackdrop(),
              ),
              Transform.scale(
                scale: 1 + _zoomLevel * 0.12,
                child: const CustomPaint(painter: _RoadPainter()),
              ),
              Positioned(
                top: 16,
                left: 16,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFF277ACD),
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x33000000),
                        blurRadius: 12,
                        offset: Offset(0, 5),
                      ),
                    ],
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.cloud, color: Colors.white, size: 27),
                      SizedBox(width: 9),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '28°C',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          Text(
                            'Partly Cloudy',
                            style: TextStyle(
                              color: Color(0xFFE5F1FF),
                              fontSize: 11,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(9),
                      decoration: const BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: Color(0x33000000),
                            blurRadius: 14,
                            offset: Offset(0, 5),
                          ),
                        ],
                      ),
                      child: const Icon(
                        Icons.my_location,
                        color: Color(0xFFE44848),
                        size: 30,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Container(
                      constraints: const BoxConstraints(maxWidth: 250),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 13,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(14),
                        boxShadow: const [
                          BoxShadow(color: Color(0x26000000), blurRadius: 8),
                        ],
                      ),
                      child: Column(
                        children: [
                          Text(
                            title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              color: Color(0xFF253246),
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          if (location?.street != null)
                            Text(
                              location!.street!,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Color(0xFF687386),
                                fontSize: 11,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              Positioned(
                left: 14,
                bottom: 14,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 11,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.94),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        location == null
                            ? Icons.location_searching
                            : Icons.gps_fixed,
                        color: const Color(0xFF2878C8),
                        size: 16,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        coordinateText,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Color(0xFF253246),
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Positioned(
                right: 12,
                top: 16,
                child: Column(
                  children: [
                    _MapButton(
                      key: const ValueKey('map-zoom-in'),
                      icon: Icons.add,
                      onTap: () {
                        if (_zoomLevel < 4) setState(() => _zoomLevel++);
                      },
                    ),
                    const SizedBox(height: 8),
                    _MapButton(
                      key: const ValueKey('map-zoom-out'),
                      icon: Icons.remove,
                      onTap: () {
                        if (_zoomLevel > 0) setState(() => _zoomLevel--);
                      },
                    ),
                    const SizedBox(height: 8),
                    _MapButton(
                      key: const ValueKey('map-current-location'),
                      icon: Icons.my_location,
                      onTap: _refreshLocation,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '${100 + _zoomLevel * 12}%',
                      style: const TextStyle(
                        color: Color(0xFF253246),
                        fontWeight: FontWeight.w700,
                        fontSize: 11,
                      ),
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

  Widget _buildLocationCard(
    BuildContext context,
    LocationInfo? location,
    AsyncSnapshot<LocationResult> snapshot,
  ) {
    final details = location == null
        ? snapshot.data?.message ?? 'Finding your current location...'
        : [
            location.street,
            location.state,
            location.postalCode,
            location.country,
          ].whereType<String>().where((value) => value.isNotEmpty).join(', ');

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.fromLTRB(14, 0, 14, 12),
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      decoration: BoxDecoration(
        color: WeatherPalette.surface(context),
        borderRadius: BorderRadius.circular(22),
        boxShadow: const [
          BoxShadow(
            color: Color(0x18000000),
            blurRadius: 14,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  '${_locationTitle(location)} Weather',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: WeatherPalette.text(context),
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const Icon(Icons.my_location, color: Color(0xFF2878C8), size: 18),
            ],
          ),
          const SizedBox(height: 3),
          Text(
            details,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: WeatherPalette.secondaryText(context),
              fontSize: 11,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              const Icon(Icons.cloud, color: Color(0xFF72A6DC), size: 36),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '28°C',
                      style: TextStyle(
                        color: WeatherPalette.text(context),
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      'Feels Like: 30°C',
                      style: TextStyle(
                        color: WeatherPalette.secondaryText(context),
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
              Text(
                'Min: 22°C\\nMax: 32°C',
                textAlign: TextAlign.right,
                style: TextStyle(
                  color: WeatherPalette.secondaryText(context),
                  height: 1.5,
                  fontSize: 12,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: () => Navigator.pushNamed(context, '/details'),
              child: const Text('View Details  →'),
            ),
          ),
        ],
      ),
    );
  }

  String _locationTitle(LocationInfo? location) {
    if (location == null) return 'Current location';
    final parts = [
      location.area,
      location.city,
    ].whereType<String>().where((value) => value.isNotEmpty).toSet();
    return parts.isEmpty ? location.address : parts.join(', ');
  }

  String _coordinates(LocationInfo location) {
    final latitude = location.latitude >= 0 ? 'N' : 'S';
    final longitude = location.longitude >= 0 ? 'E' : 'W';
    return '${location.latitude.abs().toStringAsFixed(4)}° $latitude, '
        '${location.longitude.abs().toStringAsFixed(4)}° $longitude';
  }
}

class _MapBackdrop extends StatelessWidget {
  const _MapBackdrop();

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(color: Color(0xFFE5EDD9)),
      child: CustomPaint(
        painter: _BlockPainter(),
        child: const SizedBox.expand(),
      ),
    );
  }
}

class _BlockPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final parkPaint = Paint()..color = const Color(0xFFC5DDBB);
    final blockPaint = Paint()..color = const Color(0xFFD5E3CB);
    final blocks = [
      Rect.fromLTWH(size.width * 0.05, size.height * 0.12, 72, 54),
      Rect.fromLTWH(size.width * 0.72, size.height * 0.13, 85, 60),
      Rect.fromLTWH(size.width * 0.08, size.height * 0.77, 88, 64),
      Rect.fromLTWH(size.width * 0.74, size.height * 0.75, 76, 62),
      Rect.fromLTWH(size.width * 0.70, size.height * 0.35, 54, 42),
      Rect.fromLTWH(size.width * 0.09, size.height * 0.43, 62, 48),
    ];
    for (final block in blocks) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(block, const Radius.circular(10)),
        blockPaint,
      );
    }

    final park = RRect.fromRectAndRadius(
      Rect.fromLTWH(
        size.width * 0.28,
        size.height * 0.70,
        size.width * 0.38,
        size.height * 0.18,
      ),
      const Radius.circular(26),
    );
    canvas.drawRRect(park, parkPaint);
    final trees = Paint()..color = const Color(0xFF9FBF91);
    for (var index = 0; index < 5; index++) {
      canvas.drawCircle(
        Offset(
          size.width * (0.34 + index * 0.06),
          size.height * (0.75 + (index.isEven ? 0.06 : 0.0)),
        ),
        5,
        trees,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _BlockPainter oldDelegate) => false;
}

class _RoadPainter extends CustomPainter {
  const _RoadPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final roadBorderPaint = Paint()
      ..color = const Color(0xFFD9D1BA)
      ..strokeWidth = 19
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    final roadPaint = Paint()
      ..color = const Color(0xFFFFFCF2)
      ..strokeWidth = 13
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    final smallRoadBorderPaint = Paint()
      ..color = const Color(0xFFD9D1BA)
      ..strokeWidth = 10
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    final smallRoadPaint = Paint()
      ..color = const Color(0xFFFFFCF2)
      ..strokeWidth = 6
      ..style = PaintingStyle.stroke;

    final mainRoad = Path()
      ..moveTo(-20, size.height * 0.59)
      ..cubicTo(
        size.width * 0.25,
        size.height * 0.46,
        size.width * 0.55,
        size.height * 0.73,
        size.width + 20,
        size.height * 0.37,
      );
    canvas.drawPath(mainRoad, roadBorderPaint);
    canvas.drawPath(mainRoad, roadPaint);
    final roads = [
      Path()
        ..moveTo(size.width * 0.12, -10)
        ..cubicTo(
          size.width * 0.20,
          size.height * 0.30,
          size.width * 0.16,
          size.height * 0.65,
          size.width * 0.25,
          size.height + 10,
        ),
      Path()
        ..moveTo(size.width * 0.82, -10)
        ..cubicTo(
          size.width * 0.74,
          size.height * 0.31,
          size.width * 0.84,
          size.height * 0.66,
          size.width * 0.73,
          size.height + 10,
        ),
      Path()
        ..moveTo(-10, size.height * 0.30)
        ..lineTo(size.width + 10, size.height * 0.30),
      Path()
        ..moveTo(-10, size.height * 0.83)
        ..lineTo(size.width + 10, size.height * 0.83),
    ];
    for (final road in roads) {
      canvas.drawPath(road, smallRoadBorderPaint);
      canvas.drawPath(road, smallRoadPaint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _MapButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;

  const _MapButton({super.key, required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(9),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(9),
        child: SizedBox(
          width: 38,
          height: 38,
          child: Icon(icon, color: const Color(0xFF33445C)),
        ),
      ),
    );
  }
}
