import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:weather_app/main.dart';

void main() {
  testWidgets('bottom navigation opens forecast, map, and settings', (
    tester,
  ) async {
    await tester.pumpWidget(const MyApp());
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('navigation-forecast')));
    await tester.pumpAndSettle();
    expect(find.text('Popular Cities'), findsOneWidget);
    expect(find.text('Chance of Rain'), findsOneWidget);

    await tester.tap(find.text('Chance of Rain'));
    await tester.pumpAndSettle();
    expect(find.text('5 Days Forecast'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('navigation-maps')));
    await tester.pumpAndSettle();
    expect(find.text('Weather Map'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('navigation-settings')));
    await tester.pumpAndSettle();
    expect(find.text('About App'), findsOneWidget);
  });

  testWidgets('forecast day opens weather details', (tester) async {
    await tester.pumpWidget(const MyApp());
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('navigation-forecast')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Chance of Rain'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Today'));
    await tester.pumpAndSettle();
    expect(find.text('Weather Details'), findsOneWidget);
    expect(find.text('Humidity'), findsOneWidget);
  });

  testWidgets('city search filters and map zoom controls respond', (
    tester,
  ) async {
    await tester.pumpWidget(const MyApp());
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('navigation-forecast')));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), 'Mum');
    await tester.pumpAndSettle();
    expect(find.text('Mumbai'), findsOneWidget);
    expect(find.text('Delhi'), findsNothing);

    await tester.tap(find.byKey(const ValueKey('navigation-maps')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('map-zoom-in')));
    await tester.pumpAndSettle();
    expect(find.text('112%'), findsOneWidget);
  });

  testWidgets('popular cities and current location controls work', (
    tester,
  ) async {
    await tester.pumpWidget(const MyApp());
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('navigation-forecast')));
    await tester.pumpAndSettle();

    await tester.tap(find.text('See All'));
    await tester.pumpAndSettle();
    expect(find.text('Chennai'), findsOneWidget);

    await tester.tap(find.text('Change'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delhi').last);
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<Text>(find.byKey(const ValueKey('current-location-city')))
          .data,
      'Delhi',
    );
  });

  testWidgets('settings theme selector changes the app theme', (tester) async {
    await tester.pumpWidget(const MyApp());
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('navigation-settings')));
    await tester.pumpAndSettle();

    await tester.tap(find.text('☾ Dark'));
    await tester.pumpAndSettle();
    expect(
      Theme.of(tester.element(find.text('Settings').last)).brightness,
      Brightness.dark,
    );

    await tester.tap(find.text('☀ Light'));
    await tester.pumpAndSettle();
    expect(
      Theme.of(tester.element(find.text('Settings').last)).brightness,
      Brightness.light,
    );
  });

  testWidgets('home layout stays usable on a compact screen', (tester) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const MyApp());
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('28°C'), findsOneWidget);
  });
}
