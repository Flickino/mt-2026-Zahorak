import 'dart:async';

import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';

import 'location_service.dart';

/// Simulovaná chôdza k autu – len na ukážku a nahrávanie videa.
///
/// Zapína sa pri spustení: `flutter run --dart-define=SIMULACIA=true`.
/// Povolenia, GPS a uloženie parkovania idú cez skutočnú službu; nahradený je
/// iba priebežný [positionStream], ktorý ide po trase od ~1,2 km až k autu.
class SimulatedLocationService implements LocationService {
  SimulatedLocationService(
    this._real, {
    required this.target,
    this.tick = const Duration(milliseconds: 500),
    this.planner,
  });

  /// Ak je zadaný, simulácia ide po trase z plánovača (A* po chodníkoch)
  /// od prvého bodu [routeTo] k autu; inak po priamych úsekoch [routeTo].
  final Future<List<LatLng>?> Function(LatLng from, LatLng car)? planner;

  final LocationService _real;

  /// Kam ideme – poloha zaparkovaného auta (null = neparkuje).
  final LatLng? Function() target;
  final Duration tick;

  static const _distance = Distance();

  /// Body trasy: od auta (vzdialenosť m, smer °) – posledný bod je kúsok
  /// od auta, aby sme skončili tesne pri ňom.
  static const _waypoints = <(double, double)>[
    (1150, 35),
    (700, 70),
    (320, 115),
    (90, 160),
    (4, 200),
  ];

  /// Body trasy pre auto na [car].
  static List<LatLng> routeTo(LatLng car) => [
    for (final (m, bearing) in _waypoints) _distance.offset(car, m, bearing),
  ];

  @override
  Stream<Position> positionStream() {
    final car = target();
    if (car == null) return _real.positionStream();

    var route = routeTo(car);
    var here = route.first;
    var next = 1;
    Timer? timer;
    late final StreamController<Position> controller;

    void emit() => controller.add(_position(here));

    void step() {
      if (next >= route.length) {
        emit(); // stojíme pri aute, poloha ďalej prichádza
        return;
      }
      // Ďaleko „bežíme“, pri aute spomalíme na chôdzu.
      final toCar = _distance.as(LengthUnit.Meter, here, car);
      var stepM = (toCar / 10).clamp(1.5, 45.0);
      while (stepM > 0 && next < route.length) {
        final toNext = _distance.as(LengthUnit.Meter, here, route[next]);
        if (toNext <= stepM) {
          here = route[next];
          next++;
          stepM -= toNext;
        } else {
          final bearing = _distance.bearing(here, route[next]);
          here = _distance.offset(here, stepM, bearing);
          stepM = 0;
        }
      }
      emit();
    }

    controller = StreamController<Position>(
      onListen: () async {
        emit();
        List<LatLng>? planned;
        try {
          planned = await planner?.call(here, car);
        } on Object {
          planned = null; // bez trasy ideme po priamych úsekoch
        }
        if (planned != null && planned.length > 1) {
          // Posledný bod nie presne na aute, ale kúsok vedľa neho.
          route = [...planned.sublist(0, planned.length - 1), route.last];
          next = 1;
        }
        if (controller.isClosed || !controller.hasListener) return;
        timer = Timer.periodic(tick, (_) => step());
      },
      // Zrušenie odberu zastaví aj simuláciu – rovnako ako pri skutočnej GPS.
      onCancel: () => timer?.cancel(),
    );
    return controller.stream;
  }

  Position _position(LatLng p) => Position(
    latitude: p.latitude,
    longitude: p.longitude,
    timestamp: DateTime.now(),
    accuracy: 5,
    altitude: 0,
    altitudeAccuracy: 0,
    heading: 0,
    headingAccuracy: 0,
    speed: 0,
    speedAccuracy: 0,
    isMocked: true,
  );

  @override
  Future<bool> isServiceEnabled() => _real.isServiceEnabled();

  @override
  Future<LocationPermission> checkPermission() => _real.checkPermission();

  @override
  Future<LocationPermission> requestPermission() => _real.requestPermission();

  @override
  Future<Position> currentPosition({required Duration timeLimit}) =>
      _real.currentPosition(timeLimit: timeLimit);

  @override
  Future<bool> openAppSettings() => _real.openAppSettings();

  @override
  Future<bool> openLocationSettings() => _real.openLocationSettings();
}
