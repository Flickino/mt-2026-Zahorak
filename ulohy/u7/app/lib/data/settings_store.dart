import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../model/app_settings.dart';
import '../model/temperature_unit.dart';

/// Nastavenia v `shared_preferences` – pár malých hodnôt typu kľúč–hodnota,
/// na ktoré netreba dotazy ani databázu.
class SettingsStore {
  SettingsStore({SharedPreferencesAsync? prefs})
      : _prefs = prefs ?? SharedPreferencesAsync();

  final SharedPreferencesAsync _prefs;

  static const _unitKey = 'temperature_unit';
  static const _intervalKey = 'refresh_interval_minutes';
  static const _themeKey = 'theme_mode';

  /// Načíta nastavenia. Chýbajúca alebo neznáma hodnota (napr. zo staršej
  /// verzie appky) sa nahradí predvolenou.
  Future<AppSettings> load() async {
    const defaults = AppSettings();
    final unitName = await _prefs.getString(_unitKey);
    final minutes = await _prefs.getInt(_intervalKey);
    final themeName = await _prefs.getString(_themeKey);

    final interval = AppSettings.refreshIntervals
        .where((d) => d.inMinutes == minutes)
        .firstOrNull;

    return AppSettings(
      unit: TemperatureUnit.values.asNameMap()[unitName] ?? defaults.unit,
      refreshInterval: interval ?? defaults.refreshInterval,
      themeMode: ThemeMode.values.asNameMap()[themeName] ?? defaults.themeMode,
    );
  }

  Future<void> saveUnit(TemperatureUnit unit) =>
      _prefs.setString(_unitKey, unit.name);

  Future<void> saveRefreshInterval(Duration interval) =>
      _prefs.setInt(_intervalKey, interval.inMinutes);

  Future<void> saveThemeMode(ThemeMode mode) =>
      _prefs.setString(_themeKey, mode.name);
}
