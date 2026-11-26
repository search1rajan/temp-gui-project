import 'package:flutter/material.dart';
import 'package:weather_app/screen/home_screen.dart';
import 'package:weather_app/screen/forecast_screen.dart';
import 'package:weather_app/screen/maps_screen.dart';
import 'package:weather_app/screen/settings_screen.dart';
import 'package:weather_app/screen/weather_details_screen.dart';
import 'package:weather_app/screen/weather_screen.dart';
import 'package:weather_app/weather_theme.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  ThemeMode _themeMode = ThemeMode.light;

  void _setThemeMode(ThemeMode themeMode) {
    setState(() => _themeMode = themeMode);
  }

  // This widget is the root of your application.
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: WeatherTheme.light,
      darkTheme: WeatherTheme.dark,
      themeMode: _themeMode,
      initialRoute: '/home',
      routes: {
        '/home': (_) => const HomeScreen(),
        '/forecast': (_) => const WeatherScreen(),
        '/days-forecast': (_) => const ForecastScreen(),
        '/maps': (_) => const MapsScreen(),
        '/settings': (_) => SettingsScreen(onThemeChanged: _setThemeMode),
        '/details': (_) => const WeatherDetailsScreen(),
      },
    );
  }
}
