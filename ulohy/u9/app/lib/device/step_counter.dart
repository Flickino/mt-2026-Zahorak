import 'dart:math' as math;

import 'package:flutter/services.dart';

/// Krokomer telefónu (hardvérový senzor krokov).
abstract class StepCounter {
  /// (je senzor, je povolenie fyzickej aktivity)
  Future<(bool, bool)> status();
  Future<bool> requestPermission();

  /// Celkový počet krokov od zapnutia telefónu; počúvanie zapína senzor.
  Stream<int> steps();
}

class ChannelStepCounter implements StepCounter {
  const ChannelStepCounter();

  static const _methods = MethodChannel('zaparkoval/steps');
  static const _events = EventChannel('zaparkoval/steps/stream');

  @override
  Future<(bool, bool)> status() async {
    try {
      final m = await _methods.invokeMapMethod<String, Object?>('status');
      return (m?['available'] == true, m?['granted'] == true);
    } on MissingPluginException {
      return (false, false);
    }
  }

  @override
  Future<bool> requestPermission() async {
    try {
      return await _methods.invokeMethod<bool>('requestPermission') ?? false;
    } on MissingPluginException {
      return false;
    }
  }

  @override
  Stream<int> steps() => _events.receiveBroadcastStream().map(
    (e) => ((e as Map)['steps'] as num).toInt(),
  );
}

/// Kroky na ceste k autu – kombinácia krokomeru a trasy.
///
/// Dĺžku kroku si odhadneme z toho, koľko metrov trasy už ubudlo a koľko
/// krokov to trvalo (kalibrácia počas chôdze); dovtedy 0,75 m.
class WalkSteps {
  int? _baseline;
  int _taken = 0;

  static const defaultStepMeters = 0.75;
  double stepMeters = defaultStepMeters;

  /// Kroky od otvorenia mapy.
  int get taken => _taken;

  void onCounter(int total) {
    final base = _baseline ??= total;
    // Po reštarte telefónu sa počítadlo nuluje.
    if (total < base) _baseline = total - _taken;
    _taken = total - _baseline!;
  }

  /// Simulácia: kroky dopočítané z prejdenej vzdialenosti.
  void simulate(double walkedMeters) {
    // Kroky nikdy neubúdajú, aj keď sa trasa pri prepočte o kúsok predĺži.
    _taken = math.max(_taken, (walkedMeters / defaultStepMeters).round());
  }

  /// Prepočet dĺžky kroku podľa reálne prejdenej trasy.
  void calibrate(double walkedMeters) {
    if (_taken < 20 || walkedMeters < 15) return;
    stepMeters = (walkedMeters / _taken).clamp(0.45, 1.1);
  }

  int remaining(double meters) => (meters / stepMeters).ceil();
}
