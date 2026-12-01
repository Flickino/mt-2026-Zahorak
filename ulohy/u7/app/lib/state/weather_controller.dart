import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/widgets.dart';

import '../api/open_meteo_api.dart';
import '../data/city_repository.dart';
import '../data/measurement_repository.dart';
import '../data/weather_cache.dart';
import '../model/city.dart';
import '../model/weather.dart';

/// Počasie mesta spolu s časom, kedy bolo stiahnuté.
class CityWeather {
  final Weather weather;
  final DateTime fetchedAt;

  /// Surová odpoveď – kvôli zápisu do cache (aj pri „Späť“ po odstránení).
  final Map<String, dynamic> json;

  const CityWeather(this.weather, this.fetchedAt, this.json);

  factory CityWeather.fromCache(CachedForecast cached) =>
      CityWeather(Weather.fromJson(cached.json), cached.fetchedAt, cached.json);
}

/// Stav hlavnej časti appky: moje mestá, ich počasie a automatická obnova.
///
/// - Obnova beží **iba keď je appka na obrazovke** – na pozadí sa časovač
///   zastaví, po návrate sa staré dáta obnovia hneď.
/// - Pri štarte sa najprv ukážu **uložené dáta** a až potom sa ide na sieť –
///   appka otvorená v tuneli tak nezostane prázdna.
/// - Neúspešná obnova dáta **nemaže**, iba nastaví [error] / [isOffline].
class WeatherController extends ChangeNotifier {
  WeatherController({
    required this.api,
    required CityRepository cities,
    required this._cache,
    this.history,
    Connectivity? connectivity,
    this._refreshInterval = const Duration(minutes: 15),
  }) : _repository = cities,
       _connectivity = connectivity ?? Connectivity();

  final OpenMeteoApi api;

  /// Vlastná história meraní (časť 5) – každá úspešná obnova do nej zapíše
  /// aktuálnu teplotu. V testoch môže chýbať.
  final MeasurementRepository? history;

  final CityRepository _repository;
  final WeatherCache _cache;
  final Connectivity _connectivity;

  List<City> _cities = const [];
  final Map<int, CityWeather> _weather = {};
  final Set<int> _loadingCities = {};
  bool _loading = true;
  bool _refreshing = false;
  String? _error;
  bool _offline = false;

  /// Systém hlási, že nie je žiadne pripojenie – vtedy sa na server ani
  /// nepokúšame. Opačne to neplatí: „pripojený“ v tuneli neznamená, že
  /// požiadavka prejde, to rieši časový limit v [OpenMeteoApi].
  bool _noConnection = false;

  Duration _refreshInterval;
  Timer? _timer;
  AppLifecycleListener? _lifecycle;
  StreamSubscription<List<ConnectivityResult>>? _connectivitySub;
  bool _visible = true;

  List<City> get cities => _cities;
  CityWeather? weatherFor(int cityId) => _weather[cityId];

  /// Mestá sa ešte len načítavajú z úložiska.
  bool get isLoading => _loading;
  bool get isRefreshing => _refreshing;
  bool isLoadingCity(int cityId) =>
      _refreshing || _loadingCities.contains(cityId);

  /// Posledná chyba obnovy – staré dáta pritom zostávajú na obrazovke.
  String? get error => _error;

  /// Server je nedostupný (bez siete, tunel, časový limit).
  bool get isOffline => _offline;

  Duration get refreshInterval => _refreshInterval;

  /// Nový interval platí hneď: ak sú dáta podľa neho už staré, obnovia sa
  /// okamžite, inak sa časovač nastaví na zvyšok intervalu.
  set refreshInterval(Duration value) {
    if (value == _refreshInterval) return;
    _refreshInterval = value;
    if (_visible && !_loading) _refreshIfStale();
  }

  /// Čas najstarších zobrazených dát – to je „aktualizované pred…“.
  DateTime? get lastUpdated {
    final times = _cities
        .map((city) => _weather[city.id]?.fetchedAt)
        .whereType<DateTime>();
    if (times.isEmpty) return null;
    return times.reduce((a, b) => a.isBefore(b) ? a : b);
  }

  bool get _isStale {
    if (_cities.any((city) => !_weather.containsKey(city.id))) return true;
    final updated = lastUpdated;
    return updated == null ||
        DateTime.now().difference(updated) >= _refreshInterval;
  }

  Future<void> start() async {
    _lifecycle = AppLifecycleListener(onShow: _onShow, onHide: _onHide);

    _cities = await _repository.getAll();
    // Najprv uložené počasie – na obrazovke je hneď, bez čakania na sieť.
    for (final city in _cities) {
      final cached = await _readCache(city.id);
      if (cached != null) _weather[city.id] = cached;
    }
    _loading = false;
    notifyListeners();

    _noConnection = _isNone(await _connectivity.checkConnectivity());
    _connectivitySub = _connectivity.onConnectivityChanged.listen(
      _onConnectivityChanged,
    );

    await _refreshIfStale();
  }

  /// Obnoví počasie všetkých miest. Ručná obnova (potiahnutím) aj automatická
  /// idú cez túto metódu a obe znova nastavia časovač.
  Future<void> refresh() async {
    // Ak ešte beží predchádzajúca obnova, druhú neposielame.
    if (_refreshing) return;
    if (_cities.isEmpty) {
      _error = null;
      _scheduleNext();
      notifyListeners();
      return;
    }
    if (_noConnection) {
      // Bez siete nemá zmysel čakať na časový limit – hneď offline.
      _setOffline();
      _scheduleNext();
      notifyListeners();
      return;
    }

    _refreshing = true;
    notifyListeners();

    final requested = List.of(_cities);
    try {
      final responses = await api.fetchForecastJson(requested);
      final now = DateTime.now();
      for (var i = 0; i < requested.length; i++) {
        await _store(requested[i], responses[i], now);
      }
      _error = null;
      _offline = false;
    } on ApiException catch (e) {
      _setError(e);
    } catch (_) {
      _error = 'Nepodarilo sa spracovať počasie.';
      _offline = false;
    } finally {
      _refreshing = false;
      _scheduleNext();
      notifyListeners();
    }
  }

  /// Pridá mesto a hneď mu stiahne počasie. Vráti `false`, ak už v zozname je.
  Future<bool> addCity(City city) async {
    if (_cities.contains(city)) return false;
    await _repository.add(city);
    _cities = [..._cities, city];
    notifyListeners();
    await _loadSingle(city);
    return true;
  }

  Future<void> _loadSingle(City city) async {
    if (_noConnection) {
      _setOffline();
      notifyListeners();
      return;
    }
    _loadingCities.add(city.id);
    notifyListeners();
    try {
      final responses = await api.fetchForecastJson([city]);
      await _store(city, responses.single, DateTime.now());
      _error = null;
      _offline = false;
    } on ApiException catch (e) {
      _setError(e);
    } catch (_) {
      _error = 'Nepodarilo sa spracovať počasie.';
    } finally {
      _loadingCities.remove(city.id);
      notifyListeners();
    }
  }

  /// Odstráni mesto. Vráti údaje potrebné na „Späť“.
  Future<RemovedCity> removeCity(City city) async {
    final index = _cities.indexOf(city);
    final removed = RemovedCity(city, index, _weather.remove(city.id));
    _cities = [..._cities]..remove(city);
    notifyListeners();
    await _repository.remove(city.id);
    await _cache.delete(city.id);
    return removed;
  }

  /// Vráti odstránené mesto na pôvodné miesto.
  Future<void> undoRemove(RemovedCity removed) async {
    if (_cities.contains(removed.city)) return;
    final index = removed.index.clamp(0, _cities.length);
    _cities = [..._cities]..insert(index, removed.city);
    final weather = removed.weather;
    if (weather != null) _weather[removed.city.id] = weather;
    notifyListeners();

    await _repository.add(removed.city);
    await _repository.saveOrder(_cities.map((c) => c.id).toList());
    if (weather != null) {
      await _cache.write(
        removed.city.id,
        CachedForecast(weather.json, weather.fetchedAt),
      );
    } else {
      await _loadSingle(removed.city);
    }
  }

  /// Presun v zozname (parametre ako v `ReorderableListView.onReorderItem`,
  /// [newIndex] je už index po odobratí položky).
  Future<void> reorder(int oldIndex, int newIndex) async {
    final list = [..._cities];
    list.insert(newIndex, list.removeAt(oldIndex));
    _cities = list;
    notifyListeners();
    await _repository.saveOrder(list.map((c) => c.id).toList());
  }

  /// Uloží čerstvé počasie do pamäte aj do cache.
  Future<void> _store(
    City city,
    Map<String, dynamic> json,
    DateTime fetchedAt,
  ) async {
    // Parsovanie najprv – zlá odpoveď sa do cache nedostane.
    final data = CityWeather(Weather.fromJson(json), fetchedAt, json);
    // Mesto mohli medzitým odstrániť – jeho dáta už neukladáme.
    if (!_cities.contains(city)) return;
    _weather[city.id] = data;
    try {
      await _cache.write(city.id, CachedForecast(json, fetchedAt));
      await history?.record(city.id, data.weather.current);
    } catch (_) {
      // Zlyhaný zápis nesmie pokaziť zobrazenie čerstvých dát.
    }
  }

  Future<CityWeather?> _readCache(int cityId) async {
    try {
      final cached = await _cache.read(cityId);
      return cached == null ? null : CityWeather.fromCache(cached);
    } catch (_) {
      return null;
    }
  }

  void _setError(ApiException e) {
    if (e.isNetwork) {
      _setOffline();
    } else {
      _error = e.message;
      _offline = false;
    }
  }

  void _setOffline() {
    _offline = true;
    _error = null;
  }

  Future<void> _refreshIfStale() async {
    if (_isStale) {
      await refresh();
    } else {
      // Zvyšok intervalu dobehne od času posledných dát.
      _timer?.cancel();
      final age = DateTime.now().difference(lastUpdated!);
      _timer = Timer(_refreshInterval - age, refresh);
    }
  }

  void _scheduleNext() {
    _timer?.cancel();
    if (!_visible) return;
    _timer = Timer(_refreshInterval, refresh);
  }

  void _onHide() {
    _visible = false;
    _timer?.cancel();
  }

  void _onShow() {
    _visible = true;
    if (!_loading) _refreshIfStale();
  }

  void _onConnectivityChanged(List<ConnectivityResult> results) {
    final wasNone = _noConnection;
    _noConnection = _isNone(results);
    if (_noConnection) {
      _setOffline();
      notifyListeners();
    } else if (wasNone || _offline) {
      // Sieť je späť → hneď obnoviť, nečakať na časovač.
      refresh();
    }
  }

  static bool _isNone(List<ConnectivityResult> results) =>
      results.isEmpty || results.every((r) => r == ConnectivityResult.none);

  @override
  void dispose() {
    _timer?.cancel();
    _lifecycle?.dispose();
    _connectivitySub?.cancel();
    super.dispose();
  }
}

class RemovedCity {
  final City city;
  final int index;
  final CityWeather? weather;

  const RemovedCity(this.city, this.index, this.weather);
}
