import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:api/post%20services/send_otp.dart';

void main() {
  testWidgets('Shows validation error for invalid mobile number',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: SendOtp()),
    );

    await tester.enterText(find.byType(TextField), '123');
    await tester.tap(find.text('Send OTP'));
    await tester.pump();

    expect(find.text('Please enter valid mobile number'), findsOneWidget);
  });
}
