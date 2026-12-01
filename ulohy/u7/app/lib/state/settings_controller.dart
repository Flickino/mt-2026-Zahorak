import 'package:flutter/material.dart';

import '../data/settings_store.dart';
import '../model/app_settings.dart';
import '../model/temperature_unit.dart';

/// Aktuálne nastavenia. Zmena sa hneď prejaví v UI a zároveň sa uloží.
class SettingsController extends ChangeNotifier {
  SettingsController(this._store, this._settings);

  final SettingsStore _store;
  AppSettings _settings;

  AppSettings get value => _settings;
  TemperatureUnit get unit => _settings.unit;

  Future<void> setUnit(TemperatureUnit unit) async {
    _update(_settings.copyWith(unit: unit));
    await _store.saveUnit(unit);
  }

  Future<void> setRefreshInterval(Duration interval) async {
    _update(_settings.copyWith(refreshInterval: interval));
    await _store.saveRefreshInterval(interval);
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    _update(_settings.copyWith(themeMode: mode));
    await _store.saveThemeMode(mode);
  }

  void _update(AppSettings settings) {
    _settings = settings;
    notifyListeners();
  }
}
