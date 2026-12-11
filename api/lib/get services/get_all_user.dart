import 'dart:convert';

import 'package:api/api_auth.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

class GetAllUser extends StatefulWidget {
  const GetAllUser({super.key});

  @override
  State<GetAllUser> createState() => _GetAllUser();
}

class _GetAllUser extends State<GetAllUser> {
  @override
  void initState() {
    super.initState();
    getalluser();
  }

  Future<void> getalluser() async {
    try {
      final url = Uri.parse('https://api.pujapathsanskar.com/api/users');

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
