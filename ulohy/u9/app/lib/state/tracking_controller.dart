import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';

import '../location/location_access.dart';
import '../routing/walk_graph.dart';

/// Stav mapy chodníkov pre hľadanie trasy.
enum RouteStatus {
  /// Trasa sa nehľadá (bez zdroja grafu) – ukazuje sa priama čiara.
  off,

  /// Sťahuje / načítava sa mapa chodníkov.
  loading,

  /// Trasa po chodníkoch je k dispozícii.
  ready,

  /// Graf sa nepodarilo získať, som mimo oblasti alebo cesta neexistuje –
  /// náhradne priama čiara.
  unavailable,
}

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
    this.loadGraph,
    this.covers,
  });

  final LocationAccess access;
  final LatLng car;

  /// Zdroj mapy chodníkov pre A* (null = len priama čiara).
  final Future<WalkGraph> Function()? loadGraph;

  /// Je moja poloha v oblasti, pre ktorú máme graf?
  final bool Function(LatLng me)? covers;

  WalkGraph? _graph;
  RouteStatus _routeStatus = RouteStatus.off;
  String? _routeError;
  WalkRoute? _route;
  double? _firstRouteMeters;
  double? _firstDistance;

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

  RouteStatus get routeStatus => _routeStatus;
  String? get routeError => _routeError;

  /// Aktuálna trasa po chodníkoch (null = priama čiara).
  WalkRoute? get route => _routeStatus == RouteStatus.ready ? _route : null;

  /// Koľko metrov ešte zostáva – po trase, inak vzdušne.
  double? get remainingMeters => route?.meters ?? distanceToCar;

  /// Podiel prejdenej cesty 0..1 od prvej nájdenej trasy (pre Glyph).
  double get progress {
    final first = _firstRouteMeters;
    final left = remainingMeters;
    if (nearCar) return 1;
    if (first == null || left == null || first <= 0) return 0;
    return (1 - left / first).clamp(0.0, 1.0);
  }

  /// Koľko metrov cesty k autu už ubudlo od otvorenia mapy.
  double get walkedMeters {
    final first = _firstRouteMeters ?? _firstDistance;
    final left = remainingMeters;
    if (first == null || left == null) return 0;
    return math.max(0, first - left);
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
    _loadGraphOnce();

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
    _firstDistance ??= distanceToCar;
    _updateRoute();
    notifyListeners();
  }

  void _loadGraphOnce() {
    final load = loadGraph;
    if (load == null || _routeStatus != RouteStatus.off) return;
    _routeStatus = RouteStatus.loading;
    load().then(
      (g) {
        _graph = g;
        _routeStatus = RouteStatus.ready;
        _updateRoute();
        notifyListeners();
      },
      onError: (Object e) {
        _routeStatus = RouteStatus.unavailable;
        _routeError = 'Mapu chodníkov sa nepodarilo načítať';
        notifyListeners();
      },
    );
  }

  /// Trasu prepočítame pri každej novej polohe – A* na grafe mesta trvá
  /// pár milisekúnd, takže zídenie z trasy sa prejaví hneď (prepočet).
  void _updateRoute() {
    final g = _graph;
    final m = me;
    if (g == null || m == null) return;
    if (covers != null && !covers!(m)) {
      _route = null;
      _routeStatus = RouteStatus.unavailable;
      _routeError = 'Si mimo stiahnutej oblasti';
      return;
    }
    final r = g.route(m, car);
    if (r == null) {
      _route = null;
      _routeStatus = RouteStatus.unavailable;
      _routeError = 'Po chodníkoch sa k autu nedá dostať';
      return;
    }
    _route = r;
    _routeStatus = RouteStatus.ready;
    _routeError = null;
    _firstRouteMeters ??= r.meters;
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
