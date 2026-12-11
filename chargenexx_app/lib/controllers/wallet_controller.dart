import 'package:flutter/material.dart';
import '../services/api_service.dart';

class WalletTransaction {
  final int id;
  final String transactionType; // CREDIT / DEBIT
  final String source;
  final double amount;
  final double balanceAfter;
  final String description;
  final String createdAt;

  WalletTransaction({
    required this.id,
    required this.transactionType,
    required this.source,
    required this.amount,
    required this.balanceAfter,
    required this.description,
    required this.createdAt,
  });

  factory WalletTransaction.fromJson(Map<String, dynamic> j) => WalletTransaction(
        id: j['id'] is int ? j['id'] : (int.tryParse(j['id']?.toString() ?? '') ?? 0),
        transactionType: j['transactionType']?.toString() ?? 'CREDIT',
        source: j['source']?.toString() ?? '',
        amount: double.tryParse(j['amount']?.toString() ?? '') ?? 0.0,
        balanceAfter: double.tryParse(j['balanceAfter']?.toString() ?? '') ?? 0.0,
        description: j['description']?.toString() ?? '',
        createdAt: j['createdAt']?.toString() ?? '',
      );
}

class WalletTopupRequestItem {
  final int id;
  final int userId;
  final String? userName;
  final String? userMobile;
  final double amount;
  final String upiTransactionId;
  final String? screenshotUrl;
  final String status; // PENDING, APPROVED, REJECTED
  final String? userNotes;
  final String? rejectionReason;
  final String createdAt;

  WalletTopupRequestItem({
    required this.id,
    required this.userId,
    this.userName,
    this.userMobile,
    required this.amount,
    required this.upiTransactionId,
    this.screenshotUrl,
    required this.status,
    this.userNotes,
    this.rejectionReason,
    required this.createdAt,
  });

  factory WalletTopupRequestItem.fromJson(Map<String, dynamic> j) => WalletTopupRequestItem(
        id: j['id'] is int ? j['id'] : (int.tryParse(j['id']?.toString() ?? '') ?? 0),
        userId: j['userId'] is int ? j['userId'] : (int.tryParse(j['userId']?.toString() ?? '') ?? 0),
        userName: j['userName']?.toString(),
        userMobile: j['userMobile']?.toString(),
        amount: double.tryParse(j['amount']?.toString() ?? '') ?? 0.0,
        upiTransactionId: j['upiTransactionId']?.toString() ?? '',
        screenshotUrl: j['screenshotUrl']?.toString(),
        status: (j['status']?.toString() ?? 'PENDING').toUpperCase(),
        userNotes: j['userNotes']?.toString(),
        rejectionReason: j['rejectionReason']?.toString(),
        createdAt: j['createdAt']?.toString() ?? '',
      );
}

class WalletController extends ChangeNotifier {
  static final WalletController _instance = WalletController._internal();
  factory WalletController() => _instance;
  WalletController._internal();

  final ApiService _api = ApiService();

  double balance = 0.0;
  String currency = 'INR';
  String status = 'active';
  List<WalletTransaction> transactions = [];
  bool isLoading = false;
  bool isTxLoading = false;
  String? error;

  // Offline Top-up Requests state
  List<WalletTopupRequestItem> topupRequests = [];
  bool isTopupLoading = false;

  // Admin Top-up Requests state
  List<WalletTopupRequestItem> adminTopupRequests = [];
  bool isAdminTopupLoading = false;

  // total pages from meta
  int totalPages = 1;
  int currentPage = 1;

  Future<void> fetchBalance() async {
    isLoading = true;
    error = null;
    notifyListeners();

    final res = await _api.getWalletBalance();
    if (res != null && res['success'] == true) {
      final d = res['data'];
      balance = double.tryParse(d['balance']?.toString() ?? '') ?? 0.0;
      currency = d['currency']?.toString() ?? 'INR';
      status = d['status']?.toString() ?? 'active';
      final recent = d['recentTransactions'] as List? ?? [];
      transactions = recent.map((t) => WalletTransaction.fromJson(t)).toList();
    } else {
      error = 'Failed to load wallet';
    }

    isLoading = false;
    notifyListeners();
  }

  Future<void> fetchTransactions({int page = 1}) async {
    isTxLoading = true;
    notifyListeners();

    final res = await _api.getWalletTransactions(page: page, limit: 15);
    if (res != null && res['success'] == true) {
      final list = res['data'] as List? ?? [];
      if (page == 1) {
        transactions = list.map((t) => WalletTransaction.fromJson(t)).toList();
      } else {
        transactions.addAll(list.map((t) => WalletTransaction.fromJson(t)));
      }
      final meta = res['meta'];
      totalPages = meta?['totalPages'] ?? 1;
      currentPage = page;
    }

    isTxLoading = false;
    notifyListeners();
  }

  Future<void> fetchMyTopupRequests() async {
    isTopupLoading = true;
    notifyListeners();

    final res = await _api.getMyTopupRequests();
    if (res != null && res['success'] == true) {
      final list = res['data'] as List? ?? [];
      topupRequests = list.map((item) => WalletTopupRequestItem.fromJson(item)).toList();
    }

    isTopupLoading = false;
    notifyListeners();
  }

  Future<Map<String, dynamic>?> submitTopupRequest({
    required double amount,
    required String upiTransactionId,
    String? screenshotUrl,
    String? userNotes,
  }) async {
    final res = await _api.submitTopupRequest(
      amount: amount,
      upiTransactionId: upiTransactionId,
      screenshotUrl: screenshotUrl,
      userNotes: userNotes,
    );

    if (res != null && res['success'] == true) {
      await fetchMyTopupRequests();
    }
    return res;
  }

  Future<void> fetchAdminTopupRequests({String? status}) async {
    isAdminTopupLoading = true;
    notifyListeners();

    final res = await _api.getAdminTopupRequests(status: status);
    if (res != null && res['success'] == true) {
      final list = res['data'] as List? ?? [];
      adminTopupRequests = list.map((item) => WalletTopupRequestItem.fromJson(item)).toList();
    }

    isAdminTopupLoading = false;
    notifyListeners();
  }

  Future<bool> approveTopup(int requestId) async {
    final res = await _api.approveTopupRequest(requestId);
    if (res != null && res['success'] == true) {
      await fetchBalance();
      await fetchAdminTopupRequests();
      await fetchMyTopupRequests();
      return true;
    }
    return false;
  }

  Future<bool> rejectTopup(int requestId, {String? reason}) async {
    final res = await _api.rejectTopupRequest(requestId, reason: reason);
    if (res != null && res['success'] == true) {
      await fetchAdminTopupRequests();
      await fetchMyTopupRequests();
      return true;
    }
    return false;
  }

  Future<Map<String, dynamic>?> createOrder(double amount) async {
    final res = await _api.createRazorpayOrder(amount);
    if (res != null && res['success'] == true) return res['data'];
    return null;
  }
}
