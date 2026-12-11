import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class SendOtp extends StatefulWidget {
  const SendOtp({super.key});

  @override
  State<SendOtp> createState() => _SendOtp();
}

class _SendOtp extends State<SendOtp> {
  // Controllers
  final _mobileNoController = TextEditingController();
  final _otpController = TextEditingController();

  // API Base URL
  static const String baseUrl = 'https://api.pujapathsanskar.com';

  // Variables
  bool _otpSent = false;
  bool _isLoading = false;

  String? _errorMessage;
  String? _successMessage;

  @override
  void dispose() {
    _mobileNoController.dispose();
    _otpController.dispose();
    super.dispose();
  }

  // ================= SEND OTP =================

  Future<void> _sendotp() async {
    final mobile = _mobileNoController.text.trim();

    // Mobile Validation
    if (!RegExp(r'^[0-9]{10}$').hasMatch(mobile)) {
      setState(() {
        _errorMessage = 'Please enter valid mobile number';
        _successMessage = null;
      });
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
      _successMessage = null;
    });

    try {
      final response = await http
          .post(
            Uri.parse('$baseUrl/api/users/send-otp'),

            headers: const {
              'Content-Type': 'application/json',
              'Accept': 'application/json',
            },

            body: jsonEncode({'mobile': mobile}),
          )
          .timeout(const Duration(seconds: 30));

      debugPrint('Send OTP Status: ${response.statusCode}');

      final decoded = jsonDecode(response.body);

      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw Exception(
          decoded is Map
              ? decoded['message'] ?? 'OTP sending failed'
              : 'OTP sending failed',
        );
      }

      if (decoded is! Map<String, dynamic>) {
        throw Exception('Invalid API response');
      }

      if (decoded['success'] != true) {
        throw Exception(decoded['message'] ?? 'OTP sending failed');
      }

      if (!mounted) return;

      setState(() {
        _otpSent = true;
        _successMessage = 'OTP sent successfully';
        _errorMessage = null;
      });

      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('OTP sent successfully')));
    } catch (e) {
      debugPrint('SEND OTP ERROR: $e');

      if (!mounted) return;

      final errorText = e.toString().replaceFirst('Exception: ', '');

      setState(() {
        _errorMessage = errorText;
        _successMessage = null;
      });

      final retry = await showDialog<bool>(
        context: context,
        builder: (dialogContext) {
          return AlertDialog(
            title: const Text('Something went wrong'),

            content: Text(
              'please check your internet connection 🤣🤣\n\n$errorText',
            ),

            actions: [
              TextButton(
                onPressed: () {
                  Navigator.pop(dialogContext, false);
                },
                child: const Text('Close'),
              ),

              TextButton(
                onPressed: () {
                  Navigator.pop(dialogContext, true);
                },
                child: const Text('Try Again'),
              ),
            ],
          );
        },
      );

      if (retry == true && mounted) {
        await _sendotp();
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  // ================= VERIFY OTP =================

  Future<void> _verifyOtp() async {
    final mobile = _mobileNoController.text.trim();
    final otp = _otpController.text.trim();

    // OTP Validation
    if (!RegExp(r'^[0-9]{6}$').hasMatch(otp)) {
      setState(() {
        _errorMessage = 'Please enter valid 6 digit OTP';
        _successMessage = null;
      });

      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
      _successMessage = null;
    });

    try {
      final response = await http
          .post(
            Uri.parse('$baseUrl/api/users/verify-otp'),

            headers: const {
              'Content-Type': 'application/json',
              'Accept': 'application/json',
            },

            body: jsonEncode({'mobile': mobile, 'otp': otp}),
          )
          .timeout(const Duration(seconds: 30));

      debugPrint('Verify OTP Status: ${response.statusCode}');

      final decoded = jsonDecode(response.body);

      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw Exception(
          decoded is Map
              ? decoded['message'] ?? 'OTP verification failed'
              : 'OTP verification failed',
        );
      }

      if (decoded is! Map<String, dynamic>) {
        throw Exception('Invalid API response');
      }

      if (decoded['success'] != true) {
        throw Exception(decoded['message'] ?? 'Invalid OTP');
      }

      final token = decoded['token']?.toString();
      if (token != null && token.isNotEmpty) {
        final preferences = await SharedPreferences.getInstance();
        await preferences.setString('auth_token', token);
      }

      if (!mounted) return;

      setState(() {
        _successMessage = 'OTP verified successfully';
        _errorMessage = null;
      });

      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) {
          return AlertDialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
            ),
            title: const Text(
              'OTP Verified Successfully! 🎉',
              textAlign: TextAlign.center,
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 20),
            ),
            content: const Text(
              'Your mobile number has been verified successfully.',
              textAlign: TextAlign.center,
            ),
            actionsAlignment: MainAxisAlignment.center,
            actions: [
              TextButton(
                onPressed: () {
                  Navigator.pop(context);
                  // Yahan Try Again ka action likho
                },
                child: const Text('Try Again'),
              ),
              ElevatedButton(
                onPressed: () {
                  Navigator.pop(context);

                  // Yahan Welcome screen par navigate karna hai
                },
                child: const Text('Continue'),
              ),
            ],
          );
        },
      );

      // OTP verification successful.
      // Yahan Home Screen par navigation kar sakte hain.
    } catch (e) {
      debugPrint('VERIFY OTP ERROR: $e');

      if (!mounted) return;

      setState(() {
        _errorMessage = e.toString().replaceFirst('Exception: ', '');

        _successMessage = null;
      });
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  // ================= UI =================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Mobile OTP Verify')),

      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(30),

          children: [
            // MOBILE NUMBER FIELD

            TextField(
              controller: _mobileNoController,

              keyboardType: TextInputType.phone,

              maxLength: 10,

              readOnly: _otpSent,

              decoration: const InputDecoration(
                labelText: 'Enter your mobile number',
                hintText: 'Enter mobile number',
                border: OutlineInputBorder(),
              ),
            ),

            // OTP FIELD
            if (_otpSent) ...[
              const SizedBox(height: 20),

              TextField(
                controller: _otpController,

                keyboardType: TextInputType.number,

                maxLength: 6,

                decoration: const InputDecoration(
                  labelText: 'Enter OTP',
                  hintText: 'Enter 6 digit OTP',
                  border: OutlineInputBorder(),
                ),
              ),
            ],

            // ERROR MESSAGE
            if (_errorMessage != null) ...[
              const SizedBox(height: 12),

              Text(
                _errorMessage!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ],

            // SUCCESS MESSAGE
            if (_successMessage != null) ...[
              const SizedBox(height: 12),

              Text(
                _successMessage!,
                style: TextStyle(color: Theme.of(context).colorScheme.primary),
              ),
            ],

            const SizedBox(height: 40),

            // SEND OTP / VERIFY OTP BUTTON
            ElevatedButton(
              onPressed: _isLoading
                  ? null
                  : _otpSent
                  ? _verifyOtp
                  : _sendotp,

              child: _isLoading
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Text(_otpSent ? 'Verify OTP' : 'Send OTP'),
            ),
          ],
        ),
      ),
    );
  }
}
