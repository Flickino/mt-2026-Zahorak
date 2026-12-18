import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../device/device_signals.dart';
import '../device/step_counter.dart';
import '../location/location_access.dart';
import '../model/parking.dart';
import '../routing/walk_graph_source.dart';
import '../state/finder_helper.dart';
import '../state/tracking_controller.dart';
import '../util/format.dart';
import 'widgets/location_widgets.dart';

/// Mapa s autom a mojou priebežnou polohou.
///
/// Odber polohy beží iba kým je táto obrazovka otvorená a appka v popredí:
/// spúšťa sa v [State.initState] / pri návrate do popredia a ukončuje
/// v [State.dispose] / pri odchode do pozadia.
class MapScreen extends StatefulWidget {
  const MapScreen({
    super.key,
    required this.access,
    required this.parking,
    this.simulated = false,
    this.showTiles = true,
    this.graphs,
    this.signals = const ChannelDeviceSignals(),
    this.steps = const ChannelStepCounter(),
  });

  /// Glyph / blesk / vibrácie.
  final DeviceSignals signals;

  /// Krokomer.
  final StepCounter steps;

  final LocationAccess access;
  final Parking parking;

  /// Poloha ide zo simulovanej trasy (`--dart-define=SIMULACIA=true`).
  final bool simulated;

  /// V testoch bez siete sa podklad mapy nenačítava.
  final bool showTiles;

  /// Mapa chodníkov pre trasu A* (null = len priama čiara).
  final WalkGraphSource? graphs;

  @override
  State<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends State<MapScreen> with WidgetsBindingObserver {
  late final LatLng _car = LatLng(
    widget.parking.latitude,
    widget.parking.longitude,
  );
  late final TrackingController _tracking = TrackingController(
    access: widget.access,
    car: _car,
    loadGraph: widget.graphs == null ? null : () => widget.graphs!.forCar(_car),
    covers: widget.graphs == null
        ? null
        : (me) => widget.graphs!.covers(_car, me),
  );
  late final FinderHelper _helper = FinderHelper(
    signals: widget.signals,
    counter: widget.steps,
    simulated: widget.simulated,
  );
  final _map = MapController();

  bool _mapReady = false;
  bool _fittedOnce = false;

  /// Kamera ide za mnou (po „Na mňa“, kým používateľ mapou nepohne).
  bool _follow = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _tracking.addListener(_onTracking);
    _startAll();
  }

  /// Najprv poloha (prípadný dialóg povolenia), potom pomocník – aby sa
  /// dva systémové dialógy (poloha, krokomer) nebili.
  Future<void> _startAll() async {
    await _tracking.start();
    if (mounted) await _helper.start();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _tracking.removeListener(_onTracking);
    _tracking.dispose(); // ukončí odber polohy
    _helper.dispose(); // vypne Glyph a krokomer
    _map.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    switch (state) {
      // `inactive` nastane aj pri systémovom dialógu povolenia – vtedy odber
      // nerušíme; ukončíme ho až keď appka naozaj zmizne z obrazovky.
      case AppLifecycleState.hidden:
      case AppLifecycleState.paused:
        _tracking.stop();
        _helper.stop();
      case AppLifecycleState.resumed:
        _startAll();
      case AppLifecycleState.inactive:
      case AppLifecycleState.detached:
        break;
    }
  }

  void _onTracking() {
    final me = _tracking.me;
    if (me != null && _mapReady) {
      if (!_fittedOnce) {
        _fittedOnce = true;
        _fitBoth();
      } else if (_follow) {
        _map.move(me, _map.camera.zoom);
      }
    }
    _helper.update(_tracking);
  }

  void _onMapReady() {
    _mapReady = true;
    if (_tracking.me != null) {
      _fittedOnce = true;
      _fitBoth();
    }
  }

  void _fitBoth() {
    if (!_mapReady) return;
    if (_follow) setState(() => _follow = false);
    final me = _tracking.me;
    if (me == null) {
      _map.move(_car, 17);
      return;
    }
    final padding = MediaQuery.paddingOf(context);
    _map.fitCamera(
      CameraFit.coordinates(
        coordinates: _tracking.route?.points ?? [me, _car],
        padding: EdgeInsets.fromLTRB(56, 200 + padding.top, 56, 150),
        maxZoom: 18,
      ),
    );
  }

  void _centerOnMe() {
    final me = _tracking.me;
    if (me == null || !_mapReady) return;
    setState(() => _follow = true);
    _map.move(me, math.max(_map.camera.zoom, 17));
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Kde je auto'),
        actions: [
          if (widget.simulated)
            const Padding(
              padding: EdgeInsets.only(right: 12),
              child: Chip(
                avatar: Icon(Icons.route, size: 18),
                label: Text('Simulovaná trasa'),
                visualDensity: VisualDensity.compact,
              ),
            ),
        ],
      ),
      body: ListenableBuilder(
        listenable: Listenable.merge([_tracking, _helper]),
        builder: (context, _) {
          final me = _tracking.me;
          final accuracy = _tracking.position?.accuracy ?? 0;
          return Stack(
            children: [
              FlutterMap(
                mapController: _map,
                options: MapOptions(
                  initialCenter: _car,
                  initialZoom: 17,
                  maxZoom: 19,
                  onMapReady: _onMapReady,
                  onPositionChanged: (camera, hasGesture) {
                    if (hasGesture && _follow) setState(() => _follow = false);
                  },
                  interactionOptions: const InteractionOptions(
                    flags: InteractiveFlag.all & ~InteractiveFlag.rotate,
                  ),
                ),
                children: [
                  if (widget.showTiles)
                    TileLayer(
                      urlTemplate:
                          'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                      userAgentPackageName: 'sk.ucm.mt.zaparkoval',
                    ),
                  if (me != null)
                    PolylineLayer(
                      polylines: [
                        Polyline(
                          points: _tracking.route?.points ?? [me, _car],
                          strokeWidth: 5,
                          color: scheme.primary,
                          borderStrokeWidth: 2,
                          borderColor: Colors.white,
                          pattern: _tracking.route != null
                              ? const StrokePattern.solid()
                              : StrokePattern.dashed(segments: const [14, 10]),
                        ),
                      ],
                    ),
                  if (me != null && accuracy > 0)
                    CircleLayer(
                      circles: [
                        CircleMarker(
                          point: me,
                          radius: accuracy,
                          useRadiusInMeter: true,
                          color: Colors.blue.withValues(alpha: 0.15),
                          borderColor: Colors.blue.withValues(alpha: 0.4),
                          borderStrokeWidth: 1,
                        ),
                      ],
                    ),
                  MarkerLayer(
                    markers: [
                      Marker(
                        point: _car,
                        width: 48,
                        height: 48,
                        child: _CarMarker(color: scheme.primary),
                      ),
                      if (me != null)
                        Marker(
                          point: me,
                          width: 26,
                          height: 26,
                          child: const _MeMarker(key: Key('me-marker')),
                        ),
                    ],
                  ),
                  SimpleAttributionLayer(
                    alignment: Alignment.bottomCenter,
                    builder: (_) => const Text('© OpenStreetMap contributors'),
                  ),
                ],
              ),
              Positioned(left: 12, right: 12, top: 12, child: _statusPanel()),
              Positioned(
                left: 12,
                right: 12,
                bottom: 36,
                child: _buttons(me != null),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _statusPanel() {
    final problem = _tracking.problem;
    if (_tracking.status == TrackingStatus.problem && problem != null) {
      return ProblemCard(
        problem: problem,
        keptOldParking: false,
        timeout: Duration.zero,
        onRetry: _tracking.start,
        onOpenAppSettings: widget.access.openAppSettings,
        onOpenLocationSettings: widget.access.openLocationSettings,
        onDismiss: () {},
      );
    }
    final d = _tracking.distanceToCar;
    if (d == null) {
      return _WaitingCard(
        text: _tracking.status == TrackingStatus.starting
            ? 'Overujem prístup k polohe…'
            : 'Hľadám tvoju polohu…',
      );
    }
    final card = _tracking.nearCar
        ? _NearCarCard(distance: d)
        : _DistanceCard(
            distance: _tracking.remainingMeters ?? d,
            live: _tracking.isListening,
            note: _routeNote(),
          );
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [card, _helperBar()],
    );
  }

  /// Pomocník zariadenia: Glyph / blesk a krokomer.
  Widget _helperBar() {
    final h = _helper;
    final remaining = _tracking.remainingMeters;
    final String glyphText;
    final IconData glyphIcon;
    if (h.glyphReady) {
      glyphIcon = Icons.light_mode;
      glyphText = h.signalling
          ? 'Glyph bliká'
          : 'Glyph ${h.glyphPercent ?? 0} % cesty';
    } else {
      glyphIcon = Icons.flashlight_on;
      glyphText = h.glyph.device == null
          ? 'Bez Glyph – pri aute blesk'
          : 'Glyph nepripojený – pri aute blesk';
    }
    final String stepsText;
    if (h.stepsActive) {
      final left = remaining == null || _tracking.nearCar
          ? ''
          : ' · ešte ~${h.walk.remaining(remaining)}';
      stepsText =
          '${h.walk.taken} krokov$left${widget.simulated ? ' (sim.)' : ''}';
    } else {
      stepsText = h.stepsProblem ?? 'Krokomer…';
    }
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Wrap(
        spacing: 8,
        runSpacing: 6,
        children: [
          Chip(
            key: const Key('glyph-chip'),
            avatar: Icon(glyphIcon, size: 18),
            label: Text(glyphText),
            visualDensity: VisualDensity.compact,
          ),
          Chip(
            key: const Key('steps-chip'),
            avatar: const Icon(Icons.directions_walk, size: 18),
            label: Text(stepsText),
            visualDensity: VisualDensity.compact,
          ),
        ],
      ),
    );
  }

  String? _routeNote() {
    return switch (_tracking.routeStatus) {
      RouteStatus.off => null,
      RouteStatus.loading => 'Načítavam mapu chodníkov…',
      RouteStatus.ready => 'po chodníkoch (A*)',
      RouteStatus.unavailable =>
        '${_tracking.routeError ?? 'Trasa nie je k dispozícii'} – vzdušnou čiarou',
    };
  }

  Widget _buttons(bool haveMe) {
    return Row(
      children: [
        Expanded(
          child: FilledButton.icon(
            key: const Key('center-me'),
            onPressed: haveMe ? _centerOnMe : null,
            icon: Icon(_follow ? Icons.gps_fixed : Icons.my_location),
            label: const Text('Na mňa'),
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(52),
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: FilledButton.tonalIcon(
            key: const Key('fit-both'),
            onPressed: _fitBoth,
            icon: const Icon(Icons.zoom_out_map),
            label: const Text('Ukáž obe'),
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(52),
            ),
          ),
        ),
      ],
    );
  }
}

class _WaitingCard extends StatelessWidget {
  const _WaitingCard({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Card(
      key: const Key('waiting-for-fix'),
      clipBehavior: Clip.antiAlias,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const LinearProgressIndicator(),
          ListTile(leading: const Icon(Icons.my_location), title: Text(text)),
        ],
      ),
    );
  }
}

class _DistanceCard extends StatelessWidget {
  const _DistanceCard({required this.distance, required this.live, this.note});

  final double distance;
  final bool live;

  /// Ako je vzdialenosť meraná (po trase / vzdušne).
  final String? note;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 12, 16, 12),
        child: Row(
          children: [
            Icon(
              Icons.directions_walk,
              size: 32,
              color: theme.colorScheme.primary,
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Auto je od teba', style: theme.textTheme.titleSmall),
                  Text(
                    formatDistance(distance),
                    key: const Key('distance'),
                    style: theme.textTheme.displaySmall?.copyWith(
                      color: theme.colorScheme.primary,
                      fontWeight: FontWeight.w600,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                  if (note != null)
                    Text(
                      note!,
                      key: const Key('route-note'),
                      style: theme.textTheme.bodySmall,
                    ),
                ],
              ),
            ),
            if (live) const _LiveBadge(),
          ],
        ),
      ),
    );
  }
}

class _NearCarCard extends StatelessWidget {
  const _NearCarCard({required this.distance});

  final double distance;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      key: const Key('near-car'),
      color: Colors.green.shade600,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        child: Row(
          children: [
            const Icon(Icons.check_circle, size: 48, color: Colors.white),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Si pri aute',
                    style: theme.textTheme.headlineLarge?.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  Text(
                    'Auto je ${formatDistance(distance)} od teba',
                    style: theme.textTheme.titleMedium?.copyWith(
                      color: Colors.white,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Malý ukazovateľ, že poloha sa práve priebežne aktualizuje.
class _LiveBadge extends StatelessWidget {
  const _LiveBadge();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: const BoxDecoration(
            color: Colors.green,
            shape: BoxShape.circle,
          ),
        ),
        const SizedBox(height: 4),
        Text('živá poloha', style: theme.textTheme.labelSmall),
      ],
    );
  }
}

class _CarMarker extends StatelessWidget {
  const _CarMarker({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: color,
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white, width: 3),
        boxShadow: const [BoxShadow(blurRadius: 6, color: Colors.black38)],
      ),
      child: const Icon(Icons.directions_car, color: Colors.white, size: 24),
    );
  }
}

class _MeMarker extends StatelessWidget {
  const _MeMarker({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.blue,
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white, width: 4),
        boxShadow: const [BoxShadow(blurRadius: 6, color: Colors.black38)],
      ),
    );
  }
}
