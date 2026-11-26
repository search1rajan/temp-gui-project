import 'package:flutter/material.dart';
import 'package:weather_app/services/location_service.dart';
import 'package:weather_app/screen/weather_bottom_navigation.dart';
import 'package:weather_app/weather_theme.dart';

class WeatherScreen extends StatefulWidget {
  const WeatherScreen({super.key});

  @override
  State<WeatherScreen> createState() => _WeatherScreenState();
}

class _WeatherScreenState extends State<WeatherScreen> {
  static const _cities = [
    _City('Delhi', '26°', Icons.wb_sunny_rounded),
    _City('Mumbai', '29°', Icons.cloud_rounded),
    _City('Bengaluru', '24°', Icons.cloud_rounded),
    _City('Kolkata', '27°', Icons.wb_sunny_rounded),
    _City('Jaipur', '31°', Icons.wb_sunny_rounded),
    _City('Chennai', '30°', Icons.cloud_rounded),
  ];

  final _searchController = TextEditingController();
  String _query = '';
  String _currentCity = 'Lucknow';
  bool _hasSelectedCity = false;
  bool _showAllCities = false;
  late final Future<LocationResult> _locationRequest;

  @override
  void initState() {
    super.initState();
    _locationRequest = LocationService.instance.getCurrentLocation();
  }

  List<_City> get _visibleCities {
    if (_query.isNotEmpty) {
      return _cities
          .where(
            (city) => city.name.toLowerCase().contains(_query.toLowerCase()),
          )
          .toList();
    }
    return _showAllCities ? _cities : _cities.take(4).toList();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: WeatherPalette.page(context),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        foregroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          tooltip: 'Settings',
          onPressed: () => Navigator.pushNamed(context, '/settings'),
          icon: const Icon(Icons.menu),
        ),
        title: const Text('Weather'),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                children: [
                  _buildSearchField(),
                  const SizedBox(height: 18),
                  Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'Popular Cities',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      TextButton(
                        onPressed: () =>
                            setState(() => _showAllCities = !_showAllCities),
                        child: Text(_showAllCities ? 'See Less' : 'See All'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  _buildCityResults(),
                  const SizedBox(height: 14),
                  _buildCurrentLocation(context),
                  const SizedBox(height: 14),
                  _buildRainForecast(context),
                ],
              ),
            ),
            const WeatherBottomNavigation(selectedIndex: 1),
          ],
        ),
      ),
    );
  }

  Widget _buildSearchField() {
    return TextField(
      controller: _searchController,
      onChanged: (value) => setState(() => _query = value.trim()),
      style: const TextStyle(color: Color(0xFF243247)),
      decoration: InputDecoration(
        hintText: 'Search city...',
        hintStyle: const TextStyle(color: Color(0xFF6D7B90)),
        prefixIcon: const Icon(Icons.search, color: Color(0xFF62748D)),
        suffixIcon: _query.isEmpty
            ? null
            : IconButton(
                tooltip: 'Clear search',
                onPressed: () {
                  _searchController.clear();
                  setState(() => _query = '');
                },
                icon: const Icon(Icons.close, color: Color(0xFF62748D)),
              ),
        filled: true,
        fillColor: Colors.white,
        contentPadding: const EdgeInsets.symmetric(vertical: 12),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide.none,
        ),
      ),
    );
  }

  Widget _buildCityResults() {
    final cities = _visibleCities;
    if (cities.isEmpty) {
      return Container(
        height: 96,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: WeatherPalette.surface(context),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Text(
          'No cities found',
          style: TextStyle(color: WeatherPalette.secondaryText(context)),
        ),
      );
    }

    if (_query.isNotEmpty || _showAllCities) {
      return Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final city in cities)
            _CityCard(
              city: city,
              selected: city.name == _currentCity,
              onTap: () => setState(() {
                _currentCity = city.name;
                _hasSelectedCity = true;
              }),
            ),
        ],
      );
    }

    return SizedBox(
      height: 112,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: cities.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final city = cities[index];
          return _CityCard(
            city: city,
            selected: city.name == _currentCity,
            onTap: () => setState(() {
              _currentCity = city.name;
              _hasSelectedCity = true;
            }),
          );
        },
      ),
    );
  }

  Widget _buildCurrentLocation(BuildContext context) {
    return FutureBuilder<LocationResult>(
      future: _locationRequest,
      builder: (context, snapshot) {
        final location = snapshot.data?.location;
        final city = _hasSelectedCity
            ? _currentCity
            : location?.city ?? _currentCity;
        final areaAndCity = _hasSelectedCity
            ? city
            : [location?.area, city]
                  .whereType<String>()
                  .where((value) => value.isNotEmpty)
                  .toSet()
                  .join(', ');
        final details = _hasSelectedCity
            ? (city == 'Lucknow' ? 'Uttar Pradesh, India' : 'India')
            : [
                    location?.street,
                    location?.state,
                    location?.postalCode,
                    location?.country,
                  ]
                  .whereType<String>()
                  .where((value) => value.isNotEmpty)
                  .toSet()
                  .join(', ');

        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: WeatherPalette.surface(context),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Row(
            children: [
              const Icon(Icons.location_on, color: Color(0xFF176DE0), size: 25),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Current Location',
                      style: TextStyle(
                        color: WeatherPalette.secondaryText(context),
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      key: const ValueKey('current-location-city'),
                      areaAndCity,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: WeatherPalette.text(context),
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      details,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: WeatherPalette.secondaryText(context),
                        fontSize: 10,
                      ),
                    ),
                  ],
                ),
              ),
              FilledButton(
                onPressed: _chooseCurrentLocation,
                style: FilledButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  minimumSize: const Size(0, 34),
                ),
                child: const Text('Change'),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildRainForecast(BuildContext context) {
    return Material(
      color: const Color(0xFF0875EC),
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => Navigator.pushNamed(context, '/days-forecast'),
        child: const Padding(
          padding: EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Row(
            children: [
              Icon(Icons.cloudy_snowing, color: Colors.white, size: 32),
              SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Chance of Rain',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      'Tomorrow 70%',
                      style: TextStyle(color: Color(0xFFE5F1FF), fontSize: 12),
                    ),
                  ],
                ),
              ),
              Icon(Icons.chevron_right, color: Colors.white),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _chooseCurrentLocation() async {
    final selectedCity = await showModalBottomSheet<String>(
      context: context,
      builder: (context) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: [
            const ListTile(
              title: Text('Choose a city'),
              titleTextStyle: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: Color(0xFF243247),
              ),
            ),
            for (final city in ['Lucknow', ..._cities.map((city) => city.name)])
              ListTile(
                leading: const Icon(Icons.location_on_outlined),
                title: Text(city),
                onTap: () => Navigator.pop(context, city),
              ),
          ],
        ),
      ),
    );
    if (selectedCity != null && mounted) {
      setState(() {
        _currentCity = selectedCity;
        _hasSelectedCity = true;
      });
    }
  }
}

class _City {
  final String name;
  final String temperature;
  final IconData icon;

  const _City(this.name, this.temperature, this.icon);
}

class _CityCard extends StatelessWidget {
  final _City city;
  final bool selected;
  final VoidCallback onTap;

  const _CityCard({
    required this.city,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 88,
      height: 112,
      child: Material(
        color: selected ? const Color(0xFF176DE0) : const Color(0xFF2E6AB7),
        borderRadius: BorderRadius.circular(13),
        child: InkWell(
          borderRadius: BorderRadius.circular(13),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(9),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Icon(
                  city.icon,
                  color: city.icon == Icons.wb_sunny_rounded
                      ? const Color(0xFFFFD34E)
                      : const Color(0xFFDCEBFF),
                  size: 25,
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      city.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      city.temperature,
                      style: const TextStyle(
                        color: Color(0xFFE6F0FF),
                        fontSize: 10,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
