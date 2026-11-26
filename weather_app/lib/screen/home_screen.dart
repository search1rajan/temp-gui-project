import 'package:flutter/material.dart';
import 'package:weather_app/screen/weather_bottom_navigation.dart';
import 'package:weather_app/weather_theme.dart';
import 'package:weather_app/services/location_service.dart';
import 'package:weather_app/services/weather_service.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with WidgetsBindingObserver {
  late Future<LocationResult> _locationRequest;
  late Future<Map<String, dynamic>> _weatherRequest;
  bool _waitingForSettingsReturn = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _locationRequest = LocationService.instance.getCurrentLocation();
    _weatherRequest = _loadWeather();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && _waitingForSettingsReturn) {
      _waitingForSettingsReturn = false;
      _refreshLocation();
    }
  }

  Future<Map<String, dynamic>> _loadWeather() async {
    final result = await _locationRequest;
    final location = result.location;
    if (!result.isSuccess || location == null) throw Exception(result.message ?? 'Location nahi mili');
    return WeatherService.getHourlyForecast(latitude: location.latitude, longitude: location.longitude);
  }

  Future<void> _retryLocation() async {
    final result = await _locationRequest;
    if (!mounted) return;

    if (result.status == LocationStatus.permissionDeniedForever) {
      _waitingForSettingsReturn = true;
      final openedSettings = await LocationService.instance.openAppSettings();
      if (!openedSettings) _waitingForSettingsReturn = false;
      return;
    }

    _refreshLocation();
  }

  void _refreshLocation() {
    setState(() {
      _locationRequest = LocationService.instance.refreshCurrentLocation();
      _weatherRequest = _loadWeather();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF2F67B6),
      body: SafeArea(
        child: Stack(
          children: [
            Positioned.fill(
              child: Image.asset('assets/homeScreenbg.png', fit: BoxFit.cover),
            ),
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: WeatherPalette.isDark(context)
                        ? const [
                            Color(0xCC101A2B),
                            Color(0xAA14233A),
                            Color(0x7714233A),
                          ]
                        : const [
                            Color(0x66356FAC),
                            Color(0x444F86C8),
                            Color(0x331B5C9C),
                          ],
                  ),
                ),
              ),
            ),
            Positioned(
              top: -90,
              left: -100,
              child: Container(
                width: 290,
                height: 290,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      Colors.white.withValues(alpha: 0.14),
                      Colors.transparent,
                    ],
                  ),
                ),
              ),
            ),
            Column(
              children: [
                _Header(
                  locationRequest: _locationRequest,
                  onRetryLocation: _retryLocation,
                ),
                Expanded(
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      return SingleChildScrollView(
                        padding: const EdgeInsets.fromLTRB(18, 8, 18, 10),
                        child: ConstrainedBox(
                          constraints: BoxConstraints(
                            minHeight: constraints.maxHeight > 18
                                ? constraints.maxHeight - 18
                                : 0,
                          ),
                          child: FutureBuilder<Map<String, dynamic>>(
                            future: _weatherRequest,
                            builder: (context, snapshot) {
                              if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator(color: Colors.white));
                              if (snapshot.hasError || !snapshot.hasData) return Center(child: Column(mainAxisSize: MainAxisSize.min, children: [const Text('Weather load nahi hua', style: TextStyle(color: Colors.white, fontSize: 18)), const SizedBox(height: 8), Text(snapshot.error?.toString() ?? 'Try again', textAlign: TextAlign.center, style: const TextStyle(color: Colors.white70)), TextButton(onPressed: _refreshLocation, child: const Text('Retry'))]));
                              final weather = snapshot.data!;
                              final times = List<String>.from(weather['times'] as List);
                              final temperatures = List<num>.from(weather['temperatures'] as List);
                              if (times.isEmpty || temperatures.isEmpty) return const Center(child: Text('Forecast data available nahi hai', style: TextStyle(color: Colors.white)));
                              var currentIndex = times.indexWhere((time) { final date = DateTime.tryParse(time); return date != null && !date.isBefore(DateTime.now()); });
                              if (currentIndex < 0) currentIndex = 0;
                              return Column(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [_TemperatureCard(temperature: '${temperatures[currentIndex].round()}°C'), const SizedBox(height: 14), _HourlyForecast(times: times, temperatures: temperatures)]);
                            },
                          ),
                        ),
                      );
                    },
                  ),
                ),
                const WeatherBottomNavigation(selectedIndex: 0),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.locationRequest, required this.onRetryLocation});

  final Future<LocationResult> locationRequest;
  final VoidCallback onRetryLocation;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 6, 16, 0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.only(top: 2),
            child: Icon(Icons.location_on, color: Colors.white, size: 24),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: FutureBuilder<LocationResult>(
              future: locationRequest,
              builder: (context, snapshot) {
                final result = snapshot.data;
                final location = result?.location;
                final areaAndCity = [location?.area, location?.city]
                    .whereType<String>()
                    .where((value) => value.isNotEmpty)
                    .toSet()
                    .join(', ');
                final primaryText =
                    snapshot.connectionState == ConnectionState.waiting
                    ? 'Getting current location...'
                    : areaAndCity.isNotEmpty
                    ? areaAndCity
                    : location?.city ??
                          (result?.isSuccess == true
                              ? 'Current location'
                              : 'Location unavailable');
                final secondaryText = location == null
                    ? snapshot.hasError
                          ? 'Unable to get location: ${snapshot.error}'
                          : result?.message ?? 'Location is being determined.'
                    : [location.state, location.country]
                          .followedBy([location.street, location.postalCode])
                          .whereType<String>()
                          .where((value) => value.isNotEmpty)
                          .toSet()
                          .join(', ');

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      primaryText,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 21,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      secondaryText,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Color(0xFFE8F1FF),
                        fontSize: 13,
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
          FutureBuilder<LocationResult>(
            future: locationRequest,
            builder: (context, snapshot) {
              if (snapshot.connectionState != ConnectionState.done ||
                  snapshot.data?.isSuccess == true) {
                return const SizedBox.shrink();
              }
              final openSettings =
                  snapshot.data?.status ==
                  LocationStatus.permissionDeniedForever;
              return IconButton(
                tooltip: openSettings ? 'Open app settings' : 'Retry location',
                onPressed: onRetryLocation,
                icon: const Icon(Icons.refresh, color: Colors.white, size: 22),
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints.tightFor(
                  width: 36,
                  height: 40,
                ),
              );
            },
          ),
          IconButton(
            onPressed: () => Navigator.pushNamed(context, '/settings'),
            icon: const Icon(Icons.settings, color: Colors.white, size: 23),
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints.tightFor(width: 40, height: 40),
          ),
        ],
      ),
    );
  }
}

class _TemperatureCard extends StatelessWidget {
  const _TemperatureCard({required this.temperature});
  final String temperature;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Column(
        children: [
          SizedBox(
            height: 82,
            child: LayoutBuilder(
              builder: (context, constraints) => Stack(
                children: [
                  Positioned(
                    left: constraints.maxWidth * 0.34,
                    top: 0,
                    child: const Icon(
                      Icons.wb_sunny_rounded,
                      color: Color(0xFFFFD34E),
                      size: 58,
                    ),
                  ),
                  Positioned(
                    left: constraints.maxWidth * 0.50,
                    top: 30,
                    child: const Icon(
                      Icons.cloud_rounded,
                      color: Color(0xFFF6FAFF),
                      size: 58,
                    ),
                  ),
                ],
              ),
            ),
          ),
          Text(
            temperature,
            style: TextStyle(
              color: Colors.white,
              fontSize: 62,
              height: 1,
              fontWeight: FontWeight.w700,
              letterSpacing: -2,
            ),
          ),
          const SizedBox(height: 5),
          const Text(
            'Partly Cloudy',
            style: TextStyle(
              color: Colors.white,
              fontSize: 18,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Feels Like 30°C',
            style: TextStyle(color: Color(0xFFEAF2FF), fontSize: 13),
          ),
          const SizedBox(height: 14),
          const _TemperatureRange(),
          const SizedBox(height: 12),
          const Row(
            children: [
              Expanded(
                child: _SunTime(
                  icon: Icons.wb_sunny_outlined,
                  label: 'Sunrise',
                  time: '06:24 AM',
                  iconColor: Color(0xFFFFD34E),
                ),
              ),
              SizedBox(width: 10),
              Expanded(
                child: _SunTime(
                  icon: Icons.wb_sunny_outlined,
                  label: 'Sunset',
                  time: '05:34 PM',
                  iconColor: Color(0xFFFFB24D),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _TemperatureRange extends StatelessWidget {
  const _TemperatureRange();

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 62,
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(16),
      ),
      child: const Row(
        children: [
          Expanded(
            child: _RangeValue(
              label: 'Min',
              temperature: '22°C',
              icon: Icons.arrow_downward,
              iconColor: Color(0xFFBFE4FF),
            ),
          ),
          SizedBox(
            height: 36,
            child: VerticalDivider(color: Color(0x66FFFFFF), thickness: 1),
          ),
          Expanded(
            child: _RangeValue(
              label: 'Max',
              temperature: '32°C',
              icon: Icons.arrow_upward,
              iconColor: Color(0xFFFF755F),
            ),
          ),
        ],
      ),
    );
  }
}

class _RangeValue extends StatelessWidget {
  final String label;
  final String temperature;
  final IconData icon;
  final Color iconColor;

  const _RangeValue({
    required this.label,
    required this.temperature,
    required this.icon,
    required this.iconColor,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text(
          label,
          style: const TextStyle(color: Color(0xFFCFE2FF), fontSize: 11),
        ),
        const SizedBox(height: 2),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              temperature,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(width: 3),
            Icon(icon, color: iconColor, size: 15),
          ],
        ),
      ],
    );
  }
}

class _SunTime extends StatelessWidget {
  final IconData icon;
  final String label;
  final String time;
  final Color iconColor;

  const _SunTime({
    required this.icon,
    required this.label,
    required this.time,
    required this.iconColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 58,
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, color: iconColor, size: 24),
          const SizedBox(width: 8),
          Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: const TextStyle(color: Color(0xFFCFE2FF), fontSize: 11),
              ),
              Text(
                time,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _HourlyForecast extends StatelessWidget {
  const _HourlyForecast({required this.times, required this.temperatures});
  final List<String> times;
  final List<num> temperatures;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 11, 12, 10),
      decoration: BoxDecoration(
        color: WeatherPalette.surface(context),
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.12),
            blurRadius: 10,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Next 24 Hours',
                  style: TextStyle(
                    color: WeatherPalette.text(context),
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              TextButton(
                onPressed: () => Navigator.pushNamed(context, '/days-forecast'),
                child: const Text(
                  'See All',
                  style: TextStyle(
                    color: Color(0xFF2D70C5),
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          GridView.count(
            crossAxisCount: 2,
            crossAxisSpacing: 8,
            mainAxisSpacing: 8,
            mainAxisExtent: 60,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            children: List.generate(times.length < 5 ? times.length : 5, (index) {
              final date = DateTime.tryParse(times[index]);
              final label = date == null ? times[index] : index == 0 ? 'Now' : TimeOfDay.fromDateTime(date).format(context);
              return _ForecastItem(time: label, icon: Icons.wb_cloudy_rounded, temp: '${temperatures[index].round()}°', sunny: false, selected: index == 0);
            }),
          ),
        ],
      ),
    );
  }
}

class _ForecastItem extends StatelessWidget {
  final String time;
  final IconData icon;
  final String temp;
  final bool sunny;
  final bool selected;

  const _ForecastItem({
    required this.time,
    required this.icon,
    required this.temp,
    required this.sunny,
    this.selected = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: selected
            ? WeatherPalette.isDark(context)
                  ? const Color(0xFF36516F)
                  : const Color(0xFFE7F0FF)
            : WeatherPalette.isDark(context)
            ? const Color(0xFF2A3D56)
            : const Color(0xFFF0F5FB),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Stack(
            alignment: Alignment.topRight,
            children: [
              Icon(
                icon,
                color: sunny
                    ? const Color(0xFFFFBE35)
                    : const Color(0xFF78A8DA),
                size: 26,
              ),
              if (sunny)
                const Positioned(
                  right: -2,
                  top: 0,
                  child: Icon(
                    Icons.wb_sunny_rounded,
                    color: Color(0xFFFFD34E),
                    size: 11,
                  ),
                ),
            ],
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  time,
                  style: TextStyle(
                    color: WeatherPalette.secondaryText(context),
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  temp,
                  style: TextStyle(
                    color: WeatherPalette.text(context),
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
