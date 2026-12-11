import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import '../models/vehicle_model.dart';

class ApiService {
  // Singleton
  static final ApiService _instance = ApiService._internal();
  factory ApiService() => _instance;
  ApiService._internal();

  // Live Backend URL
  static String baseUrl = 'https://api.chargenexx.com/api';

  static String get baseHost => 'https://api.chargenexx.com';

  static String resolveMediaUrl(String? path) {
    if (path == null || path.isEmpty) return '';
    if (path.startsWith('http://') || path.startsWith('https://')) return path;
    if (path.startsWith('/')) return '$baseHost$path';
    return '$baseHost/$path';
  }
  String? _authToken;
  String? lastError;

  void setAuthToken(String token) {
    _authToken = token;
  }

  Map<String, String> get _headers => {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
        if (_authToken != null) 'Authorization': 'Bearer $_authToken',
      };

  // ----------------------------------------------------
  // 1. AUTHENTICATION APIS
  // ----------------------------------------------------
  // ----------------------------------------------------
  // OTP AUTH APIS
  // ----------------------------------------------------
  Future<Map<String, dynamic>?> sendOtp(String phone) async {
    try {
      final res = await http
          .post(
            Uri.parse('$baseUrl/auth/user/send-otp'),
            headers: _headers,
            body: jsonEncode({'mobileNo': phone}),
          )
          .timeout(const Duration(seconds: 4));
      if (res.statusCode == 200 || res.statusCode == 201) return jsonDecode(res.body);
    } catch (e) {
      debugPrint('API sendOtp error: $e');
    }
    return null;
  }

  Future<Map<String, dynamic>?> verifyOtp(String phone, String otp) async {
    try {
      final res = await http
          .post(
            Uri.parse('$baseUrl/auth/user/login'),
            headers: _headers,
            body: jsonEncode({'mobileNo': phone, 'otp': otp}),
          )
          .timeout(const Duration(seconds: 4));
      if (res.statusCode == 200 || res.statusCode == 201) {
        final data = jsonDecode(res.body);
        final token = data['data']?['accessToken'];
        if (token != null) setAuthToken(token);
        return data['data'];
      }
    } catch (e) {
      debugPrint('API verifyOtp error: $e');
    }
    return null;
  }

  Future<Map<String, dynamic>?> registerWithPhone(String name, String phone) async {
    try {
      final res = await http
          .post(
            Uri.parse('$baseUrl/auth/user/register'),
            headers: _headers,
            body: jsonEncode({'mobileNo': phone, 'username': name}),
          )
          .timeout(const Duration(seconds: 4));
      if (res.statusCode == 200 || res.statusCode == 201) {
        final data = jsonDecode(res.body);
        final token = data['data']?['accessToken'];
        if (token != null) setAuthToken(token);
        return data['data'];
      }
    } catch (e) {
      debugPrint('API registerWithPhone error: $e');
    }
    return null;
  }

  Future<Map<String, dynamic>?> forgotPassword(String phone) async {
    try {
      final res = await http
          .post(
            Uri.parse('$baseUrl/auth/user/forgot-password'),
            headers: _headers,
            body: jsonEncode({'mobileNo': phone}),
          )
          .timeout(const Duration(seconds: 6));
      if (res.statusCode == 200 || res.statusCode == 201) return jsonDecode(res.body);
    } catch (e) {
      debugPrint('API forgotPassword error: $e');
    }
    return null;
  }

  Future<Map<String, dynamic>?> resetPassword({
    required String phone,
    required String otp,
    required String newPassword,
  }) async {
    try {
      final res = await http
          .post(
            Uri.parse('$baseUrl/auth/user/reset-password'),
            headers: _headers,
            body: jsonEncode({
              'mobileNo': phone,
              'otp': otp,
              'newPassword': newPassword,
            }),
          )
          .timeout(const Duration(seconds: 6));
      return jsonDecode(res.body);
    } catch (e) {
      debugPrint('API resetPassword error: $e');
    }
    return null;
  }

  Future<Map<String, dynamic>?> login(String email, String password) async {
    try {
      final res = await http
          .post(
            Uri.parse('$baseUrl/auth/login'),
            headers: _headers,
            body: jsonEncode({'email': email, 'password': password}),
          )
          .timeout(const Duration(seconds: 4));

      if (res.statusCode == 200 || res.statusCode == 201) {
        final data = jsonDecode(res.body);
        if (data['accessToken'] != null) {
          setAuthToken(data['accessToken']);
        }
        return data;
      }
    } catch (e) {
      debugPrint('API login error: $e');
    }
    return null;
  }

  Future<Map<String, dynamic>?> register(String name, String email, String password) async {
    try {
      final res = await http
          .post(
            Uri.parse('$baseUrl/auth/register'),
            headers: _headers,
            body: jsonEncode({'username': name, 'email': email, 'password': password}),
          )
          .timeout(const Duration(seconds: 4));

      if (res.statusCode == 200 || res.statusCode == 201) {
        return jsonDecode(res.body);
      }
    } catch (e) {
      debugPrint('API register error: $e');
    }
    return null;
  }

  // ----------------------------------------------------
  // 2. LOCATION APIS
  // ----------------------------------------------------
  Future<bool> updateLocation({
    required double latitude,
    required double longitude,
    String? city,
    String? state,
    String? address,
  }) async {
    try {
      final res = await http
          .post(
            Uri.parse('$baseUrl/location/update'),
            headers: _headers,
            body: jsonEncode({
              'latitude': latitude,
              'longitude': longitude,
              'city': city,
              'state': state,
              'address': address,
            }),
          )
          .timeout(const Duration(seconds: 4));

      return res.statusCode == 200 || res.statusCode == 201;
    } catch (e) {
      debugPrint('API updateLocation error: $e');
      return false;
    }
  }

  // ----------------------------------------------------
  // 3. VEHICLE MASTER & FLEET APIS
  // ----------------------------------------------------
  Future<List<UserVehicle>?> getUserVehicles() async {
    try {
      final res = await http
          .get(Uri.parse('$baseUrl/vehicles/my-vehicles'), headers: _headers)
          .timeout(const Duration(seconds: 4));

      if (res.statusCode == 200) {
        final body = jsonDecode(res.body);
        if (body['success'] == true && body['data'] is List) {
          final List list = body['data'];
          return list.map((item) {
            return UserVehicle(
              id: item['id'] is int ? item['id'] : (int.tryParse(item['id']?.toString() ?? '') ?? 1),
              vehicleTypeId: item['vehicleTypeId'] is int
                  ? item['vehicleTypeId']
                  : (int.tryParse(item['vehicleTypeId']?.toString() ?? '') ?? 1),
              brandId: item['brandId'] is int
                  ? item['brandId']
                  : (int.tryParse(item['brandId']?.toString() ?? '') ?? 1),
              modelId: item['modelId'] == null
                  ? null
                  : (item['modelId'] is int
                      ? item['modelId']
                      : int.tryParse(item['modelId'].toString())),
              vehicleName: item['vehicleName']?.toString() ?? 'EV Vehicle',
              variant: item['variant']?.toString() ?? 'Standard',
              registrationNumber: item['registrationNumber']?.toString() ?? '',
              batteryCapacity: double.tryParse(item['batteryCapacity']?.toString() ?? '') ?? 40.5,
              connectorType: item['connectorType']?.toString() ?? 'CCS2',
              acCharging: item['acCharging'] ?? true,
              dcCharging: item['dcCharging'] ?? true,
              maxDcPowerKw: double.tryParse(item['maxDcPowerKw']?.toString() ?? '') ?? 50.0,
              isPrimary: item['isPrimary'] ?? false,
            );
          }).toList();
        }
      }
    } catch (e) {
      debugPrint('API getUserVehicles error: $e');
    }
    return null;
  }

  Future<UserVehicle?> addUserVehicle(UserVehicle v) async {
    lastError = null;
    try {
      final res = await http
          .post(
            Uri.parse('$baseUrl/vehicles/my-vehicles'),
            headers: _headers,
            body: jsonEncode({
              'vehicleTypeId': v.vehicleTypeId,
              'brandId': v.brandId,
              'modelId': v.modelId,
              'vehicleName': v.vehicleName,
              'variant': v.variant,
              'registrationNumber': v.registrationNumber,
              'batteryCapacity': v.batteryCapacity,
              'connectorType': v.connectorType,
              'acCharging': v.acCharging,
              'dcCharging': v.dcCharging,
              'maxDcPowerKw': v.maxDcPowerKw,
              'isPrimary': v.isPrimary,
            }),
          )
          .timeout(const Duration(seconds: 8));
      if (res.statusCode == 200 || res.statusCode == 201) {
        final body = jsonDecode(res.body);
        final item = body['data'];
        return UserVehicle(
          id: item['id'] is int ? item['id'] : (int.tryParse(item['id']?.toString() ?? '') ?? 0),
          vehicleTypeId: item['vehicleTypeId'] is int
              ? item['vehicleTypeId']
              : (int.tryParse(item['vehicleTypeId']?.toString() ?? '') ?? 1),
          brandId: item['brandId'] is int
              ? item['brandId']
              : (int.tryParse(item['brandId']?.toString() ?? '') ?? 1),
          modelId: item['modelId'] == null
              ? null
              : (item['modelId'] is int
                  ? item['modelId']
                  : int.tryParse(item['modelId'].toString())),
          vehicleName: item['vehicleName']?.toString() ?? v.vehicleName,
          variant: item['variant']?.toString() ?? '',
          registrationNumber: item['registrationNumber']?.toString() ?? '',
          batteryCapacity: double.tryParse(item['batteryCapacity']?.toString() ?? '') ?? v.batteryCapacity,
          connectorType: item['connectorType']?.toString() ?? v.connectorType,
          acCharging: item['acCharging'] ?? v.acCharging,
          dcCharging: item['dcCharging'] ?? v.dcCharging,
          maxDcPowerKw: double.tryParse(item['maxDcPowerKw']?.toString() ?? '') ?? v.maxDcPowerKw,
          isPrimary: item['isPrimary'] ?? false,
        );
      } else {
        try {
          final errBody = jsonDecode(res.body);
          lastError = errBody['message']?.toString() ?? 'Error ${res.statusCode}';
        } catch (_) {
          lastError = 'HTTP ${res.statusCode}';
        }
        debugPrint('API addUserVehicle failed (${res.statusCode}): $lastError');
      }
    } catch (e) {
      lastError = 'Network error: $e';
      debugPrint('API addUserVehicle error: $e');
    }
    return null;
  }

  Future<bool> deleteUserVehicle(int vehicleId) async {
    try {
      final res = await http
          .delete(Uri.parse('$baseUrl/vehicles/my-vehicles/$vehicleId'), headers: _headers)
          .timeout(const Duration(seconds: 8));
      return res.statusCode == 200 || res.statusCode == 201;
    } catch (e) {
      debugPrint('API deleteUserVehicle error: $e');
      return false;
    }
  }

  Future<bool> setPrimaryVehicle(int vehicleId) async {
    try {
      final res = await http
          .patch(Uri.parse('$baseUrl/vehicles/my-vehicles/$vehicleId/primary'), headers: _headers)
          .timeout(const Duration(seconds: 8));
      return res.statusCode == 200 || res.statusCode == 201;
    } catch (e) {
      debugPrint('API setPrimaryVehicle error: $e');
      return false;
    }
  }

  Future<Map<String, dynamic>?> getProfile() async {
    try {
      final res = await http
          .get(Uri.parse('$baseUrl/user/me'), headers: _headers)
          .timeout(const Duration(seconds: 4));
      if (res.statusCode == 200) return jsonDecode(res.body);
    } catch (e) {
      debugPrint('API getProfile error: $e');
    }
    return null;
  }

  Future<Map<String, dynamic>?> updateProfile({
    String? username,
    String? avatar,
    String? mobileNo,
  }) async {
    try {
      final body = <String, dynamic>{
        'username': ?username,
        'avatar': ?avatar,
        'mobileNo': ?mobileNo,
      };
      final res = await http
          .put(
            Uri.parse('$baseUrl/user/me'),
            headers: _headers,
            body: jsonEncode(body),
          )
          .timeout(const Duration(seconds: 8));
      if (res.statusCode == 200) return jsonDecode(res.body);
    } catch (e) {
      debugPrint('API updateProfile error: $e');
    }
    return null;
  }

  Future<String?> uploadFile(String filePath) async {
    try {
      final uri = Uri.parse('$baseUrl/files/upload');
      final request = http.MultipartRequest('POST', uri);
      if (_authToken != null) {
        request.headers['Authorization'] = 'Bearer $_authToken';
      }
      request.files.add(await http.MultipartFile.fromPath('file', filePath));
      final streamedRes = await request.send().timeout(const Duration(seconds: 20));
      final res = await http.Response.fromStream(streamedRes);
      if (res.statusCode == 200 || res.statusCode == 201) {
        final data = jsonDecode(res.body);
        final files = data['files'] as List? ?? [];
        if (files.isNotEmpty) {
          return files.first['url']?.toString();
        }
      }
    } catch (e) {
      debugPrint('API uploadFile error: $e');
    }
    return null;
  }

  // ----------------------------------------------------
  // 4. WALLET APIS
  // ----------------------------------------------------
  Future<Map<String, dynamic>?> getWalletBalance() async {
    try {
      final res = await http
          .get(Uri.parse('$baseUrl/wallet/balance'), headers: _headers)
          .timeout(const Duration(seconds: 4));
      if (res.statusCode == 200) return jsonDecode(res.body);
    } catch (e) {
      debugPrint('API getWalletBalance error: $e');
    }
    return null;
  }

  Future<Map<String, dynamic>?> getWalletTransactions({int page = 1, int limit = 15}) async {
    try {
      final uri = Uri.parse('$baseUrl/wallet/transactions')
          .replace(queryParameters: {'page': '$page', 'limit': '$limit'});
      final res = await http.get(uri, headers: _headers).timeout(const Duration(seconds: 4));
      if (res.statusCode == 200) return jsonDecode(res.body);
    } catch (e) {
      debugPrint('API getWalletTransactions error: $e');
    }
    return null;
  }

  Future<Map<String, dynamic>?> createRazorpayOrder(double amount) async {
    try {
      final res = await http
          .post(
            Uri.parse('$baseUrl/wallet/add-money/create-order'),
            headers: _headers,
            body: jsonEncode({'amount': amount}),
          )
          .timeout(const Duration(seconds: 8));
      if (res.statusCode == 200 || res.statusCode == 201) return jsonDecode(res.body);
    } catch (e) {
      debugPrint('API createRazorpayOrder error: $e');
    }
    return null;
  }

  Future<Map<String, dynamic>?> submitTopupRequest({
    required double amount,
    required String upiTransactionId,
    String? screenshotUrl,
    String? userNotes,
  }) async {
    try {
      final res = await http
          .post(
            Uri.parse('$baseUrl/wallet/topup-requests'),
            headers: _headers,
            body: jsonEncode({
              'amount': amount,
              'upiTransactionId': upiTransactionId,
              'screenshotUrl': ?screenshotUrl,
              'userNotes': ?userNotes,
            }),
          )
          .timeout(const Duration(seconds: 10));
      return jsonDecode(res.body);
    } catch (e) {
      debugPrint('API submitTopupRequest error: $e');
    }
    return null;
  }

  Future<Map<String, dynamic>?> getMyTopupRequests() async {
    try {
      final res = await http
          .get(Uri.parse('$baseUrl/wallet/topup-requests/my'), headers: _headers)
          .timeout(const Duration(seconds: 5));
      if (res.statusCode == 200) return jsonDecode(res.body);
    } catch (e) {
      debugPrint('API getMyTopupRequests error: $e');
    }
    return null;
  }

  Future<Map<String, dynamic>?> getAdminTopupRequests({String? status}) async {
    try {
      final uri = Uri.parse('$baseUrl/wallet/topup-requests/admin').replace(
        queryParameters: status != null ? {'status': status} : null,
      );
      final res = await http.get(uri, headers: _headers).timeout(const Duration(seconds: 5));
      if (res.statusCode == 200) return jsonDecode(res.body);
    } catch (e) {
      debugPrint('API getAdminTopupRequests error: $e');
    }
    return null;
  }

  Future<Map<String, dynamic>?> approveTopupRequest(int requestId) async {
    try {
      final res = await http
          .post(Uri.parse('$baseUrl/wallet/topup-requests/$requestId/approve'), headers: _headers)
          .timeout(const Duration(seconds: 8));
      return jsonDecode(res.body);
    } catch (e) {
      debugPrint('API approveTopupRequest error: $e');
    }
    return null;
  }

  Future<Map<String, dynamic>?> rejectTopupRequest(int requestId, {String? reason}) async {
    try {
      final res = await http
          .post(
            Uri.parse('$baseUrl/wallet/topup-requests/$requestId/reject'),
            headers: _headers,
            body: jsonEncode({'rejectionReason': ?reason}),
          )
          .timeout(const Duration(seconds: 8));
      return jsonDecode(res.body);
    } catch (e) {
      debugPrint('API rejectTopupRequest error: $e');
    }
    return null;
  }

  // ----------------------------------------------------
  // 5. CHARGING STATIONS APIS
  // ----------------------------------------------------
  Future<Map<String, dynamic>?> getStationDetail(String stationId, {int? vehicleId}) async {
    try {
      final uri = Uri.parse('$baseUrl/charging-stations/$stationId').replace(
        queryParameters: vehicleId != null ? {'vehicleId': '$vehicleId'} : null,
      );
      final res = await http.get(uri, headers: _headers).timeout(const Duration(seconds: 6));
      if (res.statusCode == 200) return jsonDecode(res.body);
    } catch (e) {
      debugPrint('API getStationDetail error: $e');
    }
    return null;
  }

  Future<Map<String, dynamic>?> searchNearbyStations({
    required double latitude,
    required double longitude,
    int? vehicleId,
    double radius = 25.0,
  }) async {
    try {
      final uri = Uri.parse('$baseUrl/charging-stations/nearby').replace(
        queryParameters: {
          'latitude': latitude.toString(),
          'longitude': longitude.toString(),
          if (vehicleId != null) 'vehicleId': vehicleId.toString(),
          'radius': radius.toString(),
        },
      );

      final res = await http.get(uri, headers: _headers).timeout(const Duration(seconds: 4));

      if (res.statusCode == 200) {
        return jsonDecode(res.body);
      }
    } catch (e) {
      debugPrint('API searchNearbyStations error: $e');
    }
    return null;
  }

  // ----------------------------------------------------
  // 6. CHARGING SESSION APIS
  // ----------------------------------------------------
  Future<Map<String, dynamic>?> startChargingSession({
    required String chargerCodeOrId,
    int? vehicleId,
    int? currentSoc,
    int? targetSoc,
  }) async {
    try {
      final res = await http
          .post(
            Uri.parse('$baseUrl/charging-sessions/start'),
            headers: _headers,
            body: jsonEncode({
              'chargerCodeOrId': chargerCodeOrId,
              'vehicleId': ?vehicleId,
              'currentSoc': ?currentSoc,
              'targetSoc': ?targetSoc,
            }),
          )
          .timeout(const Duration(seconds: 10));
      return jsonDecode(res.body);
    } catch (e) {
      debugPrint('API startChargingSession error: $e');
    }
    return null;
  }

  Future<Map<String, dynamic>?> getLiveChargingSession() async {
    try {
      final res = await http
          .get(Uri.parse('$baseUrl/charging-sessions/live'), headers: _headers)
          .timeout(const Duration(seconds: 6));
      if (res.statusCode == 200) return jsonDecode(res.body);
    } catch (e) {
      debugPrint('API getLiveChargingSession error: $e');
    }
    return null;
  }

  Future<Map<String, dynamic>?> stopChargingSession() async {
    try {
      final res = await http
          .post(
            Uri.parse('$baseUrl/charging-sessions/stop'),
            headers: _headers,
            body: jsonEncode({'reason': 'USER_STOPPED'}),
          )
          .timeout(const Duration(seconds: 10));
      return jsonDecode(res.body);
    } catch (e) {
      debugPrint('API stopChargingSession error: $e');
    }
    return null;
  }

  Future<Map<String, dynamic>?> getChargingHistory({int page = 1, int limit = 20}) async {
    try {
      final uri = Uri.parse('$baseUrl/charging-sessions/history')
          .replace(queryParameters: {'page': '$page', 'limit': '$limit'});
      final res = await http.get(uri, headers: _headers).timeout(const Duration(seconds: 6));
      if (res.statusCode == 200) return jsonDecode(res.body);
    } catch (e) {
      debugPrint('API getChargingHistory error: $e');
    }
    return null;
  }

  // ----------------------------------------------------
  // 7. NOTIFICATION APIS
  // ----------------------------------------------------
  Future<Map<String, dynamic>?> getNotifications({int page = 1, int limit = 20}) async {
    try {
      final uri = Uri.parse('$baseUrl/notifications')
          .replace(queryParameters: {'page': '$page', 'limit': '$limit'});
      final res = await http.get(uri, headers: _headers).timeout(const Duration(seconds: 6));
      if (res.statusCode == 200) return jsonDecode(res.body);
    } catch (e) {
      debugPrint('API getNotifications error: $e');
    }
    return null;
  }

  Future<Map<String, dynamic>?> getUnreadCount() async {
    try {
      final res = await http
          .get(Uri.parse('$baseUrl/notifications/unread-count'), headers: _headers)
          .timeout(const Duration(seconds: 4));
      if (res.statusCode == 200) return jsonDecode(res.body);
    } catch (e) {
      debugPrint('API getUnreadCount error: $e');
    }
    return null;
  }

  Future<bool> markNotificationRead(int id) async {
    try {
      final res = await http
          .patch(Uri.parse('$baseUrl/notifications/$id/read'), headers: _headers)
          .timeout(const Duration(seconds: 4));
      return res.statusCode == 200;
    } catch (e) {
      debugPrint('API markNotificationRead error: $e');
    }
    return false;
  }

  Future<bool> markAllNotificationsRead() async {
    try {
      final res = await http
          .patch(Uri.parse('$baseUrl/notifications/read-all'), headers: _headers)
          .timeout(const Duration(seconds: 4));
      return res.statusCode == 200;
    } catch (e) {
      debugPrint('API markAllNotificationsRead error: $e');
    }
    return false;
  }

  // ----------------------------------------------------
  // 8. REVIEW APIS
  // ----------------------------------------------------
  Future<Map<String, dynamic>?> getStationReviews(String stationId, {int page = 1, int limit = 10}) async {
    try {
      final uri = Uri.parse('$baseUrl/reviews/station/$stationId')
          .replace(queryParameters: {'page': '$page', 'limit': '$limit'});
      final res = await http.get(uri, headers: _headers).timeout(const Duration(seconds: 6));
      if (res.statusCode == 200) return jsonDecode(res.body);
    } catch (e) {
      debugPrint('API getStationReviews error: $e');
    }
    return null;
  }

  Future<Map<String, dynamic>?> submitReview(String stationId, {required int rating, String? comment}) async {
    try {
      final res = await http
          .post(
            Uri.parse('$baseUrl/reviews/station/$stationId'),
            headers: _headers,
            body: jsonEncode({
              'rating': rating,
              if (comment != null && comment.isNotEmpty) 'comment': comment,
            }),
          )
          .timeout(const Duration(seconds: 8));
      return jsonDecode(res.body);
    } catch (e) {
      debugPrint('API submitReview error: $e');
    }
    return null;
  }

  // ----------------------------------------------------
  // 9. BOOKING APIS
  // ----------------------------------------------------
  Future<Map<String, dynamic>?> createBooking({
    required String stationId,
    required String chargerId,
    required String bookingDate,
    required String startTime,
    required String endTime,
    int? vehicleId,
    int? durationMinutes,
  }) async {
    try {
      final res = await http
          .post(
            Uri.parse('$baseUrl/bookings'),
            headers: _headers,
            body: jsonEncode({
              'stationId': stationId,
              'chargerId': chargerId,
              'bookingDate': bookingDate,
              'startTime': startTime,
              'endTime': endTime,
              'vehicleId': ?vehicleId,
              'durationMinutes': ?durationMinutes,
            }),
          )
          .timeout(const Duration(seconds: 10));
      return jsonDecode(res.body);
    } catch (e) {
      debugPrint('API createBooking error: $e');
    }
    return null;
  }

  Future<Map<String, dynamic>?> getMyBookings({int page = 1, int limit = 20}) async {
    try {
      final uri = Uri.parse('$baseUrl/bookings/my-bookings')
          .replace(queryParameters: {'page': '$page', 'limit': '$limit'});
      final res = await http.get(uri, headers: _headers).timeout(const Duration(seconds: 6));
      if (res.statusCode == 200) return jsonDecode(res.body);
    } catch (e) {
      debugPrint('API getMyBookings error: $e');
    }
    return null;
  }

  Future<Map<String, dynamic>?> cancelBooking(String bookingId, {String? reason}) async {
    try {
      final res = await http
          .post(
            Uri.parse('$baseUrl/bookings/$bookingId/cancel'),
            headers: _headers,
            body: jsonEncode({'reason': ?reason}),
          )
          .timeout(const Duration(seconds: 8));
      return jsonDecode(res.body);
    } catch (e) {
      debugPrint('API cancelBooking error: $e');
    }
    return null;
  }

  // ----------------------------------------------------
  // 10. FAVORITE STATIONS APIS
  // ----------------------------------------------------
  Future<Map<String, dynamic>?> toggleFavoriteStation(String stationId) async {
    try {
      final res = await http
          .post(Uri.parse('$baseUrl/charging-stations/$stationId/favorite'), headers: _headers)
          .timeout(const Duration(seconds: 6));
      if (res.statusCode == 200 || res.statusCode == 201) return jsonDecode(res.body);
    } catch (e) {
      debugPrint('API toggleFavoriteStation error: $e');
    }
    return null;
  }

  Future<Map<String, dynamic>?> getMyFavoriteStations() async {
    try {
      final res = await http
          .get(Uri.parse('$baseUrl/charging-stations/favorites/my'), headers: _headers)
          .timeout(const Duration(seconds: 6));
      if (res.statusCode == 200) return jsonDecode(res.body);
    } catch (e) {
      debugPrint('API getMyFavoriteStations error: $e');
    }
    return null;
  }

  Future<bool> isStationFavorited(String stationId) async {
    final res = await getMyFavoriteStations();
    if (res != null && res['data'] is List) {
      final list = res['data'] as List;
      return list.any((s) => s['id']?.toString() == stationId);
    }
    return false;
  }
}
