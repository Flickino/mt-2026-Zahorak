import 'package:flutter/material.dart';

import '../../models/workout.dart';
import '../app_scope.dart';
import '../format.dart';
import '../widgets/workout_summary.dart';

/// Detail uloženého tréningu.
class WorkoutDetailScreen extends StatelessWidget {
  const WorkoutDetailScreen({super.key, required this.workout});

  final Workout workout;

  Future<void> _delete(BuildContext context) async {
    final scope = AppScope.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Zmazať tréning?'),
        content: const Text('Tréning sa natrvalo odstráni z histórie.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Zrušiť'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Zmazať'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    await scope.workouts.delete(workout.id!);
    scope.historyVersion.value++;
    if (context.mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(formatDateTime(workout.startedAt)),
        actions: [
          IconButton(
            tooltip: 'Zmazať',
            icon: const Icon(Icons.delete_outline),
            onPressed: () => _delete(context),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [WorkoutSummary(workout: workout)],
      ),
    );
  }
}
