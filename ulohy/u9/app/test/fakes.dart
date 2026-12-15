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

  /// Priebežná poloha – test do nej pridáva body.
  StreamController<Position> stream = StreamController<Position>.broadcast();

  /// Koľkokrát niekto začal / prestal odoberať polohu.
  int listens = 0;
  int cancels = 0;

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
  Stream<Position> positionStream() {
    late final StreamController<Position> c;
    late final StreamSubscription<Position> sub;
    c = StreamController<Position>(
      onListen: () {
        listens++;
        sub = stream.stream.listen(c.add, onError: c.addError);
      },
      onCancel: () {
        cancels++;
        return sub.cancel();
      },
    );
    return c.stream;
  }

  /// Počet práve bežiacich odberov polohy.
  int get activeListeners => listens - cancels;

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
