import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';

import '../location/location_access.dart';

enum TrackingStatus {
  /// Odber polohy nebeží (obrazovka je zavretá alebo appka v pozadí).
  stopped,

  /// Overujeme GPS a povolenie, prípadne čakáme na dialóg.
  starting,

  /// Odber beží, ale ešte neprišla prvá poloha.
  waitingForFix,

  /// Poloha priebežne prichádza.
  tracking,

  /// Poloha nie je dostupná – dôvod v [TrackingController.problem].
  problem,
}

/// Priebežná poloha používateľa a vzdialenosť k autu – pre obrazovku mapy.
///
/// Odber polohy beží len medzi [start] a [stop]; obrazovka ho spúšťa pri
/// otvorení a ukončuje pri odchode (aj keď appka odíde do pozadia).
class TrackingController extends ChangeNotifier {
  TrackingController({
    required this.access,
    required this.car,
    this.nearCarMeters = 20,
  });

  final LocationAccess access;
  final LatLng car;

  /// Bližšie ako toto = „Si pri aute“.
  final double nearCarMeters;

  static const _distance = Distance();

  TrackingStatus _status = TrackingStatus.stopped;
  LocationProblem? _problem;
  Position? _position;
  StreamSubscription<Position>? _sub;

  /// Zvyšuje sa pri každom [start]/[stop] – neskoro dobehnutý [start]
  /// (napr. po dialógu povolenia) tak nespustí odber po odchode z obrazovky.
  int _generation = 0;

  TrackingStatus get status => _status;
  LocationProblem? get problem => _problem;
  Position? get position => _position;
  LatLng? get me {
    final p = _position;
    return p == null ? null : LatLng(p.latitude, p.longitude);
  }

  /// Odber polohy práve beží (je otvorená subscription).
  bool get isListening => _sub != null;

  /// Vzdialenosť ku autu v metroch (null = moju polohu ešte nepoznáme).
  double? get distanceToCar {
    final m = me;
    return m == null ? null : _distance.as(LengthUnit.Meter, m, car);
  }

  bool get nearCar {
    final d = distanceToCar;
    return d != null && d < nearCarMeters;
  }

  Future<void> start() async {
    if (_sub != null || _status == TrackingStatus.starting) return;
    final gen = ++_generation;
    _problem = null;
    _setStatus(TrackingStatus.starting);

    LocationProblem? problem;
    try {
      problem = await access.ensure();
    } on Object catch (e) {
      problem = await access.problemFrom(e);
    }
    if (gen != _generation) return; // medzitým zavolaný stop()
    if (problem != null) {
      _problem = problem;
      _setStatus(TrackingStatus.problem);
      return;
    }

    _sub = access.service.positionStream().listen(
      _onPosition,
      onError: (Object e) async {
        final p = await access.problemFrom(e);
        if (gen != _generation) return;
        _cancel();
        _problem = p;
        _setStatus(TrackingStatus.problem);
      },
    );
    _setStatus(
      _position == null
          ? TrackingStatus.waitingForFix
          : TrackingStatus.tracking,
    );
  }

  /// Ukončí odber polohy – GPS sa vypne.
  void stop() {
    _generation++;
    _cancel();
    if (_status != TrackingStatus.problem) _setStatus(TrackingStatus.stopped);
  }

  @override
  void dispose() {
    stop();
    super.dispose();
  }

  void _onPosition(Position p) {
    _position = p;
    _status = TrackingStatus.tracking;
    notifyListeners();
  }

  void _cancel() {
    _sub?.cancel();
    _sub = null;
  }

  void _setStatus(TrackingStatus s) {
    _status = s;
    notifyListeners();
  }
}
