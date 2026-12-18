import 'package:sqflite/sqflite.dart';

import '../models/workout.dart';

/// Súhrnné čísla na domovskú obrazovku.
class WorkoutStats {
  final int totalWorkouts;
  final int totalReps;
  final int bestReps;
  final int repsThisWeek;
  final int repsToday;

  const WorkoutStats({
    this.totalWorkouts = 0,
    this.totalReps = 0,
    this.bestReps = 0,
    this.repsThisWeek = 0,
    this.repsToday = 0,
  });
}

/// Rozhranie k histórii tréningov – UI nevie, kde sú dáta uložené.
abstract interface class WorkoutRepository {
  /// Tréningy od najnovšieho.
  Future<List<Workout>> getAll();
  Future<Workout> add(Workout workout);
  Future<void> delete(int id);
  Future<WorkoutStats> stats({DateTime? now});
}

class SqliteWorkoutRepository implements WorkoutRepository {
  SqliteWorkoutRepository(this._db);

  final Database _db;
  static const _table = 'workouts';

  @override
  Future<List<Workout>> getAll() async {
    final rows = await _db.query(_table, orderBy: 'started_at DESC');
    return rows.map(Workout.fromRow).toList();
  }

  @override
  Future<Workout> add(Workout workout) async {
    final id = await _db.insert(_table, workout.toRow());
    return workout.copyWith(id: id);
  }

  @override
  Future<void> delete(int id) =>
      _db.delete(_table, where: 'id = ?', whereArgs: [id]);

  @override
  Future<WorkoutStats> stats({DateTime? now}) async {
    now ??= DateTime.now();
    // Týždeň od pondelka 0:00.
    final today = DateTime(now.year, now.month, now.day);
    final weekStart = today.subtract(Duration(days: now.weekday - 1));
    final rows = await _db.rawQuery(
      '''
      SELECT COUNT(*)                         AS workouts,
             COALESCE(SUM(completed_reps), 0) AS total,
             COALESCE(MAX(completed_reps), 0) AS best,
             COALESCE(SUM(CASE WHEN started_at >= ? THEN completed_reps END), 0) AS week,
             COALESCE(SUM(CASE WHEN started_at >= ? THEN completed_reps END), 0) AS today
      FROM $_table
    ''',
      [weekStart.millisecondsSinceEpoch, today.millisecondsSinceEpoch],
    );
    final r = rows.first;
    return WorkoutStats(
      totalWorkouts: r['workouts'] as int,
      totalReps: r['total'] as int,
      bestReps: r['best'] as int,
      repsThisWeek: r['week'] as int,
      repsToday: r['today'] as int,
    );
  }
}
