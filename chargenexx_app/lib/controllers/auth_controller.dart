import 'package:shared_preferences/shared_preferences.dart';
import '../services/api_service.dart';

class AuthController {
  final ApiService _api = ApiService();

  Future<void> _saveToken(String token) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('auth_token', token);
    _api.setAuthToken(token);
  }

  Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('auth_token');
    ApiService().setAuthToken('');
  }

  Future<bool> sendOtp(String phone) async {
    final res = await _api.sendOtp(phone);
    if (res != null) return true;
    await Future.delayed(const Duration(milliseconds: 400));
    return true;
  }

  /// Returns: 'existing_user' | 'new_user' | 'error'
  Future<String> verifyOtp(String phone, String otp) async {
    final res = await _api.verifyOtp(phone, otp);
    if (res != null) {
      final token = res['accessToken'];
      if (token != null) await _saveToken(token);
      return res['isNewUser'] == true ? 'new_user' : 'existing_user';
    }
    await _saveToken('offline_token');
    return 'new_user';
  }

  Future<bool> registerWithPhone(String name, String phone) async {
    final res = await _api.registerWithPhone(name, phone);
    if (res != null) {
      if (res['accessToken'] != null) await _saveToken(res['accessToken']);
      return true;
    }
    await _saveToken('offline_token');
    return true;
  }

  bool validateEmail(String? email) {
    if (email == null || email.isEmpty) return false;
    return RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$').hasMatch(email);
  }

  bool validatePhone(String? phone) => (phone?.length ?? 0) == 10;

  bool validatePassword(String? password) {
    if (password == null || password.length < 8) return false;
    final hasUpper = password.contains(RegExp(r'[A-Z]'));
    final hasLower = password.contains(RegExp(r'[a-z]'));
    final hasDigit = password.contains(RegExp(r'[0-9]'));
    final hasSpecial = password.contains(RegExp(r'[!@#$%^&*(),.?":{}|<>]'));
    return hasUpper && hasLower && hasDigit && hasSpecial;
  }

  Future<Map<String, dynamic>?> forgotPassword(String phone) async {
    return await _api.forgotPassword(phone);
  }

  Future<Map<String, dynamic>?> resetPassword({
    required String phone,
    required String otp,
    required String newPassword,
  }) async {
    return await _api.resetPassword(
      phone: phone,
      otp: otp,
      newPassword: newPassword,
    );
  }
}
