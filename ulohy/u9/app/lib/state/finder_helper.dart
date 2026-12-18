import 'dart:async';

import 'package:flutter/foundation.dart';

import '../device/device_signals.dart';
import '../device/step_counter.dart';
import 'tracking_controller.dart';

/// Pomocník pri hľadaní auta, ktorý využíva samotné zariadenie:
///
/// * **Glyph** (Nothing) ukazuje priebeh cesty k autu a pri „Si pri aute“ bliká,
/// * na telefóne bez Glyph záložne blikne **blesk**, vždy aj **vibrácie**,
/// * **krokomer** počíta kroky na ceste a odhadne, koľko ešte zostáva.
///
/// Beží len kým je otvorená mapa – rovnako ako odber polohy.
class FinderHelper extends ChangeNotifier {
  FinderHelper({
    required this.signals,
    required this.counter,
    this.simulated = false,
  });

  final DeviceSignals signals;
  final StepCounter counter;

  /// Simulovaná trasa: kroky sa dopočítajú z prejdenej vzdialenosti.
  final bool simulated;

  final walk = WalkSteps();

  GlyphStatus _glyph = GlyphStatus.none;
  bool _running = false;
  bool _signalling = false;
  int? _lastPercent;
  bool _stepsActive = false;
  String? _stepsProblem;
  StreamSubscription<int>? _stepSub;

  GlyphStatus get glyph => _glyph;
  bool get glyphReady => _glyph.ready;

  /// Práve signalizujeme „Si pri aute“ (Glyph / blesk + vibrácie).
  bool get signalling => _signalling;
  bool get stepsActive => _stepsActive || simulated;
  String? get stepsProblem => _stepsProblem;
  int? get glyphPercent => _lastPercent;

  Future<void> start() async {
    if (_running) return;
    _running = true;
    await signals.glyphOpen();
    _glyph = await signals.glyphStatus();
    notifyListeners();
    if (!simulated) await _startSteps();
  }

  Future<void> _startSteps() async {
    var (available, granted) = await counter.status();
    if (!available) {
      _stepsProblem = 'Telefón nemá krokomer';
    } else {
      if (!granted) granted = await counter.requestPermission();
      if (!granted) {
        _stepsProblem = 'Krokomer nie je povolený';
      } else if (_running) {
        _stepsProblem = null;
        _stepSub = counter.steps().listen(
          (total) {
            walk.onCounter(total);
            _stepsActive = true;
            notifyListeners();
          },
          onError: (Object e) {
            _stepsProblem = 'Krokomer nefunguje';
            notifyListeners();
          },
        );
      }
    }
    notifyListeners();
  }

  void stop() {
    if (!_running) return;
    _running = false;
    _stepSub?.cancel(); // vypne senzor krokov
    _stepSub = null;
    _stepsActive = false;
    _signalling = false;
    _lastPercent = null;
    signals.glyphOff();
    signals.glyphClose();
  }

  /// Volá mapa pri každej zmene polohy.
  void update(TrackingController t) {
    if (!_running) return;
    if (simulated) {
      walk.simulate(t.walkedMeters);
    } else {
      walk.calibrate(t.walkedMeters);
    }

    if (t.nearCar) {
      if (!_signalling) {
        _signalling = true;
        _signalArrival();
      }
    } else {
      if (_signalling) {
        _signalling = false;
        signals.glyphOff();
      }
      if (glyphReady) {
        final percent = (t.progress * 100).round();
        if (percent != _lastPercent) {
          _lastPercent = percent;
          signals.glyphProgress(percent);
        }
      }
    }
    notifyListeners();
  }

  void _signalArrival() {
    if (glyphReady) {
      signals.glyphBlink(periodMs: 600, cycles: 40);
    } else {
      signals.torchBlink(times: 6);
    }
    signals.vibrate([0, 400, 150, 400, 150, 600]);
  }

  @override
  void dispose() {
    stop();
    super.dispose();
  }
}
