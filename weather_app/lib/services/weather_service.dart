import 'dart:convert';

import 'package:http/http.dart' as http;

class WeatherService {
  static Future<Map<String, dynamic>> getHourlyForecast({
    required double latitude,
    required double longitude,
  }) async {
    final uri = Uri.https('api.open-meteo.com', '/v1/forecast', {
      'latitude': '$latitude',
      'longitude': '$longitude',
      'hourly': 'temperature_2m',
      'timezone': 'auto',
    });

    final response = await http.get(uri);

    if (response.statusCode != 200) {
      throw Exception('Weather load nahi hua (${response.statusCode})');
    }

    final data = jsonDecode(response.body) as Map<String, dynamic>;
    final hourly = data['hourly'] as Map<String, dynamic>;

    return {
      'times': List<String>.from(hourly['time'] as List),
      'temperatures': List<num>.from(hourly['temperature_2m'] as List),
    };
  }
}
