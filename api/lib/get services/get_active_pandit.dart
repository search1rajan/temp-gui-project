import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

class GetActivePandit extends StatefulWidget {
  const GetActivePandit({super.key});
  @override
  State<GetActivePandit> createState() => _GetActivePandit();
}

class _GetActivePandit extends State<GetActivePandit> {
  @override
  void initState() {
    super.initState();
    getactivepandit();
  }

  Future<void> getactivepandit() async {
    try {
      final url = Uri.parse(
        'https://api.pujapathsanskar.com/api/pandits/active',
      );
      final response = await http.get(url);
      final data = jsonDecode(response.body);
      const encoder = JsonEncoder.withIndent('');

      debugPrint(encoder.convert(data));
    } catch (e) {
      debugPrint(e.toString());
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold();
  }
}
