import 'dart:async';

import 'package:geolocator/geolocator.dart';
import 'package:zaparkoval/device/device_signals.dart';
import 'package:zaparkoval/device/step_counter.dart';
import 'package:zaparkoval/location/location_service.dart';
import 'package:zaparkoval/state/ticket_reminder.dart';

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

/// Falošný Glyph / blesk / vibrácie – zapisuje, čo appka zavolala.
class FakeDeviceSignals implements DeviceSignals {
  FakeDeviceSignals({this.hasGlyph = true});

  final bool hasGlyph;
  bool open = false;
  final calls = <String>[];
  final progress = <int>[];

  @override
  Future<GlyphStatus> glyphStatus() async => hasGlyph
      ? GlyphStatus(
          device: 'A069',
          connected: true,
          registered: true,
          sessionOpen: open,
        )
      : GlyphStatus.none;

  @override
  Future<bool> glyphOpen() async {
    calls.add('open');
    open = hasGlyph;
    return open;
  }

  @override
  Future<void> glyphClose() async {
    calls.add('close');
    open = false;
  }

  @override
  Future<bool> glyphProgress(int percent) async {
    progress.add(percent);
    return open;
  }

  @override
  Future<bool> glyphBlink({int periodMs = 700, int cycles = 20}) async {
    calls.add('blink');
    return open;
  }

  @override
  Future<void> glyphOff() async => calls.add('off');

  @override
  Future<bool> torchBlink({int times = 6}) async {
    calls.add('torch');
    return true;
  }

  @override
  Future<void> vibrate(List<int> pattern) async => calls.add('vibrate');
}

/// Falošný krokomer – test posiela celkový počet krokov.
class FakeStepCounter implements StepCounter {
  bool available = true;
  bool granted = true;
  bool answer = true;
  int requests = 0;
  final controller = StreamController<int>.broadcast();

  @override
  Future<(bool, bool)> status() async => (available, granted);

  @override
  Future<bool> requestPermission() async {
    requests++;
    granted = answer;
    return answer;
  }

  @override
  Stream<int> steps() => controller.stream;
}

/// Zapisuje plánovanie pripomienok lístka.
class FakeTicketReminder implements TicketReminder {
  bool exact = true;
  final scheduled = <DateTime>[];
  int cancels = 0;
  int exactRequests = 0;

  @override
  Future<void> schedule(DateTime paidUntil, {required DateTime now}) async =>
      scheduled.add(paidUntil);

  @override
  Future<void> cancel() async => cancels++;

  @override
  Future<bool> canBeExact() async => exact;

  @override
  Future<void> requestExact() async => exactRequests++;
}
