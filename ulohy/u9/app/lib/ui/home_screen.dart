import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart';
import 'package:url_launcher/url_launcher.dart';

import '../data/trnava_parking.dart';
import '../routing/walk_graph_source.dart';
import '../state/parking_controller.dart';
import '../util/format.dart';
import 'map_screen.dart';
import 'widgets/car_card.dart';
import 'widgets/city_parking_card.dart';
import 'widgets/location_widgets.dart';
import 'widgets/ticket_card.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({
    super.key,
    required this.controller,
    this.now = DateTime.now,
    this.simulated = false,
    this.graphs,
    this.city,
  });

  /// Otvorené dáta mesta Trnava (null = nezobrazovať).
  final TrnavaParking? city;

  /// Mapa chodníkov pre trasu A* (null = len priama čiara).
  final WalkGraphSource? graphs;

  final ParkingController controller;
  final DateTime Function() now;

  /// Mapa dostáva polohu zo simulovanej trasy.
  final bool simulated;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with WidgetsBindingObserver {
  ParkingController get _c => widget.controller;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  // Po návrate z nastavení (povolenie, GPS) obnovíme stav povolenia.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _c.refreshPermission();
  }

  Future<void> _onPark() async {
    final p = _c.parking;
    if (p != null) {
      final now = widget.now();
      final ok = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          icon: const Icon(Icons.swap_horiz),
          title: const Text('Prepísať parkovanie?'),
          content: Text(
            'Auto je zaparkované ${formatSince(p.startedAt, now)} '
            '(${formatElapsedShort(p.elapsed(now))}).\n\n'
            'Nové parkovanie nahradí pôvodné miesto aj čas.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Zrušiť'),
            ),
            FilledButton(
              key: const Key('confirm-overwrite'),
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Prepísať'),
            ),
          ],
        ),
      );
      if (ok != true) return;
    }
    await _park();
  }

  Future<void> _park() async {
    final hadParking = _c.isParked;
    final ok = await _c.parkHere();
    final p = _c.parking;
    if (ok && p != null) {
      // Kým je signál, stiahneme okolie auta – trasa pôjde aj offline.
      widget.graphs?.prefetch(LatLng(p.latitude, p.longitude));
    }
    if (!ok || !mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          hadParking
              ? 'Parkovanie prepísané novou polohou.'
              : 'Poloha auta uložená.',
        ),
      ),
    );
  }

  void _onShowMap() {
    final p = _c.parking;
    if (p == null) return;
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => MapScreen(
          access: _c.access,
          parking: p,
          simulated: widget.simulated,
          graphs: widget.graphs,
        ),
      ),
    );
  }

  Future<void> _onEnd() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        icon: const Icon(Icons.stop_circle_outlined),
        title: const Text('Ukončiť parkovanie?'),
        content: const Text('Uložené miesto aj čas parkovania sa vymažú.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Ponechať'),
          ),
          FilledButton(
            key: const Key('confirm-end'),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Ukončiť'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    await _c.endParking();
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('Parkovanie ukončené.')));
  }

  Future<void> _onPickUntil() async {
    final now = widget.now();
    final current = _c.parking?.paidUntil;
    final start = current != null && current.isAfter(now)
        ? current
        : now.add(const Duration(hours: 1));
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(start),
      helpText: 'Lístok platí do',
    );
    if (picked == null) return;
    var until = DateTime(
      now.year,
      now.month,
      now.day,
      picked.hour,
      picked.minute,
    );
    // Čas skôr ako teraz = zajtra (napr. lístok cez polnoc).
    if (!until.isAfter(now)) until = until.add(const Duration(days: 1));
    await _c.setTicket(until);
  }

  Future<void> _onBuyTicket() async {
    final ok = await launchUrl(
      TrnavaParking.dataMestaUrl,
      mode: LaunchMode.externalApplication,
    );
    if (!ok && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('DataMesta sa nepodarilo otvoriť.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Zaparkoval som tu')),
      body: ListenableBuilder(
        listenable: _c,
        builder: (context, _) {
          if (!_c.loaded) {
            return const Center(child: CircularProgressIndicator());
          }
          final problem = _c.problem;
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              if (_c.busy) ...[
                LocatingBanner(phase: _c.phase, timeout: _c.locateTimeout),
                const SizedBox(height: 8),
              ],
              if (problem != null) ...[
                ProblemCard(
                  problem: problem,
                  keptOldParking: _c.isParked,
                  timeout: _c.locateTimeout,
                  errorDetail: _c.errorDetail,
                  // Prepísanie už používateľ potvrdil – neopakujeme dialóg.
                  onRetry: _park,
                  onOpenAppSettings: _c.openAppSettings,
                  onOpenLocationSettings: _c.openLocationSettings,
                  onDismiss: _c.dismissProblem,
                ),
                const SizedBox(height: 8),
              ],
              CarCard(
                parking: _c.parking,
                busy: _c.busy,
                onPark: _onPark,
                onEnd: _onEnd,
                onShowMap: _onShowMap,
                now: widget.now,
              ),
              if (_c.parking case final p?) ...[
                const SizedBox(height: 8),
                TicketCard(
                  parking: p,
                  now: widget.now,
                  onExtend: _c.extendTicket,
                  onPickUntil: _onPickUntil,
                  onClear: _c.clearTicket,
                  onBuy: _onBuyTicket,
                  remindersExact: _c.remindersExact,
                  onAllowExact: _c.allowExactReminders,
                ),
                if (widget.city case final city?
                    when TrnavaParking.isNearTrnava(
                      LatLng(p.latitude, p.longitude),
                    )) ...[
                  const SizedBox(height: 8),
                  CityParkingCard(
                    key: ValueKey(p.startedAt),
                    car: LatLng(p.latitude, p.longitude),
                    source: city,
                  ),
                ],
              ],
              const SizedBox(height: 8),
              PermissionTile(
                permission: _c.permission,
                serviceEnabled: _c.serviceEnabled,
                onOpenAppSettings: _c.openAppSettings,
              ),
            ],
          );
        },
      ),
    );
  }
}
