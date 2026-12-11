import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'core/theme/app_theme.dart';
import 'views/splash/splash_screen.dart';
import 'views/onboarding/onboarding_screen.dart';
import 'views/login/login_screen.dart';
import 'views/login/signup_screen.dart';
import 'views/login/otp_screen.dart';
import 'views/login/forgot_password_screen.dart';
import 'views/home/home_screen.dart';
import 'services/api_service.dart';
import 'views/profile/settings_detail_screens.dart';
import 'views/wallet/wallet_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final prefs = await SharedPreferences.getInstance();
  ThemeController().applySavedTheme(prefs.getString('theme_mode'));
  final token = prefs.getString('auth_token');
  if (token != null && token.isNotEmpty) {
    ApiService().setAuthToken(token);
  }
  runApp(const ChargeNexxApp());
}

class ChargeNexxApp extends StatelessWidget {
  const ChargeNexxApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: ThemeController(),
      builder: (context, _) {
        return MaterialApp(
          title: 'Charge Nexx',
          debugShowCheckedModeBanner: false,
          builder: (context, child) {
            final isDark = ThemeController().isDarkMode;
            return AnnotatedRegion<SystemUiOverlayStyle>(
              value: SystemUiOverlayStyle(
                statusBarColor: AppColors.background,
                statusBarIconBrightness:
                    isDark ? Brightness.light : Brightness.dark,
                statusBarBrightness:
                    isDark ? Brightness.dark : Brightness.light,
              ),
              child: child ?? const SizedBox.shrink(),
            );
          },
          theme: buildLightTheme(),
          darkTheme: buildDarkTheme(),
          themeMode: ThemeController().themeMode,
          initialRoute: '/',
          routes: {
            '/': (context) => const SplashScreen(),
            '/onboarding': (context) => const OnboardingScreen(),
            '/login': (context) => const LoginScreen(),
            '/signup': (context) => const SignupScreen(),
            '/otp': (context) => const OtpScreen(),
            '/forgot_password': (context) => const ForgotPasswordScreen(),
            '/home': (context) => const HomeScreen(),
            '/add_vehicle': (context) => const AddVehicleScreen(isFromLogin: false),
            '/wallet': (context) => const WalletScreen(),
          },
        );
      },
    );
  }
}
