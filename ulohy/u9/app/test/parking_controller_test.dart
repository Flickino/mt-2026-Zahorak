import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:zaparkoval/data/parking_store.dart';
import 'package:zaparkoval/model/parking.dart';
import 'package:zaparkoval/state/parking_controller.dart';

import 'fakes.dart';

void main() {
  late FakeLocationService location;
  late SharedPreferences prefs;
  var now = DateTime(2026, 12, 15, 14, 5);

  Future<ParkingController> start() async {
    final c = ParkingController(
      store: ParkingStore(prefs),
      location: location,
      clock: () => now,
    );
    await c.init();
    return c;
  }

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
    location = FakeLocationService();
    now = DateTime(2026, 12, 15, 14, 5);
  });

  group('povolenia', () {
    test('denied → opýta sa, používateľ povolí (whileInUse) → uloží', () async {
      final c = await start();
      expect(c.permission, LocationPermission.denied);

      expect(await c.parkHere(), isTrue);
      expect(location.requestCount, 1);
      expect(c.permission, LocationPermission.whileInUse);
      expect(c.parking!.latitude, 48.3774);
      expect(c.problem, isNull);
    });

    test('denied → používateľ zamietne → problém denied', () async {
      location.answerToRequest = LocationPermission.denied;
      final c = await start();

      expect(await c.parkHere(), isFalse);
      expect(c.problem, LocationProblem.denied);
      expect(c.parking, isNull);
    });

    test(
      'deniedForever → systém dialóg neukáže, problém deniedForever',
      () async {
        location.permission = LocationPermission.deniedForever;
        final c = await start();

        expect(await c.parkHere(), isFalse);
        expect(c.problem, LocationProblem.deniedForever);
        expect(c.isParked, isFalse);
      },
    );

    test('Android: check vracia denied, zablokovanie si pamätáme aj po '
        'návrate z dialógu a po reštarte', () async {
      location.checkHidesDeniedForever = true;
      location.answerToRequest = LocationPermission.deniedForever;
      final c = await start();
      expect(c.permission, LocationPermission.denied);

      expect(await c.parkHere(), isFalse);
      expect(c.problem, LocationProblem.deniedForever);

      // Zatvorenie dialógu = návrat appky do popredia.
      await c.refreshPermission();
      expect(c.permission, LocationPermission.deniedForever);

      final restarted = await start();
      expect(restarted.permission, LocationPermission.deniedForever);

      // Používateľ povolí polohu v nastaveniach a vráti sa do appky.
      location.permission = LocationPermission.whileInUse;
      await restarted.refreshPermission();
      expect(restarted.permission, LocationPermission.whileInUse);

      // A potom ju zase odoberie (bez zablokovania) – opäť len denied.
      location.permission = LocationPermission.denied;
      expect((await start()).permission, LocationPermission.denied);
    });

    test('dialóg vráti deniedForever (2. zamietnutie) → zablokované', () async {
      location.answerToRequest = LocationPermission.deniedForever;
      final c = await start();

      expect(await c.parkHere(), isFalse);
      expect(c.problem, LocationProblem.deniedForever);
    });

    test('always → uloží bez dialógu', () async {
      location.permission = LocationPermission.always;
      final c = await start();

      expect(await c.parkHere(), isTrue);
      expect(location.requestCount, 0);
      expect(c.isParked, isTrue);
    });

    test('whileInUse → uloží bez dialógu', () async {
      location.permission = LocationPermission.whileInUse;
      final c = await start();

      expect(await c.parkHere(), isTrue);
      expect(location.requestCount, 0);
    });

    test('unableToDetermine → problém unableToDetermine', () async {
      location.permission = LocationPermission.unableToDetermine;
      final c = await start();

      expect(await c.parkHere(), isFalse);
      expect(c.problem, LocationProblem.unableToDetermine);
    });

    test('vypnutá poloha → problém serviceDisabled', () async {
      location.serviceEnabled = false;
      final c = await start();

      expect(await c.parkHere(), isFalse);
      expect(c.problem, LocationProblem.serviceDisabled);
      expect(c.serviceEnabled, isFalse);
    });

    test(
      'po povolení v nastaveniach refreshPermission schová hlášku',
      () async {
        location.permission = LocationPermission.deniedForever;
        final c = await start();
        await c.parkHere();
        expect(c.problem, LocationProblem.deniedForever);

        location.permission = LocationPermission.whileInUse;
        await c.refreshPermission();
        expect(c.problem, isNull);
        expect(c.permission, LocationPermission.whileInUse);
      },
    );
  });

  group('zisťovanie polohy', () {
    test('fázy: checking → waitingForPermission → locating → idle', () async {
      final c = await start();
      final phases = <LocatePhase>[];
      c.addListener(() {
        if (phases.isEmpty || phases.last != c.phase) phases.add(c.phase);
      });
      final pending = Completer<Position>();
      location.pendingPosition = pending;

      final f = c.parkHere();
      await pumpEventQueue();
      expect(c.phase, LocatePhase.locating);
      expect(c.busy, isTrue);
      expect(await c.parkHere(), isFalse, reason: 'počas zisťovania nič');

      pending.complete(fakePosition(48.1, 17.1));
      expect(await f, isTrue);
      expect(phases, [
        LocatePhase.checking,
        LocatePhase.waitingForPermission,
        LocatePhase.locating,
        LocatePhase.idle,
      ]);
    });

    test('timeout → problém, pôvodné parkovanie zostane', () async {
      location.permission = LocationPermission.whileInUse;
      final c = await start();
      await c.parkHere();
      final old = c.parking;

      location.positionError = TimeoutException('gps');
      expect(await c.parkHere(), isFalse);
      expect(c.problem, LocationProblem.timeout);
      expect(c.parking, old);
    });
  });

  group('parkovanie', () {
    test('reštart appky: nový controller načíta to isté parkovanie', () async {
      location.permission = LocationPermission.whileInUse;
      final first = await start();
      await first.parkHere();
      final saved = first.parking;

      now = now.add(const Duration(hours: 1, minutes: 20));
      final restarted = await start();
      expect(restarted.parking, saved);
      expect(
        restarted.parking!.elapsed(now),
        const Duration(hours: 1, minutes: 20),
      );
    });

    test('nové parkovanie prepíše staré', () async {
      location.permission = LocationPermission.whileInUse;
      final c = await start();
      await c.parkHere();

      now = now.add(const Duration(minutes: 30));
      location.position = fakePosition(48.2, 17.2);
      await c.parkHere();
      expect(c.parking!.latitude, 48.2);
      expect(c.parking!.startedAt, now);
      expect((await start()).parking!.latitude, 48.2);
    });

    test('ukončenie vymaže parkovanie aj po reštarte', () async {
      location.permission = LocationPermission.whileInUse;
      final c = await start();
      await c.parkHere();
      await c.endParking();

      expect(c.parking, isNull);
      expect((await start()).parking, isNull);
    });

    test('poškodený záznam sa zahodí', () async {
      SharedPreferences.setMockInitialValues({'current_parking': '{zlé'});
      prefs = await SharedPreferences.getInstance();
      final c = await start();
      expect(c.parking, isNull);
    });

    test('Parking JSON tam a späť', () {
      final p = Parking(
        latitude: 48.3774,
        longitude: 17.5872,
        accuracy: 12.5,
        startedAt: DateTime(2026, 12, 15, 14, 5, 9),
      );
      expect(Parking.fromJson(p.toJson()), p);
    });
  });
}
