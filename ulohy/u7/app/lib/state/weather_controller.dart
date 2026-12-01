import 'dart:async';

import 'package:flutter/widgets.dart';

import '../api/open_meteo_api.dart';
import '../data/city_repository.dart';
import '../model/city.dart';
import '../model/weather.dart';

/// Počasie mesta spolu s časom, kedy bolo stiahnuté.
class CityWeather {
  final Weather weather;
  final DateTime fetchedAt;

  const CityWeather(this.weather, this.fetchedAt);
}

/// Stav hlavnej časti appky: moje mestá, ich počasie a automatická obnova.
///
/// Obnova beží **iba keď je appka na obrazovke** – keď ide do pozadia,
/// časovač sa zastaví; po návrate sa dáta obnovia hneď, ak sú staršie
/// ako nastavený interval.
class WeatherController extends ChangeNotifier {
  WeatherController({
    required this.api,
    required CityRepository cities,
    this._refreshInterval = const Duration(minutes: 15),
  }) : _repository = cities;

  final OpenMeteoApi api;
  final CityRepository _repository;

  List<City> _cities = const [];
  final Map<int, CityWeather> _weather = {};
  bool _loading = true;
  bool _refreshing = false;
  String? _error;
  bool _offline = false;

  Duration _refreshInterval;
  Timer? _timer;
  AppLifecycleListener? _lifecycle;
  bool _visible = true;

  List<City> get cities => _cities;
  CityWeather? weatherFor(int cityId) => _weather[cityId];

  /// Mestá sa ešte len načítavajú z úložiska.
  bool get isLoading => _loading;
  bool get isRefreshing => _refreshing;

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
    if (_visible && !_loading) _onShow();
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
    _loading = false;
    notifyListeners();
    await refresh();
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

    _refreshing = true;
    notifyListeners();

    final requested = List.of(_cities);
    try {
      final responses = await api.fetchForecastJson(requested);
      final now = DateTime.now();
      for (var i = 0; i < requested.length; i++) {
        _weather[requested[i].id] =
            CityWeather(Weather.fromJson(responses[i]), now);
      }
      _error = null;
      _offline = false;
    } on ApiException catch (e) {
      _error = e.message;
      _offline = e.isNetwork;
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
    try {
      final responses = await api.fetchForecastJson([city]);
      _weather[city.id] = CityWeather(
        Weather.fromJson(responses.single),
        DateTime.now(),
      );
      _error = null;
      _offline = false;
    } on ApiException catch (e) {
      _error = e.message;
      _offline = e.isNetwork;
    } catch (_) {
      _error = 'Nepodarilo sa spracovať počasie.';
    }
    notifyListeners();
  }

  /// Odstráni mesto. Vráti údaje potrebné na „Späť“.
  Future<RemovedCity> removeCity(City city) async {
    final index = _cities.indexOf(city);
    final removed = RemovedCity(city, index, _weather.remove(city.id));
    _cities = [..._cities]..remove(city);
    notifyListeners();
    await _repository.remove(city.id);
    return removed;
  }

  /// Vráti odstránené mesto na pôvodné miesto.
  Future<void> undoRemove(RemovedCity removed) async {
    if (_cities.contains(removed.city)) return;
    final index = removed.index.clamp(0, _cities.length);
    _cities = [..._cities]..insert(index, removed.city);
    if (removed.weather != null) _weather[removed.city.id] = removed.weather!;
    notifyListeners();
    await _repository.add(removed.city);
    await _repository.saveOrder(_cities.map((c) => c.id).toList());
    if (removed.weather == null) await _loadSingle(removed.city);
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
    if (_isStale) {
      refresh();
    } else {
      // Zvyšok intervalu dobehne od času posledných dát.
      _timer?.cancel();
      final age = DateTime.now().difference(lastUpdated!);
      _timer = Timer(_refreshInterval - age, refresh);
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _lifecycle?.dispose();
    super.dispose();
  }
}

class RemovedCity {
  final City city;
  final int index;
  final CityWeather? weather;

  const RemovedCity(this.city, this.index, this.weather);
}
