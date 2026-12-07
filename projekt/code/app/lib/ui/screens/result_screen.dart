import 'package:flutter/material.dart';

import '../../models/workout.dart';
import '../app_scope.dart';
import '../format.dart';
import '../widgets/workout_summary.dart';

/// Výsledok tréningu – uložiť alebo zahodiť.
class ResultScreen extends StatefulWidget {
  const ResultScreen({super.key, required this.workout});

  final Workout workout;

  @override
  State<ResultScreen> createState() => _ResultScreenState();
}

class _ResultScreenState extends State<ResultScreen> {
  bool _saving = false;

  Future<void> _save() async {
    final scope = AppScope.of(context);
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _saving = true);
    try {
      await scope.workouts.add(widget.workout);
      scope.historyVersion.value++;
      if (!mounted) return;
      Navigator.pop(context);
      messenger.showSnackBar(
        SnackBar(
          content: Text('Uložené: ${formatReps(widget.workout.completedReps)}'),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      messenger.showSnackBar(SnackBar(content: Text('Uloženie zlyhalo: $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final w = widget.workout;
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Výsledok')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Icon(
            w.goalReached ? Icons.emoji_events : Icons.flag_outlined,
            size: 72,
            color: theme.colorScheme.primary,
          ),
          const SizedBox(height: 8),
          Text(
            w.goalReached ? 'Cieľ splnený!' : 'Dobrá práca',
            style: theme.textTheme.headlineSmall,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 24),
          WorkoutSummary(workout: w),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: _saving ? null : () => Navigator.pop(context),
                  child: const Text('Zahodiť'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: FilledButton(
                  onPressed: _saving || w.completedReps == 0 ? null : _save,
                  child: const Text('Uložiť'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
