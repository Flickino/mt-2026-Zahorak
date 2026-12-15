import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:latlong2/latlong.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:zaparkoval/data/parking_store.dart';
import 'package:zaparkoval/data/trnava_parking.dart';
import 'package:zaparkoval/device/step_counter.dart';
import 'package:zaparkoval/location/location_access.dart';
import 'package:zaparkoval/model/parking.dart';
import 'package:zaparkoval/routing/walk_graph.dart';
import 'package:zaparkoval/state/finder_helper.dart';
import 'package:zaparkoval/state/parking_controller.dart';
import 'package:zaparkoval/state/ticket_reminder.dart';
import 'package:zaparkoval/state/tracking_controller.dart';
import 'package:zaparkoval/ui/map_screen.dart';

import 'fakes.dart';

const _d = Distance();
const car = LatLng(48.3774, 17.5872);

Position posAt(double meters, {double bearing = 0}) {
  final p = _d.offset(car, meters, bearing);
  return fakePosition(p.latitude, p.longitude);
}

/// Chodník v tvare „L“: od auta 300 m na východ a potom 400 m na sever.
WalkGraph lPath() {
  final corner = _d.offset(car, 300, 90);
  final end = _d.offset(corner, 400, 0);
  final nodes = [car, corner, end];
  final a = WalkGraph.meters(car, corner);
  final b = WalkGraph.meters(corner, end);
  return WalkGraph(nodes, [
    [Edge(1, a)],
    [Edge(0, a), Edge(2, b)],
    [Edge(1, b)],
  ]);
}

void main() {
  late FakeLocationService location;
  late SharedPreferences prefs;
  late LocationAccess access;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
    location = FakeLocationService()
      ..permission = LocationPermission.whileInUse;
    access = LocationAccess(location, ParkingStore(prefs));
  });

  group('trasa A* v TrackingController', () {
    test('vzdialenosť ide po chodníku, nie vzdušne', () async {
      final graph = lPath();
      final t = TrackingController(
        access: access,
        car: car,
        loadGraph: () async => graph,
      );
      await t.start();
      final me = graph.nodes[2];
      location.stream.add(fakePosition(me.latitude, me.longitude));
      await pumpEventQueue();

      expect(t.routeStatus, RouteStatus.ready);
      expect(t.distanceToCar, closeTo(500, 2)); // vzdušne 300-400-500
      expect(t.remainingMeters, closeTo(700, 2)); // po trase 300 + 400
      expect(t.route!.points, hasLength(3));
      expect(t.progress, 0);

      // Prejdem roh – zvyšok trasy 300 m → 4/7 cesty za mnou.
      final corner = graph.nodes[1];
      location.stream.add(fakePosition(corner.latitude, corner.longitude));
      await pumpEventQueue();
      expect(t.remainingMeters, closeTo(300, 2));
      expect(t.walkedMeters, closeTo(400, 2));
      expect(t.progress, closeTo(4 / 7, 0.01));
      t.dispose();
    });

    test('mapa chodníkov sa nenačíta → priama čiara a dôvod', () async {
      final t = TrackingController(
        access: access,
        car: car,
        loadGraph: () async => throw Exception('offline'),
      );
      await t.start();
      location.stream.add(posAt(200));
      await pumpEventQueue();
      expect(t.routeStatus, RouteStatus.unavailable);
      expect(t.route, isNull);
      expect(t.remainingMeters, closeTo(200, 0.5));
      t.dispose();
    });

    test('mimo stiahnutej oblasti → priama čiara', () async {
      final t = TrackingController(
        access: access,
        car: car,
        loadGraph: () async => lPath(),
        covers: (_) => false,
      );
      await t.start();
      location.stream.add(posAt(200));
      await pumpEventQueue();
      expect(t.routeStatus, RouteStatus.unavailable);
      expect(t.routeError, contains('mimo'));
      t.dispose();
    });
  });

  group('krokomer', () {
    test('kroky od otvorenia mapy, aj po reštarte telefónu', () {
      final w = WalkSteps();
      w.onCounter(10000); // prvá hodnota = východisko
      expect(w.taken, 0);
      w.onCounter(10040);
      expect(w.taken, 40);
      w.onCounter(5); // telefón sa reštartoval – počítadlo od nuly
      expect(w.taken, 40);
      w.onCounter(15);
      expect(w.taken, 50);
    });

    test('dĺžka kroku sa dopočíta z prejdenej trasy', () {
      final w = WalkSteps()
        ..onCounter(0)
        ..onCounter(100);
      expect(w.remaining(75), 100); // predvolené 0,75 m
      w.calibrate(65); // 100 krokov = 65 m
      expect(w.stepMeters, closeTo(0.65, 1e-9));
      expect(w.remaining(65), 100);
      w.calibrate(500); // nezmysel (5 m na krok) sa oreže
      expect(w.stepMeters, 1.1);
    });

    test('simulované kroky neubúdajú', () {
      final w = WalkSteps()..simulate(750);
      expect(w.taken, 1000);
      w.simulate(744); // trasa sa pri prepočte o kúsok predĺžila
      expect(w.taken, 1000);
    });
  });

  group('FinderHelper – Glyph, blesk, vibrácie', () {
    Future<(FinderHelper, TrackingController, FakeDeviceSignals)> setup({
      bool glyph = true,
    }) async {
      final signals = FakeDeviceSignals(hasGlyph: glyph);
      final steps = FakeStepCounter();
      final h = FinderHelper(signals: signals, counter: steps);
      final t = TrackingController(
        access: access,
        car: car,
        loadGraph: () async => lPath(),
      );
      t.addListener(() => h.update(t));
      await t.start();
      await h.start();
      return (h, t, signals);
    }

    test('Glyph ukazuje priebeh a pri aute bliká; odchod ho zhasne', () async {
      final (h, t, s) = await setup();
      expect(h.glyphReady, isTrue);
      final far = lPath().nodes[2];
      location.stream.add(fakePosition(far.latitude, far.longitude));
      await pumpEventQueue();
      expect(s.progress.last, 0);

      final corner = lPath().nodes[1];
      location.stream.add(fakePosition(corner.latitude, corner.longitude));
      await pumpEventQueue();
      expect(s.progress.last, 57); // 4/7

      location.stream.add(posAt(5, bearing: 90));
      await pumpEventQueue();
      expect(h.signalling, isTrue);
      expect(s.calls, containsAllInOrder(['open', 'blink', 'vibrate']));
      expect(s.calls, isNot(contains('torch')));

      // Ďalšie polohy pri aute neblikajú znova.
      location.stream.add(posAt(4, bearing: 90));
      await pumpEventQueue();
      expect(s.calls.where((c) => c == 'blink'), hasLength(1));

      h.stop();
      t.stop();
      expect(s.calls, containsAllInOrder(['off', 'close']));
      h.dispose();
      t.dispose();
    });

    test('telefón bez Glyph → pri aute blikne blesk', () async {
      final (h, t, s) = await setup(glyph: false);
      expect(h.glyphReady, isFalse);
      location.stream.add(posAt(8));
      await pumpEventQueue();
      expect(s.calls, containsAll(['torch', 'vibrate']));
      expect(s.calls, isNot(contains('blink')));
      expect(s.progress, isEmpty);
      h.dispose();
      t.dispose();
    });

    test('krokomer nepovolený → hláška, mapa ide ďalej', () async {
      final steps = FakeStepCounter()
        ..granted = false
        ..answer = false;
      final h = FinderHelper(signals: FakeDeviceSignals(), counter: steps);
      await h.start();
      expect(steps.requests, 1);
      expect(h.stepsActive, isFalse);
      expect(h.stepsProblem, 'Krokomer nie je povolený');
      h.dispose();
    });

    testWidgets('mapa: kroky a Glyph v paneli, krokomer sa vypne pri odchode', (
      tester,
    ) async {
      final signals = FakeDeviceSignals();
      final steps = FakeStepCounter();
      final parking = Parking(
        latitude: car.latitude,
        longitude: car.longitude,
        accuracy: 5,
        startedAt: DateTime(2026, 12, 15, 9),
      );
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
                      signals: signals,
                      steps: steps,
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
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));

      location.stream.add(posAt(300));
      await tester.pump();
      steps.controller.add(5000);
      steps.controller.add(5012);
      await tester.pump(const Duration(seconds: 1));
      expect(find.textContaining('12 krokov'), findsOneWidget);
      expect(find.textContaining('ešte ~'), findsOneWidget);
      expect(find.textContaining('Glyph'), findsOneWidget);
      expect(steps.controller.hasListener, isTrue);

      await tester.pageBack();
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(steps.controller.hasListener, isFalse);
      expect(signals.calls, containsAllInOrder(['open', 'off', 'close']));
    });
  });

  group('parkovací lístok', () {
    late FakeTicketReminder reminder;
    var now = DateTime(2026, 12, 15, 14, 0);

    Future<ParkingController> parked() async {
      reminder = FakeTicketReminder();
      final c = ParkingController(
        store: ParkingStore(prefs),
        location: location,
        clock: () => now,
        reminder: reminder,
      );
      await c.init();
      await c.parkHere();
      return c;
    }

    setUp(() => now = DateTime(2026, 12, 15, 14, 0));

    test('pripomienky: 10 min pred koncom a pri vypršaní', () {
      final until = DateTime(2026, 12, 15, 15, 0);
      final plan = ticketReminderPlan(until, DateTime(2026, 12, 15, 14, 0));
      expect(plan.map((e) => e.$2), [DateTime(2026, 12, 15, 14, 50), until]);
      // 5 min pred koncom už len pripomienka vypršania
      expect(ticketReminderPlan(until, DateTime(2026, 12, 15, 14, 55)), [
        isA<(int, DateTime, String)>().having((e) => e.$1, 'id', 2),
      ]);
      expect(ticketReminderPlan(until, DateTime(2026, 12, 15, 15, 1)), isEmpty);
    });

    test('nastavenie, predĺženie, zrušenie lístka a reštart appky', () async {
      final c = await parked();
      expect(c.parking!.paidUntil, isNull);

      await c.extendTicket(const Duration(hours: 1));
      expect(c.parking!.paidUntil, DateTime(2026, 12, 15, 15, 0));
      await c.extendTicket(const Duration(minutes: 30));
      expect(c.parking!.paidUntil, DateTime(2026, 12, 15, 15, 30));
      expect(reminder.scheduled, [
        DateTime(2026, 12, 15, 15, 0),
        DateTime(2026, 12, 15, 15, 30),
      ]);

      // reštart appky – lístok ostane
      final again = ParkingController(
        store: ParkingStore(prefs),
        location: location,
        clock: () => now,
      );
      await again.init();
      expect(again.parking!.paidUntil, DateTime(2026, 12, 15, 15, 30));

      await c.clearTicket();
      expect(c.parking!.paidUntil, isNull);
      expect(reminder.cancels, 1);
    });

    test('vypršaný lístok sa predlžuje od teraz', () async {
      final c = await parked();
      await c.setTicket(DateTime(2026, 12, 15, 14, 30));
      now = DateTime(2026, 12, 15, 16, 0);
      await c.extendTicket(const Duration(hours: 1));
      expect(c.parking!.paidUntil, DateTime(2026, 12, 15, 17, 0));
    });

    test('ukončenie parkovania zruší aj pripomienky', () async {
      final c = await parked();
      await c.extendTicket(const Duration(hours: 2));
      await c.endParking();
      expect(c.parking, isNull);
      expect(reminder.cancels, 1);
    });

    test('povolenie presných pripomienok → lístok sa preplánuje', () async {
      final c = await parked();
      reminder.exact = false;
      await c.refreshReminders();
      expect(c.remindersExact, isFalse);
      await c.extendTicket(const Duration(hours: 1));
      expect(reminder.scheduled, hasLength(1));

      reminder.exact = true; // používateľ povolil v nastaveniach
      await c.refreshReminders();
      expect(c.remindersExact, isTrue);
      expect(reminder.scheduled, hasLength(2));
    });

    test('starý uložený JSON bez lístka sa načíta', () {
      final p = Parking.fromJson({
        'lat': 48.0,
        'lon': 17.0,
        'acc': 5,
        'start': 1797000000000,
      });
      expect(p.paidUntil, isNull);
      final withTicket = p.withTicket(DateTime.utc(2026, 12, 15, 12));
      expect(
        Parking.fromJson(withTicket.toJson()).paidUntil,
        DateTime.utc(2026, 12, 15, 12).toLocal(),
      );
    });
  });

  group('otvorené dáta Trnava', () {
    final sample = [
      {
        'id': 'a',
        'name': ' Parkovisko za Jednotou ',
        'lat': 48.377312,
        'lng': 17.589303,
        'paid': false,
        'occupancy': {
          'overall': {'total': 2, 'free': 1},
        },
      },
      {
        'id': 'b',
        'name': 'Ďaleko',
        'lat': 48.40,
        'lng': 17.62,
        'paid': true,
        'capacity': {'total': 50},
      },
      {'id': 'bez-polohy', 'name': 'x'},
    ];

    test('stiahne parkoviská a zoradí ich od auta', () async {
      late http.Request sent;
      final client = MockClient((req) async {
        sent = req;
        return http.Response.bytes(utf8.encode(jsonEncode(sample)), 200);
      });
      final lots = await TrnavaParking(client: client).fetch();
      expect(sent.method, 'POST');
      expect(jsonDecode(sent.body), {'expand': true, 'limit': 500});
      expect(lots, hasLength(2));
      expect(lots.first.name, 'Parkovisko za Jednotou');
      expect(lots.first.free, 1);
      expect(lots[1].total, 50); // z capacity
      expect(lots[1].free, isNull);

      final near = TrnavaParking.byDistance(lots, car);
      expect(near.first.$1.id, 'a');
      expect(
        near.first.$2,
        closeTo(
          _d.as(LengthUnit.Meter, car, const LatLng(48.377312, 17.589303)),
          1,
        ),
      );
    });

    test('chyba servera → výnimka (karta ukáže „nedostupné“)', () async {
      final client = MockClient((_) async => http.Response('x', 503));
      expect(TrnavaParking(client: client).fetch(), throwsException);
    });

    test('dáta mesta len pre auto v okolí Trnavy', () {
      expect(TrnavaParking.isNearTrnava(car), isTrue);
      expect(
        TrnavaParking.isNearTrnava(const LatLng(48.1486, 17.1077)),
        isFalse,
      );
    });
  });
}
