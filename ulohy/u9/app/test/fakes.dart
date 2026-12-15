import 'dart:async';

import 'package:geolocator/geolocator.dart';
import 'package:zaparkoval/location/location_service.dart';

Position fakePosition(double lat, double lon, {double accuracy = 8}) =>
    Position(
      latitude: lat,
      longitude: lon,
      timestamp: DateTime(2026, 12, 15),
      accuracy: accuracy,
      altitude: 0,
      altitudeAccuracy: 0,
      heading: 0,
      headingAccuracy: 0,
      speed: 0,
      speedAccuracy: 0,
    );

/// Falošná služba polohy – test nastaví, čo „telefón“ odpovie.
class FakeLocationService implements LocationService {
  bool serviceEnabled = true;
  LocationPermission permission = LocationPermission.denied;

  /// Čo vráti systémový dialóg povolenia.
  LocationPermission answerToRequest = LocationPermission.whileInUse;

  Position position = fakePosition(48.3774, 17.5872);

  /// Ak je nastavené, [currentPosition] vyhodí túto chybu.
  Object? positionError;

  /// Ak je nastavené, [currentPosition] čaká na tento completer.
  Completer<Position>? pendingPosition;

  /// Ako geolocator na Androide: `checkPermission()` nevie `deniedForever`,
  /// vráti namiesto neho `denied`.
  bool checkHidesDeniedForever = false;

  int requestCount = 0;
  int appSettingsOpened = 0;
  int locationSettingsOpened = 0;

  @override
  Future<bool> isServiceEnabled() async => serviceEnabled;

  @override
  Future<LocationPermission> checkPermission() async =>
      checkHidesDeniedForever && permission == LocationPermission.deniedForever
      ? LocationPermission.denied
      : permission;

  @override
  Future<LocationPermission> requestPermission() async {
    requestCount++;
    // Zablokované povolenie systém už neukáže, rovno vráti deniedForever.
    if (permission != LocationPermission.deniedForever) {
      permission = answerToRequest;
    }
    return permission;
  }

  @override
  Future<Position> currentPosition({required Duration timeLimit}) async {
    final pending = pendingPosition;
    if (pending != null) return pending.future;
    final e = positionError;
    if (e != null) throw e;
    return position;
  }

  @override
  Future<bool> openAppSettings() async {
    appSettingsOpened++;
    return true;
  }

  @override
  Future<bool> openLocationSettings() async {
    locationSettingsOpened++;
    return true;
  }
}
