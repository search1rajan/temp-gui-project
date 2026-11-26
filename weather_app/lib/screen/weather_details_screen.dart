import 'package:flutter/material.dart';
import 'package:weather_app/weather_theme.dart';

class WeatherDetailsScreen extends StatelessWidget {
  const WeatherDetailsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: WeatherPalette.page(context),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        foregroundColor: Colors.white,
        elevation: 0,
        title: const Text('Weather Details'),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 20),
          children: const [
            _HumidityCard(),
            SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _MetricCard(
                    Icons.air,
                    'Wind Speed',
                    '12 km/h',
                    '(NW)',
                  ),
                ),
                SizedBox(width: 10),
                Expanded(
                  child: _MetricCard(Icons.speed, 'Pressure', '1006 hPa', ''),
                ),
              ],
            ),
            SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: _MetricCard(
                    Icons.visibility,
                    'Visibility',
                    '10 km',
                    '',
                  ),
                ),
                SizedBox(width: 10),
                Expanded(child: _MetricCard(Icons.cloud, 'Clouds', '75%', '')),
              ],
            ),
            SizedBox(height: 12),
            _UvCard(),
          ],
        ),
      ),
    );
  }
}

class _HumidityCard extends StatelessWidget {
  const _HumidityCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: WeatherPalette.surface(context),
        borderRadius: BorderRadius.circular(18),
      ),
      child: const Row(
        children: [
          Icon(Icons.water_drop, color: Color(0xFF2588F0), size: 48),
          SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Humidity'),
                Text(
                  '78%',
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
                ),
                Text(
                  'High humidity. Feels more warm.',
                  style: TextStyle(fontSize: 11),
                ),
              ],
            ),
          ),
          SizedBox(
            width: 48,
            height: 48,
            child: CircularProgressIndicator(
              value: 0.78,
              strokeWidth: 7,
              backgroundColor: Color(0xFFDCEBFA),
              valueColor: AlwaysStoppedAnimation(Color(0xFF3687E1)),
            ),
          ),
        ],
      ),
    );
  }
}

class _MetricCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String value;
  final String note;

  const _MetricCard(this.icon, this.title, this.value, this.note);

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 112,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: WeatherPalette.surface(context),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: const Color(0xFF2784E4), size: 25),
          const Spacer(),
          Text(title, style: const TextStyle(fontSize: 12)),
          Text(
            value,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
          ),
          if (note.isNotEmpty) Text(note, style: const TextStyle(fontSize: 10)),
        ],
      ),
    );
  }
}

class _UvCard extends StatelessWidget {
  const _UvCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: WeatherPalette.surface(context),
        borderRadius: BorderRadius.circular(16),
      ),
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.wb_sunny, color: Color(0xFFFFB52E), size: 36),
              SizedBox(width: 12),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('UV Index'),
                  Text(
                    '5  ·  Moderate',
                    style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
                  ),
                ],
              ),
            ],
          ),
          SizedBox(height: 14),
          ClipRRect(
            borderRadius: BorderRadius.all(Radius.circular(10)),
            child: LinearProgressIndicator(
              value: 0.62,
              minHeight: 9,
              backgroundColor: Color(0xFFFFE08A),
              valueColor: AlwaysStoppedAnimation(Color(0xFFFF9E35)),
            ),
          ),
        ],
      ),
    );
  }
}
