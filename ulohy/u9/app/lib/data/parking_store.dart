import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../model/parking.dart';

/// Aktuálne parkovanie uložené v shared_preferences – prežije reštart appky.
class ParkingStore {
  ParkingStore(this._prefs);

  static const _key = 'current_parking';
  static const _blockedKey = 'location_permission_blocked';

  final SharedPreferences _prefs;

  Future<Parking?> load() async {
    final raw = _prefs.getString(_key);
    if (raw == null) return null;
    try {
      return Parking.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } on Object {
      // Poškodený záznam radšej zahodíme, než aby appka spadla pri štarte.
      await _prefs.remove(_key);
      return null;
    }
  }

  Future<void> save(Parking parking) async {
    final ok = await _prefs.setString(_key, jsonEncode(parking.toJson()));
    if (!ok) throw StateError('Parkovanie sa nepodarilo uložiť.');
  }

  Future<void> clear() async {
    await _prefs.remove(_key);
  }

  /// Či posledná žiadosť o povolenie skončila ako „zablokované“.
  ///
  /// Geolocator na Androide vie `deniedForever` povedať iba ako výsledok
  /// žiadosti – `checkPermission()` vráti len `denied`. Preto si to pamätáme.
  bool loadPermissionBlocked() => _prefs.getBool(_blockedKey) ?? false;

  Future<void> savePermissionBlocked(bool blocked) async {
    await _prefs.setBool(_blockedKey, blocked);
  }
}
