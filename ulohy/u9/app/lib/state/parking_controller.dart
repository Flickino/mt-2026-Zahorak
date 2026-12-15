import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';

import '../data/parking_store.dart';
import '../location/location_service.dart';
import '../model/parking.dart';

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

/// Prečo sa poloha nepodarila – každý dôvod má vlastné UI a akciu.
enum LocationProblem {
  serviceDisabled,
  denied,
  deniedForever,
  unableToDetermine,
  timeout,
  error,
}

class ParkingController extends ChangeNotifier {
  ParkingController({
    required this._store,
    required this._location,
    this.locateTimeout = const Duration(seconds: 20),
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

  final ParkingStore _store;
  final LocationService _location;
  final DateTime Function() _clock;
  final Duration locateTimeout;

  bool _loaded = false;
  Parking? _parking;
  LocatePhase _phase = LocatePhase.idle;
  LocationProblem? _problem;
  LocationPermission? _permission;
  bool? _serviceEnabled;
  String? _errorDetail;

  /// Systém povolenie zablokoval (pozri [ParkingStore.loadPermissionBlocked]).
  bool _blocked = false;

  /// Uložené parkovanie je načítané (pri štarte appky chvíľu nie je).
  bool get loaded => _loaded;
  Parking? get parking => _parking;
  bool get isParked => _parking != null;
  LocatePhase get phase => _phase;
  bool get busy => _phase != LocatePhase.idle;
  LocationProblem? get problem => _problem;

  /// Posledný známy stav povolenia (null = ešte nezistený).
  LocationPermission? get permission => _permission;
  bool? get serviceEnabled => _serviceEnabled;
  String? get errorDetail => _errorDetail;

  Future<void> init() async {
    _parking = await _store.load();
    _blocked = _store.loadPermissionBlocked();
    _loaded = true;
    notifyListeners();
    await refreshPermission();
  }

  /// Zistí stav povolenia bez zobrazenia dialógu – pri štarte a po návrate
  /// z nastavení, aby sa obrazovka zosúladila s tým, čo používateľ zmenil.
  Future<void> refreshPermission() async {
    if (busy) return;
    try {
      _serviceEnabled = await _location.isServiceEnabled();
      _permission = await _checkPermission();
    } on Object {
      _permission = LocationPermission.unableToDetermine;
    }
    final p = _problem;
    final granted = _isGranted(_permission);
    // Ak používateľ problém medzitým vyriešil v nastaveniach, hlášku schováme.
    if ((p == LocationProblem.serviceDisabled && _serviceEnabled == true) ||
        ((p == LocationProblem.denied ||
                p == LocationProblem.deniedForever ||
                p == LocationProblem.unableToDetermine) &&
            granted)) {
      _problem = null;
    }
    notifyListeners();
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
      _serviceEnabled = await _location.isServiceEnabled();
      if (_serviceEnabled != true) {
        return _fail(LocationProblem.serviceDisabled);
      }

      var permission = await _checkPermission();
      _permission = permission;
      // Žiadame aj keď si pamätáme zablokovanie – ak je naozaj zablokované,
      // systém dialóg neukáže a hneď vráti deniedForever; ak ho používateľ
      // medzitým v nastaveniach prepol na „Opýtať sa“, dialóg sa ukáže.
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        _setPhase(LocatePhase.waitingForPermission);
        permission = await _location.requestPermission();
        await _setBlocked(permission == LocationPermission.deniedForever);
        _permission = permission;
      }

      switch (permission) {
        case LocationPermission.denied:
          return _fail(LocationProblem.denied);
        case LocationPermission.deniedForever:
          return _fail(LocationProblem.deniedForever);
        case LocationPermission.unableToDetermine:
          return _fail(LocationProblem.unableToDetermine);
        case LocationPermission.whileInUse:
        case LocationPermission.always:
          break;
      }

      _setPhase(LocatePhase.locating);
      final pos = await _location.currentPosition(timeLimit: locateTimeout);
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
    } on LocationServiceDisabledException {
      _serviceEnabled = false;
      return _fail(LocationProblem.serviceDisabled);
    } on PermissionDeniedException {
      _permission = await _safeCheckPermission();
      return _fail(
        _permission == LocationPermission.deniedForever
            ? LocationProblem.deniedForever
            : LocationProblem.denied,
      );
    } on Object catch (e) {
      _errorDetail = e.toString();
      return _fail(LocationProblem.error);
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

  Future<void> openAppSettings() => _location.openAppSettings();
  Future<void> openLocationSettings() => _location.openLocationSettings();

  static bool _isGranted(LocationPermission? p) =>
      p == LocationPermission.whileInUse || p == LocationPermission.always;

  Future<LocationPermission?> _safeCheckPermission() async {
    try {
      return await _checkPermission();
    } on Object {
      return null;
    }
  }

  /// `checkPermission()` doplnený o zapamätané zablokovanie.
  Future<LocationPermission> _checkPermission() async {
    final p = await _location.checkPermission();
    if (p == LocationPermission.denied && _blocked) {
      return LocationPermission.deniedForever;
    }
    if (p != LocationPermission.denied) {
      await _setBlocked(p == LocationPermission.deniedForever);
    }
    return p;
  }

  Future<void> _setBlocked(bool blocked) async {
    if (_blocked == blocked) return;
    _blocked = blocked;
    await _store.savePermissionBlocked(blocked);
  }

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
