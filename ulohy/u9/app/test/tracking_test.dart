import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:zaparkoval/data/parking_store.dart';
import 'package:zaparkoval/location/location_access.dart';
import 'package:zaparkoval/location/simulated_location_service.dart';
import 'package:zaparkoval/model/parking.dart';
import 'package:zaparkoval/state/tracking_controller.dart';
import 'package:zaparkoval/ui/map_screen.dart';
import 'package:zaparkoval/util/format.dart';

import 'fakes.dart';

const _distance = Distance();
final car = LatLng(48.3774, 17.5872);

Position posAt(double metersFromCar, {double bearing = 0}) {
  final p = _distance.offset(car, metersFromCar, bearing);
  return fakePosition(p.latitude, p.longitude);
}

/// Mapa má nekonečnú animáciu čakania na polohu – pumpAndSettle by nedobehol.
Future<void> settle(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(seconds: 1));
}

void main() {
  late FakeLocationService location;
  late LocationAccess access;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    location = FakeLocationService()
      ..permission = LocationPermission.whileInUse;
    access = LocationAccess(location, ParkingStore(prefs));
  });

  group('formatDistance', () {
    test('metre, desiatky metrov, km s čiarkou', () {
      expect(formatDistance(8.4), '8 m');
      expect(formatDistance(347), '350 m');
      expect(formatDistance(996), '1 km');
      expect(formatDistance(1240), '1,2 km');
      expect(formatDistance(2010), '2 km');
      expect(formatDistance(14300), '14 km');
    });
  });

  group('TrackingController', () {
    test('odber beží medzi start a stop, počíta vzdialenosť', () async {
      final t = TrackingController(access: access, car: car);
      await t.start();
      expect(location.activeListeners, 1);
      expect(t.status, TrackingStatus.waitingForFix);

      location.stream.add(posAt(350));
      await pumpEventQueue();
      expect(t.status, TrackingStatus.tracking);
      expect(t.distanceToCar, closeTo(350, 0.5));
      expect(t.nearCar, isFalse);

      location.stream.add(posAt(19));
      await pumpEventQueue();
      expect(t.nearCar, isTrue);

      t.stop();
      await pumpEventQueue();
      expect(location.activeListeners, 0);
      expect(t.status, TrackingStatus.stopped);
    });

    test('stop počas čakania na povolenie odber nespustí', () async {
      location.permission = LocationPermission.denied;
      final t = TrackingController(access: access, car: car);
      final starting = t.start();
      t.stop();
      await starting;
      expect(location.listens, 0);
    });

    test('zablokované povolenie → problém, žiadny odber', () async {
      location.permission = LocationPermission.deniedForever;
      final t = TrackingController(access: access, car: car);
      await t.start();
      expect(t.status, TrackingStatus.problem);
      expect(t.problem, LocationProblem.deniedForever);
      expect(location.listens, 0);
    });

    test('vypnutie GPS počas odberu → problém a odber sa zruší', () async {
      final t = TrackingController(access: access, car: car);
      await t.start();
      location.stream.addError(const LocationServiceDisabledException());
      await pumpEventQueue();
      expect(t.problem, LocationProblem.serviceDisabled);
      expect(location.activeListeners, 0);
    });
  });

  group('MapScreen', () {
    final parking = Parking(
      latitude: car.latitude,
      longitude: car.longitude,
      accuracy: 8,
      startedAt: DateTime(2026, 12, 15, 14, 14),
    );

    Future<void> openMap(WidgetTester tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => MapScreen(
                      access: access,
                      parking: parking,
                      showTiles: false,
                    ),
                  ),
                ),
                child: const Text('mapa'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('mapa'));
      await settle(tester);
    }

    testWidgets('vzdialenosť, Si pri aute a koniec odberu pri odchode', (
      tester,
    ) async {
      await openMap(tester);
      expect(find.byKey(const Key('waiting-for-fix')), findsOneWidget);
      expect(location.activeListeners, 1);

      location.stream.add(posAt(1240));
      await settle(tester);
      expect(find.text('1,2 km'), findsOneWidget);
      expect(find.byKey(const Key('me-marker')), findsOneWidget);

      location.stream.add(posAt(350, bearing: 90));
      await settle(tester);
      expect(find.text('350 m'), findsOneWidget);

      await tester.tap(find.byKey(const Key('center-me')));
      await settle(tester);
      await tester.tap(find.byKey(const Key('fit-both')));
      await settle(tester);

      location.stream.add(posAt(12));
      await settle(tester);
      expect(find.text('Si pri aute'), findsOneWidget);

      // Odchod z obrazovky → odber polohy sa ukončí.
      await tester.pageBack();
      await settle(tester);
      expect(find.byType(MapScreen), findsNothing);
      expect(location.activeListeners, 0);
    });

    testWidgets('appka v pozadí → odber stojí, v popredí znova beží', (
      tester,
    ) async {
      await openMap(tester);
      expect(location.activeListeners, 1);

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      await tester.pump();
      expect(location.activeListeners, 1, reason: 'dialóg povolenia');

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      await tester.pump();
      expect(location.activeListeners, 0);

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await settle(tester);
      expect(location.activeListeners, 1);
    });
  });

  group('SimulatedLocationService', () {
    test('trasa dôjde k autu bližšie ako 20 m a zruší sa s odberom', () async {
      final sim = SimulatedLocationService(
        location,
        target: () => car,
        tick: const Duration(milliseconds: 1),
      );
      final start = SimulatedLocationService.routeTo(car).first;
      expect(_distance.as(LengthUnit.Meter, start, car), greaterThan(1000));

      final reached = Completer<int>();
      var count = 0;
      final sub = sim.positionStream().listen((p) {
        count++;
        final d = _distance.as(
          LengthUnit.Meter,
          LatLng(p.latitude, p.longitude),
          car,
        );
        if (d < 20 && !reached.isCompleted) reached.complete(count);
      });
      final steps = await reached.future.timeout(const Duration(seconds: 5));
      await sub.cancel();
      // Pri ticku 500 ms je to cca pol minúty až minúta videa.
      expect(steps, inInclusiveRange(30, 120));
    });
  });
}
