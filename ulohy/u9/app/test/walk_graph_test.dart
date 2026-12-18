import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:zaparkoval/routing/walk_graph.dart';

/// Mriežka ulíc [n]×[n] s rozostupom [step] m okolo Trnavy.
/// [blocked] = vynechané úseky (a, b) podľa indexu uzla – „steny“.
WalkGraph grid(int n, {double step = 50, Set<(int, int)> blocked = const {}}) {
  const d = Distance();
  const origin = LatLng(48.37, 17.58);
  final nodes = <LatLng>[
    for (var r = 0; r < n; r++)
      for (var c = 0; c < n; c++)
        d.offset(d.offset(origin, r * step, 0), c * step, 90),
  ];
  final adj = List.generate(nodes.length, (_) => <Edge>[]);
  void link(int a, int b) {
    if (blocked.contains((a, b)) || blocked.contains((b, a))) return;
    final m = WalkGraph.meters(nodes[a], nodes[b]);
    adj[a].add(Edge(b, m));
    adj[b].add(Edge(a, m));
  }

  for (var r = 0; r < n; r++) {
    for (var c = 0; c < n; c++) {
      final i = r * n + c;
      if (c + 1 < n) link(i, i + 1);
      if (r + 1 < n) link(i, i + n);
    }
  }
  return WalkGraph(nodes, adj);
}

void main() {
  test('A* nájde rovnako dlhú trasu ako Dijkstra, ale rozbalí menej uzlov', () {
    const n = 20;
    final g = grid(n);
    final from = g.nodes[0];
    final to = g.nodes[n * 5 + 15]; // 5 radov hore, 15 stĺpcov doprava

    final astar = g.route(from, to)!;
    final dijkstra = g.route(from, to, useHeuristic: false)!;

    expect(astar.meters, closeTo(dijkstra.meters, 0.01));
    // manhattan po mriežke (offset a Haversine sa líšia o desatiny %)
    expect(astar.meters, closeTo((5 + 15) * 50, 5));
    expect(astar.visited, lessThan(dijkstra.visited));
    expect(astar.points.first, from);
    expect(astar.points.last, to);
  });

  test('stena v mriežke → trasa ide okolo, dlhšia ako vzdušná čiara', () {
    const n = 10;
    // Zvislá stena medzi stĺpcami 4 a 5 v radoch 0–8 (priechod len v rade 9).
    final wall = {for (var r = 0; r < 9; r++) (r * n + 4, r * n + 5)};
    final g = grid(n, blocked: wall);
    final from = g.nodes[0 * n + 3];
    final to = g.nodes[0 * n + 6];

    final r = g.route(from, to)!;
    expect(WalkGraph.meters(from, to), closeTo(150, 1));
    // hore 9, doprava 3, dole 9 → 21 úsekov
    expect(r.meters, closeTo(21 * 50, 1));
    expect(
      g.route(from, to, useHeuristic: false)!.meters,
      closeTo(r.meters, .01),
    );
  });

  test('bod mimo chodníka sa prilepí na najbližší úsek', () {
    final g = grid(3);
    const d = Distance();
    // stred úseku 0–1, posunutý 10 m na juh (mimo mriežky)
    final mid = d.offset(g.nodes[0], 25, 90);
    final p = d.offset(mid, 10, 180);

    final s = g.snap(p)!;
    expect({s.a, s.b}, {0, 1});
    expect(s.t, closeTo(0.5, 0.02));
    expect(s.offMeters, closeTo(10, 0.5));

    // trasa zarátava aj cestu od chodníka
    final r = g.route(p, g.nodes[2])!;
    expect(r.meters, closeTo(10 + 75, 1));
  });

  test('štart a cieľ na rovnakom úseku → priamo po úseku', () {
    final g = grid(3);
    const d = Distance();
    final a = d.offset(g.nodes[0], 10, 90);
    final b = d.offset(g.nodes[0], 40, 90);
    final r = g.route(a, b)!;
    expect(r.meters, closeTo(30, 0.5));
  });

  test('oddelené časti grafu → trasa neexistuje (null)', () {
    final nodes = [
      const LatLng(48.37, 17.58),
      const LatLng(48.3705, 17.58),
      const LatLng(48.38, 17.60),
      const LatLng(48.3805, 17.60),
    ];
    final m1 = WalkGraph.meters(nodes[0], nodes[1]);
    final m2 = WalkGraph.meters(nodes[2], nodes[3]);
    final g = WalkGraph(nodes, [
      [Edge(1, m1)],
      [Edge(0, m1)],
      [Edge(3, m2)],
      [Edge(2, m2)],
    ]);
    expect(g.route(nodes[0], nodes[3]), isNull);
  });

  test('graf z odpovede Overpass – cesty sú obojsmerné', () {
    final g = WalkGraph.fromOverpass({
      'elements': [
        {'type': 'node', 'id': 10, 'lat': 48.37, 'lon': 17.58},
        {'type': 'node', 'id': 11, 'lat': 48.371, 'lon': 17.58},
        {'type': 'node', 'id': 12, 'lat': 48.371, 'lon': 17.581},
        {
          'type': 'way',
          'id': 1,
          'nodes': [10, 11, 12, 99], // 99 chýba → preskočí sa
        },
      ],
    });
    expect(g.nodes, hasLength(3));
    expect(g.edgeCount, 2);
    final there = g.route(g.nodes[0], g.nodes[2])!;
    final back = g.route(g.nodes[2], g.nodes[0])!;
    expect(there.meters, closeTo(back.meters, 0.01));
    expect(there.points, hasLength(3));
  });
}
