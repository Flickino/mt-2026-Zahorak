import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../model/city.dart';

/// Chyba, ktorej text sa dá rovno ukázať používateľovi.
class ApiException implements Exception {
  final String message;

  /// `true`, keď sa na server vôbec nepodarilo dostať (bez siete, tunel,
  /// vypršal časový limit) – vtedy appka ukazuje uložené dáta ako offline.
  final bool isNetwork;

  const ApiException(this.message, {this.isNetwork = false});

  @override
  String toString() => message;
}

/// Jediná trieda, ktorá komunikuje so serverom Open-Meteo (bez API kľúča).
class OpenMeteoApi {
  OpenMeteoApi({
    http.Client? client,
    this.timeout = const Duration(seconds: 10),
  }) : _client = client ?? http.Client();

  final http.Client _client;

  /// Bez limitu by požiadavka v tuneli (mobilné dáta „zapnuté“, ale nič
  /// neprechádza) visela donekonečna a appka by ostala na spinneri.
  final Duration timeout;

  static const _forecastHost = 'api.open-meteo.com';
  static const _geocodingHost = 'geocoding-api.open-meteo.com';

  /// Vyhľadanie mesta podľa názvu.
  Future<List<City>> searchCities(String query) async {
    final uri = Uri.https(_geocodingHost, '/v1/search', {
      'name': query,
      'count': '10',
      'language': 'sk',
      'format': 'json',
    });
    final json = await _getJson(uri) as Map<String, dynamic>;
    // Keď sa nič nenájde, pole `results` v odpovedi úplne chýba.
    final results = json['results'] as List<dynamic>? ?? const [];
    return results
        .map((item) => City.fromGeocoding(item as Map<String, dynamic>))
        .toList();
  }

  /// Počasie pre všetky mestá **jednou požiadavkou** – Open-Meteo prijme
  /// zoznam súradníc a vráti pole odpovedí v rovnakom poradí.
  ///
  /// Vracia surový JSON každého mesta, aby sa dal uložiť do cache a neskôr
  /// rozparsovať tým istým kódom ako čerstvá odpoveď.
  Future<List<Map<String, dynamic>>> fetchForecastJson(
    List<City> cities,
  ) async {
    if (cities.isEmpty) return const [];
    final uri = Uri.https(_forecastHost, '/v1/forecast', {
      'latitude': cities.map((c) => c.latitude.toStringAsFixed(4)).join(','),
      'longitude': cities.map((c) => c.longitude.toStringAsFixed(4)).join(','),
      'current':
          'temperature_2m,apparent_temperature,relative_humidity_2m,'
          'weather_code,wind_speed_10m,is_day',
      'hourly': 'temperature_2m,weather_code,precipitation_probability,is_day',
      'daily':
          'weather_code,temperature_2m_max,temperature_2m_min,'
          'precipitation_probability_max',
      'timezone': 'auto',
      'forecast_days': '7',
    });
    final json = await _getJson(uri);
    // Pre jedno mesto príde objekt, pre viac miest pole.
    final list = json is List ? json : [json];
    if (list.length != cities.length) {
      throw const ApiException('Server vrátil neúplné údaje.');
    }
    return list.cast<Map<String, dynamic>>();
  }

  Future<Object?> _getJson(Uri uri) async {
    final http.Response response;
    try {
      response = await _client.get(uri).timeout(timeout);
    } on TimeoutException {
      throw const ApiException(
        'Server neodpovedá – skontroluj pripojenie.',
        isNetwork: true,
      );
    } on http.ClientException {
      // Na mobile sem patrí aj SocketException (balík http ju zabalí).
      throw const ApiException('Bez pripojenia k internetu.', isNetwork: true);
    }

    if (response.statusCode != 200) {
      var message = 'Chyba servera (${response.statusCode}).';
      try {
        final reason = (jsonDecode(response.body) as Map)['reason'];
        if (reason is String) message = '$message $reason';
      } catch (_) {
        // Telo chyby nie je JSON – stačí stavový kód.
      }
      throw ApiException(message);
    }

    try {
      return jsonDecode(utf8.decode(response.bodyBytes));
    } on FormatException {
      throw const ApiException('Server vrátil neplatnú odpoveď.');
    }
  }
}
