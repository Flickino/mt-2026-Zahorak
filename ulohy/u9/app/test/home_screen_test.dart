import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:zaparkoval/data/parking_store.dart';
import 'package:zaparkoval/state/parking_controller.dart';
import 'package:zaparkoval/ui/home_screen.dart';
import 'package:zaparkoval/util/format.dart';

import 'fakes.dart';

void main() {
  late FakeLocationService location;
  late ParkingController controller;
  var now = DateTime(2026, 12, 15, 14, 5);

  Future<void> pumpApp(WidgetTester tester) async {
    final prefs = await SharedPreferences.getInstance();
    controller = ParkingController(
      store: ParkingStore(prefs),
      location: location,
      clock: () => now,
    );
    await controller.init();
    await tester.pumpWidget(
      MaterialApp(
        home: HomeScreen(controller: controller, now: () => now),
      ),
    );
  }

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    location = FakeLocationService()
      ..permission = LocationPermission.whileInUse;
    now = DateTime(2026, 12, 15, 14, 5);
  });

  testWidgets('zaparkovanie a počítadlo, ktoré beží', (tester) async {
    await pumpApp(tester);
    expect(find.text('Auto'), findsOneWidget);
    expect(find.text('Povolené pri používaní aplikácie'), findsOneWidget);

    await tester.tap(find.byKey(const Key('park')));
    await tester.pumpAndSettle();
    expect(find.text('0:00:00'), findsOneWidget);
    expect(find.text('od dnes o 14:05'), findsOneWidget);

    now = now.add(const Duration(minutes: 3, seconds: 7));
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('0:03:07'), findsOneWidget);
  });

  testWidgets('nové parkovanie sa pýta; Zrušiť nič nezmení', (tester) async {
    await pumpApp(tester);
    await tester.tap(find.byKey(const Key('park')));
    await tester.pumpAndSettle();
    final first = controller.parking;

    now = now.add(const Duration(minutes: 10));
    location.position = fakePosition(48.2, 17.2);
    await tester.tap(find.byKey(const Key('park')));
    await tester.pumpAndSettle();
    expect(find.text('Prepísať parkovanie?'), findsOneWidget);

    await tester.tap(find.text('Zrušiť'));
    await tester.pumpAndSettle();
    expect(controller.parking, first);

    await tester.tap(find.byKey(const Key('park')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('confirm-overwrite')));
    await tester.pumpAndSettle();
    expect(controller.parking!.latitude, 48.2);
  });

  testWidgets('ukončenie po potvrdení', (tester) async {
    await pumpApp(tester);
    await tester.tap(find.byKey(const Key('park')));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('end')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('confirm-end')));
    await tester.pumpAndSettle();
    expect(controller.isParked, isFalse);
    expect(find.text('Neparkuje'), findsOneWidget);
  });

  testWidgets('zablokované povolenie → hláška a otvorenie nastavení', (
    tester,
  ) async {
    location.permission = LocationPermission.deniedForever;
    await pumpApp(tester);
    expect(find.text('Zablokované – povoľ v nastaveniach'), findsOneWidget);

    await tester.tap(find.byKey(const Key('park')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('problem-deniedForever')), findsOneWidget);

    await tester.tap(find.text('Otvoriť nastavenia'));
    expect(location.appSettingsOpened, 1);
  });

  test('formátovanie času', () {
    expect(formatElapsed(const Duration(seconds: 5)), '0:00:05');
    expect(formatElapsed(const Duration(hours: 26, minutes: 4)), '1 d 2:04:00');
    expect(
      formatElapsedShort(const Duration(hours: 1, minutes: 20)),
      '1 h 20 min',
    );
    final n = DateTime(2026, 12, 15, 9);
    expect(formatSince(DateTime(2026, 12, 14, 22, 10), n), 'včera o 22:10');
    expect(formatSince(DateTime(2026, 12, 1, 8, 30), n), '1. 12. 2026 o 8:30');
  });
}
