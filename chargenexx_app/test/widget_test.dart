import 'package:flutter/material.dart';
import 'package:chargenexx/views/splash/splash_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:chargenexx/main.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('Splash screen displays brand and transitions', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(800, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    SharedPreferences.setMockInitialValues({});

    await tester.pumpWidget(const ChargeNexxApp());

    expect(find.text('Smart EV Charging Network'), findsOneWidget);

    await tester.pump(const Duration(seconds: 4));
    await tester.pumpAndSettle();

    expect(find.byType(SplashScreen), findsNothing);
  });
}
