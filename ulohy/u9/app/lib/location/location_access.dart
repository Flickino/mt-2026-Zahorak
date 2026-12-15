import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';

import '../data/parking_store.dart';
import 'location_service.dart';

/// Prečo sa poloha nepodarila – každý dôvod má vlastné UI a akciu.
enum LocationProblem {
  serviceDisabled,
  denied,
  deniedForever,
  unableToDetermine,
  timeout,
  error,
}

/// Prístup k polohe: zapnutá GPS a povolenie. Jedna inštancia pre celú appku,
/// aby parkovanie aj mapa ukazovali rovnaký stav povolenia.
class LocationAccess extends ChangeNotifier {
  LocationAccess(this.service, this._store)
    : _blocked = _store.loadPermissionBlocked();

  final LocationService service;
  final ParkingStore _store;

  /// Systém povolenie zablokoval (pozri [ParkingStore.loadPermissionBlocked]).
  bool _blocked;

  LocationPermission? _permission;
  bool? _serviceEnabled;

  /// Posledný známy stav povolenia (null = ešte nezistený).
  LocationPermission? get permission => _permission;
  bool? get serviceEnabled => _serviceEnabled;
  bool get granted => isGranted(_permission);

  static bool isGranted(LocationPermission? p) =>
      p == LocationPermission.whileInUse || p == LocationPermission.always;

  /// Zistí stav bez zobrazenia dialógu – pri štarte a po návrate z nastavení.
  Future<void> refresh() async {
    try {
      _serviceEnabled = await service.isServiceEnabled();
      _permission = await _checkPermission();
    } on Object {
      _permission = LocationPermission.unableToDetermine;
    }
    notifyListeners();
  }

  /// Zabezpečí prístup k polohe, v prípade potreby sa opýta používateľa.
  ///
  /// Vráti `null`, ak je poloha dostupná, inak dôvod, prečo nie je.
  /// [onAskingUser] sa zavolá tesne pred zobrazením systémového dialógu.
  Future<LocationProblem?> ensure({VoidCallback? onAskingUser}) async {
    _serviceEnabled = await service.isServiceEnabled();
    if (_serviceEnabled != true) {
      notifyListeners();
      return LocationProblem.serviceDisabled;
    }

    var permission = await _checkPermission();
    _permission = permission;
    // Žiadame aj keď si pamätáme zablokovanie – ak je naozaj zablokované,
    // systém dialóg neukáže a hneď vráti deniedForever; ak ho používateľ
    // medzitým v nastaveniach prepol na „Opýtať sa“, dialóg sa ukáže.
    if (permission == LocationPermission.denied ||
        permission == LocationPermission.deniedForever) {
      onAskingUser?.call();
      permission = await service.requestPermission();
      await _setBlocked(permission == LocationPermission.deniedForever);
      _permission = permission;
    }
    notifyListeners();

    return switch (permission) {
      LocationPermission.denied => LocationProblem.denied,
      LocationPermission.deniedForever => LocationProblem.deniedForever,
      LocationPermission.unableToDetermine => LocationProblem.unableToDetermine,
      LocationPermission.whileInUse || LocationPermission.always => null,
    };
  }

  /// Poloha prestala fungovať počas zisťovania (vypnutá GPS / odobraté
  /// povolenie) – zosúladí stav a vráti dôvod.
  Future<LocationProblem> problemFrom(Object error) async {
    if (error is LocationServiceDisabledException) {
      _serviceEnabled = false;
      notifyListeners();
      return LocationProblem.serviceDisabled;
    }
    if (error is PermissionDeniedException) {
      try {
        _permission = await _checkPermission();
      } on Object {
        _permission = null;
      }
      notifyListeners();
      return _permission == LocationPermission.deniedForever
          ? LocationProblem.deniedForever
          : LocationProblem.denied;
    }
    return LocationProblem.error;
  }

  Future<void> openAppSettings() => service.openAppSettings();
  Future<void> openLocationSettings() => service.openLocationSettings();

  /// `checkPermission()` doplnený o zapamätané zablokovanie.
  Future<LocationPermission> _checkPermission() async {
    final p = await service.checkPermission();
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
}
