import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

class GetAllPujas extends StatefulWidget {
  const GetAllPujas({super.key});
  @override
  State<GetAllPujas> createState() => _GetAllPujas();
}

class _GetAllPujas extends State<GetAllPujas> {
  @override
  void initState() {
    super.initState();
    getallpujas();
  }

  Future<void> getallpujas() async {
    try {
      final url = Uri.parse('https://api.pujapathsanskar.com/api/pujas');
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
