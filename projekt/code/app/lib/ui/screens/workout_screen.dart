import 'dart:async';

import 'package:flutter/material.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import '../../config/app_config.dart';
import '../../models/form_issue.dart';
import '../../pose/pose_source.dart';
import '../../state/workout_session.dart';
import '../app_scope.dart';
import '../format.dart';
import '../widgets/camera_view.dart';
import 'result_screen.dart';

/// Prebiehajúci tréning – kamera, počítadlo a upozornenia na formu.
class WorkoutScreen extends StatefulWidget {
  const WorkoutScreen({super.key, required this.targetReps});

  final int targetReps;

  @override
  State<WorkoutScreen> createState() => _WorkoutScreenState();
}

class _WorkoutScreenState extends State<WorkoutScreen> {
  late final WorkoutSession _session;
  bool _leaving = false;

  @override
  void initState() {
    super.initState();
    final coach = AppScope.read(context).coach;
    _session = WorkoutSession(targetReps: widget.targetReps, coach: coach);
    _session.addListener(_onSessionChanged);
    coach.say('Začni, keď budeš pripravený.');
    // Počas tréningu nesmie zhasnúť displej – kamera by prestala snímať.
    WakelockPlus.enable().catchError((Object e) => debugPrint('Wakelock: $e'));
  }

  @override
  void dispose() {
    WakelockPlus.disable().catchError((Object e) => debugPrint('Wakelock: $e'));
    _session.removeListener(_onSessionChanged);
    _session.dispose();
    super.dispose();
  }

  void _onSessionChanged() {
    // Cieľ splnený → chvíľu ukázať posledný klik a prejsť na výsledok.
    if (_session.isFinished && !_leaving) {
      _leaving = true;
      Timer(const Duration(milliseconds: 1500), () {
        if (mounted) _showResult();
      });
    }
  }

  void _showResult() {
    final workout = _session.finish();
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => ResultScreen(workout: workout)),
    );
  }

  Future<void> _confirmEnd() async {
    final end = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Ukončiť tréning?'),
        content: Text(
          'Máš ${formatReps(_session.count)} z ${widget.targetReps}. '
          'Výsledok si budeš môcť uložiť.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Pokračovať'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Ukončiť'),
          ),
        ],
      ),
    );
    if (end == true && mounted && !_leaving) {
      _leaving = true;
      _showResult();
    }
  }

  /// Kamera si drží stav (spustená kamera) aj pri otočení telefónu, keď sa
  /// presunie do iného rozloženia.
  final _cameraKey = GlobalKey();

  @override
  Widget build(BuildContext context) {
    final landscape =
        MediaQuery.orientationOf(context) == Orientation.landscape;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _confirmEnd();
      },
      child: Scaffold(
        // Na šírku je každý pixel výšky pre kameru – lišta sa skryje,
        // späť sa dá systémovým gestom alebo tlačidlom „Ukončiť“.
        appBar: landscape ? null : AppBar(title: const Text('Tréning')),
        body: ListenableBuilder(
          listenable: _session,
          builder: (context, _) {
            final camera = PoseSource.isSupported
                ? CameraView(
                    key: _cameraKey,
                    session: _session,
                    landscape: landscape,
                  )
                : _CameraArea(session: _session);
            final details = [
              LinearProgressIndicator(
                value: _session.progress,
                minHeight: 8,
                borderRadius: BorderRadius.circular(4),
              ),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Čas ${formatDuration(_session.elapsed)}'),
                  Text('${_session.count} / ${widget.targetReps}'),
                ],
              ),
              const SizedBox(height: 16),
              _FormStatus(issue: _session.lastIssue),
              if (AppConfig.simulation) ...[
                const SizedBox(height: 24),
                _SimulationPanel(session: _session),
              ],
              const SizedBox(height: 24),
              OutlinedButton.icon(
                onPressed: _session.isFinished ? null : _confirmEnd,
                icon: const Icon(Icons.stop),
                label: const Text('Ukončiť tréning'),
              ),
            ];

            if (!landscape) {
              return ListView(
                padding: const EdgeInsets.all(16),
                children: [camera, const SizedBox(height: 16), ...details],
              );
            }
            // Na šírku: kamera vľavo cez celú výšku, ostatné vpravo.
            return SafeArea(
              child: Row(
                children: [
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.all(8),
                      child: Center(child: camera),
                    ),
                  ),
                  SizedBox(
                    width: 320,
                    child: ListView(
                      padding: const EdgeInsets.fromLTRB(8, 16, 16, 16),
                      children: details,
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

/// Bez kamery (webový náhľad) – veľké počítadlo, kliky zo simulácie.
class _CameraArea extends StatelessWidget {
  const _CameraArea({required this.session});

  final WorkoutSession session;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return AspectRatio(
      aspectRatio: 4 / 3,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: Colors.black87,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Stack(
          children: [
            const Positioned(
              left: 12,
              top: 12,
              child: Row(
                children: [
                  Icon(
                    Icons.videocam_off_outlined,
                    color: Colors.white54,
                    size: 18,
                  ),
                  SizedBox(width: 6),
                  Text(
                    'Kamera – pripravuje sa',
                    style: TextStyle(color: Colors.white54),
                  ),
                ],
              ),
            ),
            Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    '${session.count}',
                    style: theme.textTheme.displayLarge?.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 96,
                    ),
                  ),
                  Text(
                    session.isFinished && session.count >= session.targetReps
                        ? 'Hotovo!'
                        : 'z ${session.targetReps}',
                    style: theme.textTheme.titleLarge?.copyWith(
                      color: Colors.white70,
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

class _FormStatus extends StatelessWidget {
  const _FormStatus({required this.issue});

  final FormIssue? issue;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final ok = issue == null;
    // Rovnaká výška v oboch stavoch – tlačidlá pod kartou neposkakujú.
    return Card(
      color: ok ? scheme.secondaryContainer : scheme.errorContainer,
      child: SizedBox(
        height: 88,
        child: Center(
          child: ListTile(
            leading: Icon(
              ok ? Icons.check_circle_outline : Icons.warning_amber,
            ),
            title: Text(ok ? 'Forma v poriadku' : issue!.label),
            subtitle: Text(
              ok ? 'Pokračuj, telo drž rovno.' : issue!.cue,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ),
      ),
    );
  }
}

/// Simulácia klikov – posiela do počítadla tie isté uhly ako kamera.
class _SimulationPanel extends StatelessWidget {
  const _SimulationPanel({required this.session});

  final WorkoutSession session;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final enabled = !session.isFinished && !session.isSimulating;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                const Icon(Icons.science_outlined, size: 20),
                const SizedBox(width: 8),
                Text('Simulácia', style: theme.textTheme.titleMedium),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              'Na skúšku bez cvičenia: prehrá pohyb jedného kliku '
              'cez rovnaké počítadlo a kontrolu formy ako kamera.',
              style: theme.textTheme.bodySmall,
            ),
            const SizedBox(height: 12),
            FilledButton.tonalIcon(
              onPressed: enabled ? () => session.simulate() : null,
              icon: const Icon(Icons.check),
              label: const Text('Správny klik'),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final issue in FormIssue.values)
                  ActionChip(
                    label: Text(issue.label),
                    onPressed: enabled
                        ? () => session.simulate(issue: issue)
                        : null,
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
