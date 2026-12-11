import 'package:shared_preferences/shared_preferences.dart';

Future<Map<String, String>> authHeaders() async {
  final preferences = await SharedPreferences.getInstance();
  final token = preferences.getString('auth_token');

  return {
    'Content-Type': 'application/json',
    if (token != null && token.isNotEmpty) 'Authorization': 'Bearer $token',
  };
}
