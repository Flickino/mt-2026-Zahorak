import 'package:flutter/material.dart';

import 'temperature_unit.dart';

/// Nastavenia, ktoré prežijú reštart (ukladajú sa v `shared_preferences`).
class AppSettings {
  final TemperatureUnit unit;
  final Duration refreshInterval;
  final ThemeMode themeMode;

  const AppSettings({
    this.unit = TemperatureUnit.celsius,
    this.refreshInterval = const Duration(minutes: 15),
    this.themeMode = ThemeMode.system,
  });

  /// Open-Meteo mení aktuálne počasie každých 15 minút – každá z týchto
  /// hodnôt je jeho násobkom, takže každá obnova prinesie nové dáta.
  static const refreshIntervals = [
    Duration(minutes: 15),
    Duration(minutes: 30),
    Duration(minutes: 45),
    Duration(minutes: 60),
  ];

  AppSettings copyWith({
    TemperatureUnit? unit,
    Duration? refreshInterval,
    ThemeMode? themeMode,
  }) {
    return AppSettings(
      unit: unit ?? this.unit,
      refreshInterval: refreshInterval ?? this.refreshInterval,
      themeMode: themeMode ?? this.themeMode,
    );
  }
}
