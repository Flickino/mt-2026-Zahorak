import 'dart:math' as math;

import 'package:collection/collection.dart';
import 'package:latlong2/latlong.dart';

/// Hrana grafu: kam vedie a koľko metrov má.
class Edge {
  const Edge(this.to, this.meters);
  final int to;
  final double meters;
}

/// Nájdená trasa.
class WalkRoute {
  const WalkRoute(this.points, this.meters, {required this.visited});

  /// Body trasy od štartu po cieľ (vrátane štartu a cieľa).
  final List<LatLng> points;
  final double meters;

  /// Koľko uzlov A* rozbalil – na porovnanie s Dijkstrom.
  final int visited;
}

/// Kde sa bod „prilepil“ na najbližší chodník.
class Snap {
  const Snap(this.point, this.a, this.b, this.t, this.offMeters);

  /// Najbližší bod na úseku a–b.
  final LatLng point;
  final int a;
  final int b;

  /// Pozícia na úseku (0 = a, 1 = b).
  final double t;

  /// Ako ďaleko bol pôvodný bod od chodníka.
  final double offMeters;
}

/// Graf peších ciest z OpenStreetMap a hľadanie trasy algoritmom A*.
///
/// Uzly sú body chodníkov/ulíc, hrany úseky medzi nimi s dĺžkou v metroch.
/// Smer jednosmeriek ignorujeme – peší môže ísť oboma smermi.
class WalkGraph {
  WalkGraph(this.nodes, this.adjacency);

  final List<LatLng> nodes;
  final List<List<Edge>> adjacency;

  /// Úseky (a, b) pre hľadanie najbližšieho chodníka.
  late final List<(int, int)> _segments = [
    for (var a = 0; a < adjacency.length; a++)
      for (final e in adjacency[a])
        if (a < e.to) (a, e.to),
  ];

  int get edgeCount => _segments.length;

  /// Postaví graf z odpovede Overpass API (`out skel` – uzly s lat/lon
  /// a cesty so zoznamom uzlov).
  factory WalkGraph.fromOverpass(Map<String, dynamic> json) {
    final elements = (json['elements'] as List).cast<Map<String, dynamic>>();
    final index = <int, int>{};
    final nodes = <LatLng>[];
    for (final e in elements) {
      if (e['type'] == 'node') {
        index[e['id'] as int] = nodes.length;
        nodes.add(
          LatLng((e['lat'] as num).toDouble(), (e['lon'] as num).toDouble()),
        );
      }
    }
    final adjacency = List.generate(nodes.length, (_) => <Edge>[]);
    for (final e in elements) {
      if (e['type'] != 'way') continue;
      final ids = (e['nodes'] as List).cast<int>();
      for (var i = 0; i + 1 < ids.length; i++) {
        final a = index[ids[i]];
        final b = index[ids[i + 1]];
        if (a == null || b == null || a == b) continue;
        final m = meters(nodes[a], nodes[b]);
        adjacency[a].add(Edge(b, m));
        adjacency[b].add(Edge(a, m));
      }
    }
    return WalkGraph(nodes, adjacency);
  }

  /// Vzdialenosť dvoch bodov v metroch (Haversine).
  static double meters(LatLng a, LatLng b) {
    const r = 6371008.8;
    final dLat = _rad(b.latitude - a.latitude);
    final dLon = _rad(b.longitude - a.longitude);
    final h =
        math.pow(math.sin(dLat / 2), 2) +
        math.cos(_rad(a.latitude)) *
            math.cos(_rad(b.latitude)) *
            math.pow(math.sin(dLon / 2), 2);
    return 2 * r * math.asin(math.min(1, math.sqrt(h)));
  }

  static double _rad(double deg) => deg * math.pi / 180;

  /// Prilepí bod na najbližší úsek chodníka.
  Snap? snap(LatLng p) {
    if (_segments.isEmpty) return null;
    // Lokálna rovinná projekcia v metroch – na pár km stačí.
    final kx = 111320 * math.cos(_rad(p.latitude));
    const ky = 110540.0;
    Snap? best;
    var bestD2 = double.infinity;
    for (final (a, b) in _segments) {
      final ax = (nodes[a].longitude - p.longitude) * kx;
      final ay = (nodes[a].latitude - p.latitude) * ky;
      final bx = (nodes[b].longitude - p.longitude) * kx;
      final by = (nodes[b].latitude - p.latitude) * ky;
      final dx = bx - ax;
      final dy = by - ay;
      final len2 = dx * dx + dy * dy;
      var t = len2 == 0 ? 0.0 : -(ax * dx + ay * dy) / len2;
      t = t.clamp(0.0, 1.0);
      final x = ax + t * dx;
      final y = ay + t * dy;
      final d2 = x * x + y * y;
      if (d2 < bestD2) {
        bestD2 = d2;
        best = Snap(
          LatLng(p.latitude + y / ky, p.longitude + x / kx),
          a,
          b,
          t,
          math.sqrt(d2),
        );
      }
    }
    return best;
  }

  /// Najkratšia pešia trasa z [from] do [to] algoritmom A*.
  ///
  /// Oba body sa najprv prilepia na najbližší chodník. Heuristika je vzdušná
  /// vzdialenosť do cieľa – nikdy nepreceňuje, takže A* nájde optimum.
  /// S [useHeuristic] = false je to obyčajný Dijkstra (na porovnanie v teste).
  WalkRoute? route(LatLng from, LatLng to, {bool useHeuristic = true}) {
    final s = snap(from);
    final g = snap(to);
    if (s == null || g == null) return null;

    // Dva virtuálne uzly: štart a cieľ prilepené na úseky.
    final start = nodes.length;
    final goal = nodes.length + 1;
    LatLng pos(int i) => i == start
        ? s.point
        : i == goal
        ? g.point
        : nodes[i];

    Iterable<Edge> neighbours(int i) sync* {
      if (i == start) {
        yield Edge(s.a, meters(s.point, nodes[s.a]));
        yield Edge(s.b, meters(s.point, nodes[s.b]));
        if (_sameSegment(s, g)) yield Edge(goal, meters(s.point, g.point));
        return;
      }
      if (i == goal) return;
      yield* adjacency[i];
      if (i == g.a) yield Edge(goal, meters(nodes[g.a], g.point));
      if (i == g.b) yield Edge(goal, meters(nodes[g.b], g.point));
    }

    double h(int i) => useHeuristic ? meters(pos(i), g.point) : 0;

    final best = <int, double>{start: 0};
    final cameFrom = <int, int>{};
    final closed = <int>{};
    final open = PriorityQueue<(double, int)>((x, y) => x.$1.compareTo(y.$1))
      ..add((h(start), start));

    while (open.isNotEmpty) {
      final (_, cur) = open.removeFirst();
      if (!closed.add(cur)) continue; // staršia, horšia položka vo fronte
      if (cur == goal) {
        final path = <LatLng>[];
        for (int? i = goal; i != null; i = cameFrom[i]) {
          path.add(pos(i));
        }
        final pts = [from, ...path.reversed, to];
        return WalkRoute(
          _dedupe(pts),
          best[goal]! + s.offMeters + g.offMeters,
          visited: closed.length,
        );
      }
      final base = best[cur]!;
      for (final e in neighbours(cur)) {
        if (closed.contains(e.to)) continue;
        final cost = base + e.meters;
        if (cost < (best[e.to] ?? double.infinity)) {
          best[e.to] = cost;
          cameFrom[e.to] = cur;
          open.add((cost + h(e.to), e.to));
        }
      }
    }
    return null; // cieľ nie je dosiahnuteľný (iná, nespojená časť grafu)
  }

  static bool _sameSegment(Snap x, Snap y) =>
      (x.a == y.a && x.b == y.b) || (x.a == y.b && x.b == y.a);

  static List<LatLng> _dedupe(List<LatLng> pts) {
    final out = <LatLng>[];
    for (final p in pts) {
      if (out.isEmpty || meters(out.last, p) > 0.3) out.add(p);
    }
    return out;
  }
}
