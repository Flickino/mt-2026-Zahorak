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
