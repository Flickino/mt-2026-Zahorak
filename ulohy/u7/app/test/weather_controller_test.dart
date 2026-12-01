import 'dart:async';
import 'dart:convert';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:pocasie/api/open_meteo_api.dart';
import 'package:pocasie/data/city_repository.dart';
import 'package:pocasie/data/weather_cache.dart';
import 'package:pocasie/model/city.dart';
import 'package:pocasie/state/weather_controller.dart';

const trnava = City(
  id: 3057124,
  name: 'Trnava',
  latitude: 48.3777,
  longitude: 17.5860,
);

/// Minimálna odpoveď Open-Meteo pre jedno mesto.
Map<String, dynamic> forecastJson(double temperature) => {
      'utc_offset_seconds': 3600,
      'current': {
        'time': '2026-12-01T13:00',
        'temperature_2m': temperature,
        'weather_code': 2,
        'is_day': 1,
      },
      'hourly': {
        'time': ['2026-12-01T13:00', '2026-12-01T14:00'],
        'temperature_2m': [temperature, null],
        'weather_code': [2, 3],
      },
      'daily': {
        'time': ['2026-12-01'],
        'weather_code': [3],
        'temperature_2m_max': [temperature + 2],
        'temperature_2m_min': [temperature - 3],
      },
    };

class MemoryWeatherCache implements WeatherCache {
  final Map<int, CachedForecast> data = {};

  @override
  Future<CachedForecast?> read(int cityId) async => data[cityId];

  @override
  Future<void> write(int cityId, CachedForecast forecast) async =>
      data[cityId] = forecast;

  @override
  Future<void> delete(int cityId) async => data.remove(cityId);
}

class FakeConnectivity implements Connectivity {
  FakeConnectivity(this.current);

  List<ConnectivityResult> current;
  final _changes = StreamController<List<ConnectivityResult>>.broadcast();

  void change(List<ConnectivityResult> results) {
    current = results;
    _changes.add(results);
  }

  @override
  Future<List<ConnectivityResult>> checkConnectivity() async => current;

  @override
  Stream<List<ConnectivityResult>> get onConnectivityChanged => _changes.stream;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late InMemoryCityRepository cities;
  late MemoryWeatherCache cache;
  late int requests;

  setUp(() async {
    cities = InMemoryCityRepository();
    await cities.add(trnava);
    cache = MemoryWeatherCache();
    requests = 0;
  });

  WeatherController create(
    Future<http.Response> Function(http.Request) server, {
    List<ConnectivityResult> network = const [ConnectivityResult.mobile],
    FakeConnectivity? connectivity,
  }) {
    return WeatherController(
      api: OpenMeteoApi(
        client: MockClient((request) {
          requests++;
          return server(request);
        }),
      ),
      cities: cities,
      cache: cache,
      connectivity: connectivity ?? FakeConnectivity(network),
    );
  }

  test('v tuneli: pri štarte ukáže uložené dáta a nič nezmaže', () async {
    final threeHoursAgo = DateTime.now().subtract(const Duration(hours: 3));
    cache.data[trnava.id] = CachedForecast(forecastJson(-4), threeHoursAgo);

    // Mobilné dáta sú „zapnuté“, ale požiadavka neprejde.
    final controller = create((_) => throw http.ClientException('tunel'));
    await controller.start();

    expect(requests, 1, reason: 'staré dáta → pokus o obnovu');
    expect(controller.isOffline, isTrue);
    expect(controller.error, isNull);
    expect(controller.weatherFor(trnava.id)!.weather.current.temperature, -4);
    expect(controller.lastUpdated, threeHoursAgo);
    expect(cache.data[trnava.id]!.fetchedAt, threeHoursAgo);
    controller.dispose();
  });

  test('bez siete sa na server nechodí, po návrate siete sa obnoví', () async {
    cache.data[trnava.id] = CachedForecast(
      forecastJson(-4),
      DateTime.now().subtract(const Duration(hours: 3)),
    );
    final connectivity = FakeConnectivity([ConnectivityResult.none]);
    final controller = create(
      (_) async => http.Response(jsonEncode(forecastJson(1.5)), 200),
      connectivity: connectivity,
    );

    await controller.start();
    expect(requests, 0);
    expect(controller.isOffline, isTrue);

    connectivity.change([ConnectivityResult.wifi]);
    await pumpEventQueue();

    expect(requests, 1);
    expect(controller.isOffline, isFalse);
    expect(controller.weatherFor(trnava.id)!.weather.current.temperature, 1.5);
    expect(cache.data[trnava.id]!.json['current']['temperature_2m'], 1.5);
    controller.dispose();
  });

  test('chyba servera nechá staré dáta a ukáže hlášku', () async {
    cache.data[trnava.id] = CachedForecast(
      forecastJson(-4),
      DateTime.now().subtract(const Duration(hours: 1)),
    );
    final controller = create(
      (_) async => http.Response('{"reason":"Overloaded"}', 503),
    );
    await controller.start();

    expect(controller.isOffline, isFalse);
    expect(controller.error, contains('503'));
    expect(controller.weatherFor(trnava.id)!.weather.current.temperature, -4);
    controller.dispose();
  });

  test('čerstvé dáta z cache sa pri štarte neobnovujú', () async {
    cache.data[trnava.id] = CachedForecast(
      forecastJson(-4),
      DateTime.now().subtract(const Duration(minutes: 5)),
    );
    final controller = create(
      (_) async => http.Response(jsonEncode(forecastJson(9)), 200),
    );
    await controller.start();

    expect(requests, 0);
    expect(controller.weatherFor(trnava.id)!.weather.current.temperature, -4);
    controller.dispose();
  });
}
