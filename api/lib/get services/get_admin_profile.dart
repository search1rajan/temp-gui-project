import 'dart:convert';

import 'package:api/api_auth.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  @override
  void initState() {
    super.initState();
    getadminprofile();
    // getmyprofile();
  }

  Future<void> getadminprofile() async {
    try {
      final url = Uri.parse(
        'https://api.pujapathsanskar.com/api/admin/profile',
      );

      final response = await http.get(url, headers: await authHeaders());
      final data = jsonDecode(response.body);

      const encoder = JsonEncoder.withIndent(' ');
      debugPrint(encoder.convert(data));
    } catch (e) {
      debugPrint(e.toString());
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(body: Center());
  }
}
