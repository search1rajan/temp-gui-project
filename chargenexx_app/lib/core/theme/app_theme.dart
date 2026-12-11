import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:google_fonts/google_fonts.dart';

/// Singleton controller to manage app-wide ThemeMode (Light, Dark, System)
class ThemeController extends ChangeNotifier {
  static final ThemeController _instance = ThemeController._internal();
  factory ThemeController() => _instance;
  ThemeController._internal();

  ThemeMode _themeMode = ThemeMode.light;

  ThemeMode get themeMode => _themeMode;

  bool get isDarkMode {
    if (_themeMode == ThemeMode.system) {
      return WidgetsBinding.instance.platformDispatcher.platformBrightness == Brightness.dark;
    }
    return _themeMode == ThemeMode.dark;
  }

  void applySavedTheme(String? savedTheme) {
    final mode = switch (savedTheme) {
      'dark' => ThemeMode.dark,
      'system' => ThemeMode.system,
      _ => ThemeMode.light,
    };
    if (_themeMode != mode) {
      _themeMode = mode;
      notifyListeners();
    }
  }

  void setThemeMode(ThemeMode mode) async {
    if (_themeMode != mode) {
      _themeMode = mode;
      notifyListeners();
      try {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('theme_mode', mode == ThemeMode.dark ? 'dark' : (mode == ThemeMode.light ? 'light' : 'system'));
      } catch (_) {}
    }
  }

  void toggleTheme() {
    if (isDarkMode) {
      setThemeMode(ThemeMode.light);
    } else {
      setThemeMode(ThemeMode.dark);
    }
  }
}

/// Dark Mode Palette - Atmospheric Cyber Obsidian & Electric Emerald (Matches App Mockup 1:1)
class AppColorsDark {
  // Atmospheric Cyber Emerald Obsidian Base - Noticeably Green, Rich & Cockpit Tech
  static const Color background = Color(0xFF071915); // Deep Cyber Obsidian Emerald Base
  static const Color surface = Color(0xFF0C241E); // Dark Emerald Slate Surface
  static const Color card = Color(0xFF0E251F); // Deep Emerald Slate Card
  static const Color cardElevated = Color(0xFF13322A); // Elevated Emerald Slate
  static const Color border = Color(0xFF1D4539); // Glowing Emerald Border
  static const Color borderLight = Color(0x4D00D27F); // Micro Emerald Glow Border

  // Accent Colors (ChargeNexx Electric Emerald & Cyber Sky)
  static const Color primary = Color(0xFF00D27F); // Vibrant Electric Emerald Green
  static const Color primaryLight = Color(0xFF00E599); // Bright Mint Glow
  static const Color primaryDark = Color(0xFF00A865); // Deep Forest Emerald
  static const Color secondary = Color(0xFF00D2FF); // Electric Cyber Cyan
  static const Color secondaryDark = Color(0xFF216EFF); // Cyber Blue
  static const Color accentIndigo = Color(0xFF818CF8); // Soft Electric Indigo
  static const Color silver = Color(0xFFCBD5E1); // Metallic Slate Silver
  static const Color gold = Color(0xFFD4AF37); // Warm Metallic Gold
  static const Color bronze = Color(0xFFC8A858); // Brushed Bronze/Gold

  // Typography Colors - MAXIMUM CONTRAST & ULTRA-CRISP READABILITY ON MOBILE
  static const Color text = Color(0xFFFFFFFF); // Pure Ultra-Crisp White
  static const Color secondaryText = Color(0xFFB4DDD4); // High-Contrast Mint-White Subtitle (Clear outdoors & on phones)
  static const Color mutedText = Color(0xFF88B3A8); // Readable Mint Slate

  // Status Colors
  static const Color success = Color(0xFF00D27F);
  static const Color warning = Color(0xFFF59E0B);
  static const Color error = Color(0xFFEF4444);
  static const Color info = Color(0xFF00D2FF);

  // Atmospheric Gradients
  static const LinearGradient backgroundGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [
      Color(0xFF0F382E), // Rich Cyber Emerald Aurora at the top (Distinctly Green)
      Color(0xFF0A261F), // Deep Emerald Mid
      Color(0xFF061713), // Deep Obsidian Emerald Base
    ],
  );

  static const LinearGradient primaryGradient = LinearGradient(
    colors: [
      Color(0xFF00E599),
      Color(0xFF00A865),
    ],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient cardGradient = LinearGradient(
    colors: [
      Color(0xFF13322A),
      Color(0xFF0C231D),
    ],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient metallicGradient = LinearGradient(
    colors: [
      Color(0xFF283634),
      Color(0xFF172322),
    ],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient cyanGradient = LinearGradient(
    colors: [
      Color(0xFF00D2FF),
      Color(0xFF216EFF),
    ],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient stopChargeGradient = LinearGradient(
    colors: [
      Color(0xFFEF4444),
      Color(0xFFDC2626),
    ],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
}

/// Light Mode Palette - Crisp, Modern Daylight EV Theme (High Contrast)
class AppColorsLight {
  static const Color background = Color(0xFFF6FAF6); // Fresh Mint Daylight Background
  static const Color surface = Color(0xFFFFFFFF); // Pure White Surface
  static const Color card = Color(0xFFFFFFFF); // Pure White Card
  static const Color cardElevated = Color(0xFFEFF7EF); // Elevated Light Surface
  static const Color border = Color(0xFFE2EFE3); // Clean Soft Mint Border
  static const Color borderLight = Color(0xFFEDF6ED); // Subtle Border

  // Accent Colors (ChargeNexx Vibrant Electric Emerald)
  static const Color primary = Color(0xFF00D27F); // Vibrant Electric Emerald Green
  static const Color primaryLight = Color(0xFF00F59B); // Bright Mint Glow
  static const Color primaryDark = Color(0xFF00A862); // Deep Forest Emerald
  static const Color secondary = Color(0xFF0284C7); // Electric Sky Blue
  static const Color secondaryDark = Color(0xFF1D4ED8); // Deep Blue
  static const Color accentIndigo = Color(0xFF6366F1); // Indigo Accent
  static const Color silver = Color(0xFF475569); // Metallic Slate Silver
  static const Color gold = Color(0xFFD4AF37);
  static const Color bronze = Color(0xFFC8A858);

  // Typography Colors - High-Contrast Dark Text (Never Blends Into Light Backgrounds)
  static const Color text = Color(0xFF0F172A); // Ultra-Crisp Charcoal Black
  static const Color secondaryText = Color(0xFF475569); // High-Contrast Slate
  static const Color mutedText = Color(0xFF64748B); // Readable Mid Slate

  // Status Colors
  static const Color success = Color(0xFF00D27F);
  static const Color warning = Color(0xFFD97706);
  static const Color error = Color(0xFFDC2626);
  static const Color info = Color(0xFF0284C7);

  // Gradients
  static const LinearGradient backgroundGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [
      Color(0xFFE8F6EE), // Soft Mint Top
      Color(0xFFF7FAF8), // Daylight Slate Mid
      Color(0xFFFFFFFF), // Crisp White Bottom
    ],
  );

  static const LinearGradient primaryGradient = LinearGradient(
    colors: [
      Color(0xFF00F59B),
      Color(0xFF00D27F),
    ],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient cardGradient = LinearGradient(
    colors: [
      Color(0xFFFFFFFF),
      Color(0xFFF8FAFC),
    ],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient cyanGradient = LinearGradient(
    colors: [
      Color(0xFF0284C7),
      Color(0xFF0369A1),
    ],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient stopChargeGradient = LinearGradient(
    colors: [
      Color(0xFFEF4444),
      Color(0xFFDC2626),
    ],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
}

/// Dynamic AppColors that automatically resolves to active theme (Dark Mode & Light Mode)
class AppColors {
  static bool get _isDark => ThemeController().isDarkMode;

  // Main Palette
  static Color get background => _isDark ? AppColorsDark.background : AppColorsLight.background;
  static Color get surface => _isDark ? AppColorsDark.surface : AppColorsLight.surface;
  static Color get card => _isDark ? AppColorsDark.card : AppColorsLight.card;
  static Color get cardElevated => _isDark ? AppColorsDark.cardElevated : AppColorsLight.cardElevated;
  static Color get border => _isDark ? AppColorsDark.border : AppColorsLight.border;
  static Color get borderLight => _isDark ? AppColorsDark.borderLight : AppColorsLight.borderLight;

  // Accent Colors
  static Color get primary => _isDark ? AppColorsDark.primary : AppColorsLight.primary;
  static Color get primaryLight => _isDark ? AppColorsDark.primaryLight : AppColorsLight.primaryLight;
  static Color get primaryDark => _isDark ? AppColorsDark.primaryDark : AppColorsLight.primaryDark;
  static Color get secondary => _isDark ? AppColorsDark.secondary : AppColorsLight.secondary;
  static Color get secondaryDark => _isDark ? AppColorsDark.secondaryDark : AppColorsLight.secondaryDark;
  static Color get accentIndigo => _isDark ? AppColorsDark.accentIndigo : AppColorsLight.accentIndigo;
  static Color get silver => _isDark ? AppColorsDark.silver : AppColorsLight.silver;
  static Color get gold => _isDark ? AppColorsDark.gold : AppColorsLight.gold;
  static Color get bronze => _isDark ? AppColorsDark.bronze : AppColorsLight.bronze;

  // Typography Colors
  static Color get text => _isDark ? AppColorsDark.text : AppColorsLight.text;
  static Color get secondaryText => _isDark ? AppColorsDark.secondaryText : AppColorsLight.secondaryText;
  static Color get mutedText => _isDark ? AppColorsDark.mutedText : AppColorsLight.mutedText;

  // Status Colors
  static Color get success => _isDark ? AppColorsDark.success : AppColorsLight.success;
  static Color get warning => _isDark ? AppColorsDark.warning : AppColorsLight.warning;
  static Color get error => _isDark ? AppColorsDark.error : AppColorsLight.error;
  static Color get info => _isDark ? AppColorsDark.info : AppColorsLight.info;

  // Gradients
  static LinearGradient get backgroundGradient => _isDark ? AppColorsDark.backgroundGradient : AppColorsLight.backgroundGradient;
  static LinearGradient get primaryGradient => _isDark ? AppColorsDark.primaryGradient : AppColorsLight.primaryGradient;
  static LinearGradient get cardGradient => _isDark ? AppColorsDark.cardGradient : AppColorsLight.cardGradient;
  static LinearGradient get metallicGradient => _isDark ? AppColorsDark.metallicGradient : AppColorsLight.cardGradient;
  static LinearGradient get cyanGradient => _isDark ? AppColorsDark.cyanGradient : AppColorsLight.cyanGradient;
  static LinearGradient get stopChargeGradient => _isDark ? AppColorsDark.stopChargeGradient : AppColorsLight.stopChargeGradient;
}

/// Build ChargeNexx Dark Theme
ThemeData buildDarkTheme() {
  return ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    scaffoldBackgroundColor: AppColorsDark.background,
    primaryColor: AppColorsDark.primary,
    colorScheme: const ColorScheme.dark(
      primary: AppColorsDark.primary,
      secondary: AppColorsDark.secondary,
      surface: AppColorsDark.card,
      onPrimary: Colors.white,
      onSecondary: Colors.white,
      onSurface: AppColorsDark.text,
      error: AppColorsDark.error,
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: AppColorsDark.background,
      elevation: 0,
      scrolledUnderElevation: 0,
      systemOverlayStyle: SystemUiOverlayStyle(
        statusBarColor: AppColorsDark.background,
        statusBarIconBrightness: Brightness.light,
        statusBarBrightness: Brightness.dark,
      ),
      iconTheme: IconThemeData(color: AppColorsDark.text),
      titleTextStyle: TextStyle(
        color: AppColorsDark.text,
        fontSize: 18,
        fontWeight: FontWeight.bold,
      ),
    ),
    cardTheme: CardThemeData(
      color: AppColorsDark.card,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: AppColorsDark.border, width: 1),
      ),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: AppColorsDark.primary,
        foregroundColor: Colors.white,
        elevation: 0,
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
        ),
        textStyle: const TextStyle(
          fontWeight: FontWeight.w800,
          fontSize: 15,
          letterSpacing: 0.5,
        ),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: AppColorsDark.text,
        side: BorderSide(color: AppColorsDark.border, width: 1.2),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
        ),
        textStyle: const TextStyle(
          fontWeight: FontWeight.w600,
          fontSize: 14,
        ),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: AppColorsDark.surface,
      hintStyle: TextStyle(color: AppColorsDark.mutedText, fontSize: 14),
      labelStyle: TextStyle(color: AppColorsDark.secondaryText, fontSize: 14),
      contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: AppColorsDark.border, width: 1.2),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: AppColorsDark.primary, width: 1.5),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: AppColorsDark.error, width: 1.2),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: AppColorsDark.error, width: 1.8),
      ),
    ),
    bottomNavigationBarTheme: const BottomNavigationBarThemeData(
      backgroundColor: AppColorsDark.background,
      selectedItemColor: AppColorsDark.primary,
      unselectedItemColor: AppColorsDark.secondaryText,
      type: BottomNavigationBarType.fixed,
      elevation: 0,
      selectedLabelStyle: TextStyle(fontWeight: FontWeight.w700, fontSize: 12),
      unselectedLabelStyle: TextStyle(fontWeight: FontWeight.w500, fontSize: 11),
    ),
    textTheme: GoogleFonts.plusJakartaSansTextTheme(
      const TextTheme(
        headlineLarge: TextStyle(color: AppColorsDark.text, fontWeight: FontWeight.w800, letterSpacing: -0.5),
        headlineMedium: TextStyle(color: AppColorsDark.text, fontWeight: FontWeight.w700, letterSpacing: -0.5),
        titleLarge: TextStyle(color: AppColorsDark.text, fontWeight: FontWeight.w700),
        titleMedium: TextStyle(color: AppColorsDark.text, fontWeight: FontWeight.w600),
        bodyLarge: TextStyle(color: AppColorsDark.text, fontSize: 15),
        bodyMedium: TextStyle(color: AppColorsDark.secondaryText, fontSize: 13),
        labelLarge: TextStyle(color: AppColorsDark.text, fontWeight: FontWeight.w700, fontSize: 14),
      ),
    ),
    dividerTheme: const DividerThemeData(
      color: AppColorsDark.border,
      thickness: 1,
      space: 1,
    ),
  );
}

/// Build ChargeNexx Light Theme (Daylight Emerald & Frost)
ThemeData buildLightTheme() {
  return ThemeData(
    useMaterial3: true,
    brightness: Brightness.light,
    scaffoldBackgroundColor: AppColorsLight.background,
    primaryColor: AppColorsLight.primary,
    colorScheme: const ColorScheme.light(
      primary: AppColorsLight.primary,
      secondary: AppColorsLight.secondary,
      surface: AppColorsLight.card,
      onPrimary: Colors.white,
      onSecondary: Colors.white,
      onSurface: AppColorsLight.text,
      error: AppColorsLight.error,
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: AppColorsLight.surface,
      elevation: 0,
      scrolledUnderElevation: 0,
      systemOverlayStyle: SystemUiOverlayStyle(
        statusBarColor: AppColorsLight.background,
        statusBarIconBrightness: Brightness.dark,
        statusBarBrightness: Brightness.light,
      ),
      iconTheme: IconThemeData(color: AppColorsLight.text),
      titleTextStyle: TextStyle(
        color: AppColorsLight.text,
        fontSize: 18,
        fontWeight: FontWeight.bold,
      ),
    ),
    cardTheme: CardThemeData(
      color: AppColorsLight.card,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: AppColorsLight.border, width: 1),
      ),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: AppColorsLight.primary,
        foregroundColor: Colors.white,
        elevation: 0,
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
        ),
        textStyle: const TextStyle(
          fontWeight: FontWeight.w800,
          fontSize: 15,
          letterSpacing: 0.5,
        ),
      ),
    ),
    bottomNavigationBarTheme: const BottomNavigationBarThemeData(
      backgroundColor: AppColorsLight.surface,
      selectedItemColor: AppColorsLight.primary,
      unselectedItemColor: AppColorsLight.secondaryText,
      type: BottomNavigationBarType.fixed,
      elevation: 4,
      selectedLabelStyle: TextStyle(fontWeight: FontWeight.w700, fontSize: 12),
      unselectedLabelStyle: TextStyle(fontWeight: FontWeight.w500, fontSize: 11),
    ),
    textTheme: GoogleFonts.plusJakartaSansTextTheme(
      const TextTheme(
        headlineLarge: TextStyle(color: AppColorsLight.text, fontWeight: FontWeight.w800, letterSpacing: -0.5),
        headlineMedium: TextStyle(color: AppColorsLight.text, fontWeight: FontWeight.w700, letterSpacing: -0.5),
        titleLarge: TextStyle(color: AppColorsLight.text, fontWeight: FontWeight.w700),
        titleMedium: TextStyle(color: AppColorsLight.text, fontWeight: FontWeight.w600),
        bodyLarge: TextStyle(color: AppColorsLight.text, fontSize: 15),
        bodyMedium: TextStyle(color: AppColorsLight.secondaryText, fontSize: 13),
        labelLarge: TextStyle(color: AppColorsLight.text, fontWeight: FontWeight.w700, fontSize: 14),
      ),
    ),
    dividerTheme: const DividerThemeData(
      color: AppColorsLight.border,
      thickness: 1,
      space: 1,
    ),
  );
}

/// Backwards compatibility helper
ThemeData buildAppTheme() => ThemeController().isDarkMode ? buildDarkTheme() : buildLightTheme();

/// Convenient context extension for adaptive theme values
extension ChargeNexxThemeExtension on BuildContext {
  bool get isDarkMode => Theme.of(this).brightness == Brightness.dark;
  Color get bg => isDarkMode ? AppColorsDark.background : AppColorsLight.background;
  Color get surface => isDarkMode ? AppColorsDark.surface : AppColorsLight.surface;
  Color get card => isDarkMode ? AppColorsDark.card : AppColorsLight.card;
  Color get cardElevated => isDarkMode ? AppColorsDark.cardElevated : AppColorsLight.cardElevated;
  Color get border => isDarkMode ? AppColorsDark.border : AppColorsLight.border;
  Color get textPrimary => isDarkMode ? AppColorsDark.text : AppColorsLight.text;
  Color get textSecondary => isDarkMode ? AppColorsDark.secondaryText : AppColorsLight.secondaryText;
  Color get textMuted => isDarkMode ? AppColorsDark.mutedText : AppColorsLight.mutedText;
  Color get brandPrimary => isDarkMode ? AppColorsDark.primary : AppColorsLight.primary;
  Color get brandSecondary => isDarkMode ? AppColorsDark.secondary : AppColorsLight.secondary;
  LinearGradient get primaryGrad => isDarkMode ? AppColorsDark.primaryGradient : AppColorsLight.primaryGradient;
  LinearGradient get cardGrad => isDarkMode ? AppColorsDark.cardGradient : AppColorsLight.cardGradient;
}
