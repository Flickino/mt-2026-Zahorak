import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';

import '../data/parking_store.dart';
import '../location/location_access.dart';
import '../location/location_service.dart';
import '../model/parking.dart';

export '../location/location_access.dart' show LocationProblem;

/// Čo práve robíme pri zisťovaní polohy – používateľ to vidí na obrazovke.
enum LocatePhase {
  idle,

  /// Overujeme, či je zapnutá poloha a aké je povolenie.
  checking,

  /// Systémový dialóg povolenia je otvorený, čakáme na používateľa.
  waitingForPermission,

  /// Povolenie máme, čakáme na GPS fix.
  locating,
}

class ParkingController extends ChangeNotifier {
  ParkingController({
    required ParkingStore store,
    required LocationService location,
    this.locateTimeout = const Duration(seconds: 20),
    DateTime Function()? clock,
  }) : _store = store,
       access = LocationAccess(location, store),
       _clock = clock ?? DateTime.now {
    access.addListener(notifyListeners);
  }

  final ParkingStore _store;

  /// Zdieľaný prístup k polohe – používa ho aj mapa.
  final LocationAccess access;
  final DateTime Function() _clock;
  final Duration locateTimeout;

  bool _loaded = false;
  Parking? _parking;
  LocatePhase _phase = LocatePhase.idle;
  LocationProblem? _problem;
  String? _errorDetail;

  /// Uložené parkovanie je načítané (pri štarte appky chvíľu nie je).
  bool get loaded => _loaded;
  Parking? get parking => _parking;
  bool get isParked => _parking != null;
  LocatePhase get phase => _phase;
  bool get busy => _phase != LocatePhase.idle;
  LocationProblem? get problem => _problem;

  /// Posledný známy stav povolenia (null = ešte nezistený).
  LocationPermission? get permission => access.permission;
  bool? get serviceEnabled => access.serviceEnabled;
  String? get errorDetail => _errorDetail;

  Future<void> init() async {
    _parking = await _store.load();
    _loaded = true;
    notifyListeners();
    await refreshPermission();
  }

  /// Zistí stav povolenia bez zobrazenia dialógu – pri štarte a po návrate
  /// z nastavení, aby sa obrazovka zosúladila s tým, čo používateľ zmenil.
  Future<void> refreshPermission() async {
    if (busy) return;
    await access.refresh();
    final p = _problem;
    // Ak používateľ problém medzitým vyriešil v nastaveniach, hlášku schováme.
    if ((p == LocationProblem.serviceDisabled &&
            access.serviceEnabled == true) ||
        ((p == LocationProblem.denied ||
                p == LocationProblem.deniedForever ||
                p == LocationProblem.unableToDetermine) &&
            access.granted)) {
      _problem = null;
      notifyListeners();
    }
  }

  /// Uloží aktuálnu polohu ako nové parkovanie.
  ///
  /// Prípadné potvrdenie prepísania rieši UI ešte pred volaním. Staré
  /// parkovanie sa prepíše až keď máme novú polohu – ak sa ju nepodarí zistiť,
  /// pôvodné parkovanie zostane.
  Future<bool> parkHere() async {
    if (busy) return false;
    _problem = null;
    _errorDetail = null;
    _setPhase(LocatePhase.checking);

    try {
      final problem = await access.ensure(
        onAskingUser: () => _setPhase(LocatePhase.waitingForPermission),
      );
      if (problem != null) return _fail(problem);

      _setPhase(LocatePhase.locating);
      final pos = await access.service.currentPosition(
        timeLimit: locateTimeout,
      );
      final parking = Parking(
        latitude: pos.latitude,
        longitude: pos.longitude,
        accuracy: pos.accuracy,
        startedAt: _clock(),
      );
      await _store.save(parking);
      _parking = parking;
      _setPhase(LocatePhase.idle);
      return true;
    } on TimeoutException {
      return _fail(LocationProblem.timeout);
    } on Object catch (e) {
      final problem = await access.problemFrom(e);
      if (problem == LocationProblem.error) _errorDetail = e.toString();
      return _fail(problem);
    }
  }

  Future<void> endParking() async {
    if (busy) return;
    await _store.clear();
    _parking = null;
    notifyListeners();
  }

  void dismissProblem() {
    _problem = null;
    _errorDetail = null;
    notifyListeners();
  }

  Future<void> openAppSettings() => access.openAppSettings();
  Future<void> openLocationSettings() => access.openLocationSettings();

  bool _fail(LocationProblem problem) {
    _problem = problem;
    _phase = LocatePhase.idle;
    notifyListeners();
    return false;
  }

  void _setPhase(LocatePhase phase) {
    _phase = phase;
    notifyListeners();
  }
}
