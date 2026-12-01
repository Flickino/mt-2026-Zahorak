import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import 'weather_cache.dart';

WeatherCache createWeatherCache() => WebWeatherCache();

/// Iba pre webový náhľad – prehliadač nemá súborový systém, preto sa ten
/// istý JSON ukladá do jeho úložiska (`localStorage`).
class WebWeatherCache implements WeatherCache {
  final _prefs = SharedPreferencesAsync();

  String _key(int cityId) => 'weather_cache_$cityId';

  @override
  Future<CachedForecast?> read(int cityId) async {
    final text = await _prefs.getString(_key(cityId));
    if (text == null) return null;
    try {
      return CachedForecast.fromJson(jsonDecode(text) as Map<String, dynamic>);
    } catch (_) {
      await _prefs.remove(_key(cityId));
      return null;
    }
  }

  @override
  Future<void> write(int cityId, CachedForecast forecast) =>
      _prefs.setString(_key(cityId), jsonEncode(forecast.toJson()));

  @override
  Future<void> delete(int cityId) => _prefs.remove(_key(cityId));
}
