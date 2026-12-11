// import 'package:api/get%20services/get_active_pandit.dart';
// import 'package:api/post%20services/login_admin.dart';
// import 'package:api/post%20services/register_admin.dart';
import 'package:api/post%20services/send_otp.dart';
// import 'package:api/post%20services/register_admin.dart';
import 'package:flutter/material.dart';

// import 'get services/get_admin_profile.dart';
// import 'get services/get_my_profile.dart';

// import 'package:api/get%20services/get_all_user.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  // This widget is the root of your application.
  @override
  Widget build(BuildContext context) {
    return const MaterialApp(
      debugShowCheckedModeBanner: false,
      home: SendOtp(),
    );
  }
}
