import 'package:flutter/material.dart';

import '../../data/workout_repository.dart';
import '../app_scope.dart';
import 'setup_screen.dart';

/// Domov – súhrn a štart tréningu.
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final scope = AppScope.of(context);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('STC')),
      body: ValueListenableBuilder<int>(
        valueListenable: scope.historyVersion,
        builder: (context, version, _) => FutureBuilder<WorkoutStats>(
          key: ValueKey(version),
          future: scope.workouts.stats(),
          builder: (context, snapshot) {
            final stats = snapshot.data ?? const WorkoutStats();
            return ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Text(
                  'Smart Training Coach',
                  style: theme.textTheme.headlineSmall,
                ),
                const SizedBox(height: 4),
                Text(
                  'Kamera sleduje tvoje kliky, počíta ich a hlasom ťa '
                  'upozorní, keď robíš niečo zle.',
                  style: theme.textTheme.bodyMedium,
                ),
                const SizedBox(height: 24),
                ListenableBuilder(
                  listenable: scope.settings,
                  builder: (context, _) => _TodayCard(
                    done: stats.repsToday,
                    goal: scope.settings.value.dailyGoal,
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    _StatCard(
                      label: 'Tento týždeň',
                      value: '${stats.repsThisWeek}',
                    ),
                    const SizedBox(width: 12),
                    _StatCard(label: 'Rekord', value: '${stats.bestReps}'),
                    const SizedBox(width: 12),
                    _StatCard(
                      label: 'Tréningy',
                      value: '${stats.totalWorkouts}',
                    ),
                  ],
                ),
                if (snapshot.hasError)
                  Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: Text(
                      'Štatistiky sa nepodarilo načítať.',
                      style: TextStyle(color: theme.colorScheme.error),
                    ),
                  ),
                const SizedBox(height: 32),
                FilledButton.icon(
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(56),
                    textStyle: theme.textTheme.titleMedium,
                  ),
                  onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const SetupScreen()),
                  ),
                  icon: const Icon(Icons.play_arrow),
                  label: const Text('Začať tréning'),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

/// Denný cieľ – koľko klikov je dnes odcvičených.
class _TodayCard extends StatelessWidget {
  const _TodayCard({required this.done, required this.goal});

  final int done;
  final int goal;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final met = done >= goal;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Dnes', style: theme.textTheme.titleMedium),
            const SizedBox(height: 8),
            Text(
              '$done / $goal klikov',
              key: const Key('today-reps'),
              style: theme.textTheme.headlineMedium,
            ),
            const SizedBox(height: 8),
            LinearProgressIndicator(value: (done / goal).clamp(0, 1)),
            const SizedBox(height: 8),
            Text(
              met
                  ? 'Denný cieľ je splnený.'
                  : 'Do denného cieľa ti chýba ${goal - done} klikov.',
              style: theme.textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Expanded(
      child: Card(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 8),
          child: Column(
            children: [
              Text(value, style: theme.textTheme.headlineMedium),
              const SizedBox(height: 4),
              Text(
                label,
                style: theme.textTheme.bodySmall,
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
