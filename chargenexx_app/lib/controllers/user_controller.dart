import 'package:flutter/material.dart';
import '../services/api_service.dart';

class UserController extends ChangeNotifier {
  static final UserController _instance = UserController._internal();
  factory UserController() => _instance;
  UserController._internal();

  final ApiService _api = ApiService();

  int? id;
  String username = '';
  String mobileNo = '';
  String? avatar;
  bool isLoading = false;
  bool isUpdating = false;
  String? error;

  bool isUploadingAvatar = false;

  // Resolved Avatar URL (Full backend endpoint)
  String? get avatarUrl => avatar != null && avatar!.isNotEmpty ? ApiService.resolveMediaUrl(avatar) : null;

  // Initials for avatar placeholder
  String get initials {
    final parts = username.trim().split(' ');
    if (parts.length >= 2 && parts[0].isNotEmpty && parts[1].isNotEmpty) {
      return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    }
    if (username.isNotEmpty) {
      return username.substring(0, username.length >= 2 ? 2 : 1).toUpperCase();
    }
    return 'U';
  }

  Future<void> fetchProfile() async {
    isLoading = true;
    error = null;
    notifyListeners();

    final res = await _api.getProfile();
    if (res != null && res['success'] == true) {
      final d = res['data'];
      id = d['id'] is int ? d['id'] : int.tryParse(d['id']?.toString() ?? '');
      username = d['username']?.toString() ?? '';
      mobileNo = d['mobileNo']?.toString() ?? '';
      avatar = d['avatar']?.toString();
    } else {
      error = 'Failed to load profile';
    }

    isLoading = false;
    notifyListeners();
  }

  Future<bool> updateProfile({String? name, String? avatarUrl, String? phone}) async {
    isUpdating = true;
    notifyListeners();

    final res = await _api.updateProfile(
      username: name?.trim(),
      avatar: avatarUrl,
      mobileNo: phone?.trim(),
    );
    bool success = false;

    if (res != null && res['success'] == true) {
      final d = res['data'];
      if (d != null) {
        if (d['username'] != null) username = d['username'].toString();
        if (d['mobileNo'] != null) mobileNo = d['mobileNo'].toString();
        if (d['avatar'] != null) avatar = d['avatar'].toString();
      }
      success = true;
    }

    isUpdating = false;
    notifyListeners();
    return success;
  }

  Future<bool> uploadAvatar(String localFilePath) async {
    isUploadingAvatar = true;
    notifyListeners();

    final uploadedUrl = await _api.uploadFile(localFilePath);
    bool success = false;

    if (uploadedUrl != null && uploadedUrl.isNotEmpty) {
      success = await updateProfile(avatarUrl: uploadedUrl);
    }

    isUploadingAvatar = false;
    notifyListeners();
    return success;
  }
}
