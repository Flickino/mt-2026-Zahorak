import 'package:flutter/material.dart';

import '../../models/workout.dart';
import '../format.dart';

/// Čísla a chyby formy jedného tréningu (výsledok aj detail v histórii).
class WorkoutSummary extends StatelessWidget {
  const WorkoutSummary({super.key, required this.workout});

  final Workout workout;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final w = workout;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 20),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                _Number(
                  value: '${w.completedReps} / ${w.targetReps}',
                  label: 'kliky',
                ),
                _Number(value: formatDuration(w.duration), label: 'čas'),
                _Number(value: '${w.issueCount}', label: 'chyby formy'),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        Text('Forma', style: theme.textTheme.titleMedium),
        const SizedBox(height: 8),
        if (w.issues.isEmpty)
          const Card(
            child: ListTile(
              leading: Icon(Icons.check_circle_outline),
              title: Text('Bez chýb'),
            ),
          )
        else
          Card(
            child: Column(
              children: [
                for (final e in w.issues.entries)
                  ListTile(
                    leading: const Icon(Icons.warning_amber),
                    title: Text(e.key.label),
                    subtitle: Text(e.key.cue),
                    trailing: Text(
                      '${e.value}×',
                      style: theme.textTheme.titleMedium,
                    ),
                  ),
              ],
            ),
          ),
      ],
    );
  }
}

class _Number extends StatelessWidget {
  const _Number({required this.value, required this.label});

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      children: [
        Text(value, style: theme.textTheme.titleLarge),
        Text(label, style: theme.textTheme.bodySmall),
      ],
    );
  }
}
