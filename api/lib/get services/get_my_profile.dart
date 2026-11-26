import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

class GetMyProfile extends StatefulWidget {
  const GetMyProfile({super.key});

  @override
  State<GetMyProfile> createState() => _GetMyProfileState();
}

class _GetMyProfileState extends State<GetMyProfile> {
  @override
  void initState() {
    super.initState();
    getmyprofile();
  }

  Future<void> getmyprofile() async {
    try {
      final url = Uri.parse(
        'https://api.pujapathsanskar.com/api/users/profile',
      );

      final response = await http.get(
        url,
        headers: {
          'Content-Type': 'application/json',
        },
      );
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
