import 'dart:convert';

import 'form_issue.dart';

/// Jeden odcvičený tréning.
class Workout {
  final int? id;
  final DateTime startedAt;
  final Duration duration;
  final int targetReps;
  final int completedReps;

  /// Koľkokrát sa ktorá chyba formy objavila.
  final Map<FormIssue, int> issues;

  const Workout({
    this.id,
    required this.startedAt,
    required this.duration,
    required this.targetReps,
    required this.completedReps,
    this.issues = const {},
  });

  bool get goalReached => completedReps >= targetReps;
  int get issueCount => issues.values.fold(0, (a, b) => a + b);

  Workout copyWith({int? id}) => Workout(
    id: id ?? this.id,
    startedAt: startedAt,
    duration: duration,
    targetReps: targetReps,
    completedReps: completedReps,
    issues: issues,
  );

  Map<String, Object?> toRow() => {
    if (id != null) 'id': id,
    'started_at': startedAt.millisecondsSinceEpoch,
    'duration_ms': duration.inMilliseconds,
    'target_reps': targetReps,
    'completed_reps': completedReps,
    'issues': jsonEncode({for (final e in issues.entries) e.key.name: e.value}),
  };

  static Workout fromRow(Map<String, Object?> row) {
    final raw = jsonDecode(row['issues'] as String) as Map<String, dynamic>;
    final byName = FormIssue.values.asNameMap();
    return Workout(
      id: row['id'] as int,
      startedAt: DateTime.fromMillisecondsSinceEpoch(row['started_at'] as int),
      duration: Duration(milliseconds: row['duration_ms'] as int),
      targetReps: row['target_reps'] as int,
      completedReps: row['completed_reps'] as int,
      issues: {
        // Neznáme chyby (zo staršej verzie appky) sa preskočia.
        for (final e in raw.entries)
          if (byName[e.key] != null) byName[e.key]!: (e.value as num).toInt(),
      },
    );
  }
}
