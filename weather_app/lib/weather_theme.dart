import 'package:flutter/material.dart';

class WeatherTheme {
  static ThemeData light = ThemeData(
    brightness: Brightness.light,
    colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF2D70C5)),
    scaffoldBackgroundColor: const Color(0xFF4F86C8),
    useMaterial3: true,
  );

  static ThemeData dark = ThemeData(
    brightness: Brightness.dark,
    colorScheme: ColorScheme.fromSeed(
      seedColor: const Color(0xFF70AEFF),
      brightness: Brightness.dark,
    ),
    scaffoldBackgroundColor: const Color(0xFF101A2B),
    useMaterial3: true,
  );
}

class WeatherPalette {
  static bool isDark(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark;

  static Color page(BuildContext context) =>
      isDark(context) ? const Color(0xFF14233A) : const Color(0xFF4F86C8);

  static Color surface(BuildContext context) =>
      isDark(context) ? const Color(0xFF22334B) : const Color(0xFFF8FBFF);

  static Color text(BuildContext context) =>
      isDark(context) ? const Color(0xFFF3F6FC) : const Color(0xFF232C3A);

  static Color secondaryText(BuildContext context) =>
      isDark(context) ? const Color(0xFFB8C6D9) : const Color(0xFF687386);

  static Color navigationSurface(BuildContext context) =>
      isDark(context) ? const Color(0xFF1B2A40) : const Color(0xFFF9FBFF);
}
