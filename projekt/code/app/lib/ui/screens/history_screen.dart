import 'package:flutter/material.dart';

import '../../models/workout.dart';
import '../app_scope.dart';
import '../format.dart';
import '../widgets/state_views.dart';
import 'workout_detail_screen.dart';

/// História tréningov – načítavanie, chyba, prázdny zoznam, dáta.
class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  Future<List<Workout>>? _workouts;
  int _loadedVersion = -1;

  void _load() {
    final scope = AppScope.of(context);
    _loadedVersion = scope.historyVersion.value;
    _workouts = scope.workouts.getAll();
  }

  @override
  Widget build(BuildContext context) {
    final scope = AppScope.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('História')),
      body: ValueListenableBuilder<int>(
        valueListenable: scope.historyVersion,
        builder: (context, version, _) {
          if (version != _loadedVersion) _load();
          return FutureBuilder<List<Workout>>(
            future: _workouts,
            builder: (context, snapshot) {
              if (snapshot.connectionState != ConnectionState.done) {
                return const Center(child: CircularProgressIndicator());
              }
              if (snapshot.hasError) {
                return MessageView(
                  icon: Icons.error_outline,
                  title: 'Históriu sa nepodarilo načítať',
                  text: '${snapshot.error}',
                  action: FilledButton.tonal(
                    onPressed: () => setState(_load),
                    child: const Text('Skúsiť znova'),
                  ),
                );
              }
              final workouts = snapshot.data!;
              if (workouts.isEmpty) {
                return const MessageView(
                  icon: Icons.fitness_center,
                  title: 'Zatiaľ žiadny tréning',
                  text:
                      'Po prvom tréningu tu uvidíš počty klikov a chyby formy.',
                );
              }
              return RefreshIndicator(
                onRefresh: () async {
                  setState(_load);
                  await _workouts;
                },
                child: ListView.builder(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  itemCount: workouts.length,
                  itemBuilder: (context, i) =>
                      _WorkoutTile(workout: workouts[i]),
                ),
              );
            },
          );
        },
      ),
    );
  }
}

class _WorkoutTile extends StatelessWidget {
  const _WorkoutTile({required this.workout});

  final Workout workout;

  @override
  Widget build(BuildContext context) {
    final w = workout;
    final scheme = Theme.of(context).colorScheme;
    return ListTile(
      leading: CircleAvatar(
        backgroundColor: w.goalReached
            ? scheme.primaryContainer
            : scheme.surfaceContainerHighest,
        child: Text('${w.completedReps}'),
      ),
      title: Text('${formatReps(w.completedReps)} z ${w.targetReps}'),
      subtitle: Text(
        '${formatDateTime(w.startedAt)} · ${formatDuration(w.duration)}',
      ),
      trailing: w.issueCount == 0
          ? const Icon(Icons.check_circle_outline)
          : Badge(
              label: Text('${w.issueCount}'),
              child: const Icon(Icons.warning_amber),
            ),
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => WorkoutDetailScreen(workout: w)),
      ),
    );
  }
}
