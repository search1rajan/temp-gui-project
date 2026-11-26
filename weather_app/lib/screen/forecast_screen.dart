import 'package:flutter/material.dart';
import 'package:weather_app/screen/weather_bottom_navigation.dart';
import 'package:weather_app/weather_theme.dart';

class ForecastScreen extends StatelessWidget {
  const ForecastScreen({super.key});

  static const _forecast = [
    ('Today', 'Nov 20', Icons.wb_sunny_rounded, '22° / 32°', 'Partly Cloudy'),
    ('Fri', 'Nov 21', Icons.wb_sunny_rounded, '21° / 31°', 'Sunny'),
    ('Sat', 'Nov 22', Icons.cloud_rounded, '20° / 29°', 'Cloudy'),
    ('Sun', 'Nov 23', Icons.cloud_rounded, '19° / 27°', 'Light Rain'),
    ('Mon', 'Nov 24', Icons.wb_sunny_rounded, '20° / 28°', 'Partly Cloudy'),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: WeatherPalette.page(context),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        foregroundColor: Colors.white,
        elevation: 0,
        title: const Text('5 Days Forecast'),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: ListView.separated(
                padding: const EdgeInsets.all(16),
                itemCount: _forecast.length,
                separatorBuilder: (context, _) => const SizedBox(height: 10),
                itemBuilder: (context, index) {
                  final day = _forecast[index];
                  return Material(
                    color: WeatherPalette.surface(context),
                    borderRadius: BorderRadius.circular(16),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(16),
                      onTap: () => Navigator.pushNamed(context, '/details'),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 13,
                        ),
                        child: Row(
                          children: [
                            SizedBox(
                              width: 68,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    day.$1,
                                    style: TextStyle(
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  Text(
                                    day.$2,
                                    style: TextStyle(
                                      color: WeatherPalette.secondaryText(
                                        context,
                                      ),
                                      fontSize: 12,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Icon(
                              day.$3,
                              color: day.$3 == Icons.wb_sunny_rounded
                                  ? const Color(0xFFFFB933)
                                  : const Color(0xFF76A6D8),
                              size: 35,
                            ),
                            const Spacer(),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Text(
                                  day.$4,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                Text(
                                  day.$5,
                                  style: TextStyle(
                                    color: WeatherPalette.secondaryText(
                                      context,
                                    ),
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(width: 8),
                            Icon(
                              Icons.chevron_right,
                              color: WeatherPalette.secondaryText(context),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
            const WeatherBottomNavigation(selectedIndex: 1),
          ],
        ),
      ),
    );
  }
}
