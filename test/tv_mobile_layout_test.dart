import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:moviebox_nexus/main.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('Portrait phone top bar renders without clipping or rail', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 780);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const MovieBoxApp());
    await tester.pump();

    expect(tester.takeException(), isNull);
    expect(find.text('MOVIEBOX '), findsOneWidget);
    expect(find.text('Search'), findsOneWidget);
    expect(find.text('Sync'), findsOneWidget);
    expect(find.text('QR'), findsOneWidget);
    expect(find.byType(NavigationRail), findsNothing);
  });

  testWidgets('TV layout shows NavigationRail and full header', (tester) async {
    tester.view.physicalSize = const Size(960, 540);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const MovieBoxApp());
    await tester.pump();

    expect(tester.takeException(), isNull);
    expect(find.text('MOVIEBOX '), findsOneWidget);
    expect(find.byType(NavigationRail), findsOneWidget);
  });
}
