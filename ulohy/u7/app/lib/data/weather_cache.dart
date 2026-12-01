import 'weather_cache_file.dart'
    if (dart.library.js_interop) 'weather_cache_web.dart' as platform;

/// Posledná úspešná odpoveď servera pre jedno mesto.
class CachedForecast {
  /// Surový JSON z Open-Meteo – po načítaní sa parsuje tým istým kódom
  /// ako čerstvá odpoveď zo siete.
  final Map<String, dynamic> json;
  final DateTime fetchedAt;

  const CachedForecast(this.json, this.fetchedAt);

  Map<String, dynamic> toJson() => {
        'fetched_at': fetchedAt.toIso8601String(),
        'forecast': json,
      };

  static CachedForecast fromJson(Map<String, dynamic> json) => CachedForecast(
        json['forecast'] as Map<String, dynamic>,
        DateTime.parse(json['fetched_at'] as String),
      );
}

/// Cache počasia – vďaka nej appka bez siete (tunel, lietadlo) hneď ukáže
/// posledné dáta s časom aktualizácie namiesto prázdnej obrazovky.
abstract interface class WeatherCache {
  Future<CachedForecast?> read(int cityId);
  Future<void> write(int cityId, CachedForecast forecast);
  Future<void> delete(int cityId);

  /// Na mobile JSON súbory v priečinku appky, vo webovom náhľade
  /// úložisko prehliadača (web nemá súborový systém).
  factory WeatherCache() => platform.createWeatherCache();
}
