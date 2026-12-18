import 'dart:convert';
import 'dart:io';
import 'dart:isolate';
import 'dart:math' as math;

import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';

import 'walk_graph.dart';

/// Odkiaľ berieme pešie cesty: Overpass API (dáta OpenStreetMap).
///
/// Oblasť okolo auta sa stiahne raz (ideálne hneď pri parkovaní, kým je
/// signál) a uloží do súboru – hľadanie trasy potom funguje aj offline.
class WalkGraphSource {
  WalkGraphSource({
    required this.cacheDir,
    http.Client? client,
    this.radiusMeters = 1500,
    this.endpoints = const [
      // Hlavný overpass-api.de aplikácie od používania odrádza, preto
      // najprv komunitné inštancie bez kľúča.
      'https://ovp.dresel.systems/api/interpreter',
      'https://overpass.private.coffee/api/interpreter',
      'https://overpass-api.de/api/interpreter',
    ],
  }) : _client = client ?? http.Client();

  final Future<Directory> Function() cacheDir;
  final http.Client _client;
  final double radiusMeters;
  final List<String> endpoints;

  static const userAgent = 'Zaparkoval-som-tu/1.0 (studentsky projekt UCM)';

  final _loading = <String, Future<WalkGraph>>{};

  /// Ohraničenie oblasti okolo auta: (juh, západ, sever, východ).
  (double, double, double, double) bbox(LatLng car) {
    final dLat = radiusMeters / 110540;
    final dLon =
        radiusMeters / (111320 * math.cos(car.latitude * math.pi / 180));
    return (
      car.latitude - dLat,
      car.longitude - dLon,
      car.latitude + dLat,
      car.longitude + dLon,
    );
  }

  /// Je bod v stiahnutej oblasti?
  bool covers(LatLng car, LatLng p) {
    final (s, w, n, e) = bbox(car);
    return p.latitude > s &&
        p.latitude < n &&
        p.longitude > w &&
        p.longitude < e;
  }

  /// Graf pre auto na [car] – z pamäte, zo súboru, alebo stiahnutý.
  Future<WalkGraph> forCar(LatLng car) {
    final key = _key(car);
    return _loading[key] ??= _load(car, key).catchError((Object e) {
      _loading.remove(key); // pri chybe skúsime nabudúce znova
      throw e;
    });
  }

  /// Stiahne oblasť vopred (pri parkovaní), chyby ticho ignoruje.
  void prefetch(LatLng car) => forCar(car).ignore();

  String _key(LatLng car) =>
      '${car.latitude.toStringAsFixed(3)}_${car.longitude.toStringAsFixed(3)}';

  Future<WalkGraph> _load(LatLng car, String key) async {
    final file = File('${(await cacheDir()).path}/walk_graph_$key.json');
    String? body;
    if (await file.exists()) {
      final age = DateTime.now().difference(await file.lastModified());
      if (age < const Duration(days: 30)) body = await file.readAsString();
    }
    if (body == null) {
      body = await _download(car);
      await file.writeAsString(body);
    }
    final text = body;
    // Parsovanie pár MB JSON-u mimo UI vlákna.
    return Isolate.run(
      () => WalkGraph.fromOverpass(jsonDecode(text) as Map<String, dynamic>),
    );
  }

  Future<String> _download(LatLng car) async {
    final (s, w, n, e) = bbox(car);
    final query =
        '[out:json][timeout:25];'
        'way["highway"~"^(footway|path|pedestrian|residential|living_street|'
        'service|steps|track|unclassified|tertiary|secondary|primary|'
        'cycleway|corridor)\$"]["access"!~"^(private|no)\$"]'
        '["foot"!~"^(no|private)\$"]($s,$w,$n,$e);'
        '(._;>;);out skel qt;';
    Object? lastError;
    for (final url in endpoints) {
      try {
        final res = await _client
            .post(
              Uri.parse(url),
              headers: {'User-Agent': userAgent},
              body: {'data': query},
            )
            .timeout(const Duration(seconds: 40));
        if (res.statusCode == 200 && res.body.contains('"elements"')) {
          final elements = (jsonDecode(res.body)['elements'] as List).length;
          if (elements > 0) return res.body;
        }
        lastError = 'HTTP ${res.statusCode} z $url';
      } on Object catch (e) {
        lastError = e;
      }
    }
    throw Exception('Mapu chodníkov sa nepodarilo stiahnuť ($lastError)');
  }
}
