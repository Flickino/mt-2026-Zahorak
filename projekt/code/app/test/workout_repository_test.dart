import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:stc/data/app_database.dart';
import 'package:stc/data/workout_repository.dart';
import 'package:stc/models/form_issue.dart';
import 'package:stc/models/workout.dart';

void main() {
  sqfliteFfiInit();
  late Database db;
  late SqliteWorkoutRepository repo;

  setUp(() async {
    db = await AppDatabase.open(
      factory: databaseFactoryFfi,
      path: inMemoryDatabasePath,
    );
    repo = SqliteWorkoutRepository(db);
  });

  tearDown(() => db.close());

  Workout workout(
    DateTime at,
    int reps, {
    Map<FormIssue, int> issues = const {},
  }) => Workout(
    startedAt: at,
    duration: const Duration(seconds: 75),
    targetReps: 10,
    completedReps: reps,
    issues: issues,
  );

  test('tréning sa uloží aj s chybami formy a načíta od najnovšieho', () async {
    await repo.add(workout(DateTime(2026, 12, 1, 18), 8));
    await repo.add(
      workout(
        DateTime(2026, 12, 7, 9),
        10,
        issues: {FormIssue.hipsSagging: 2, FormIssue.notDeepEnough: 1},
      ),
    );

    final all = await repo.getAll();
    expect(all.map((w) => w.completedReps), [10, 8]);
    expect(all.first.issues, {
      FormIssue.hipsSagging: 2,
      FormIssue.notDeepEnough: 1,
    });
    expect(all.first.duration, const Duration(seconds: 75));
    expect(all.first.goalReached, isTrue);
  });

  test(
    'štatistiky – rekord, súčet, tento týždeň (od pondelka) a dnes',
    () async {
      await repo.add(workout(DateTime(2026, 11, 30, 10), 12)); // pondelok
      await repo.add(workout(DateTime(2026, 11, 29, 10), 20)); // nedeľa predtým
      await repo.add(workout(DateTime(2026, 12, 3, 10), 5));
      await repo.add(workout(DateTime(2026, 12, 4, 8), 4)); // dnes ráno

      final stats = await repo.stats(now: DateTime(2026, 12, 4, 12));
      expect(stats.totalWorkouts, 4);
      expect(stats.totalReps, 41);
      expect(stats.bestReps, 20);
      expect(stats.repsThisWeek, 21);
      expect(stats.repsToday, 4);
    },
  );

  test('zmazanie tréningu', () async {
    final saved = await repo.add(workout(DateTime(2026, 12, 7), 10));
    await repo.delete(saved.id!);
    expect(await repo.getAll(), isEmpty);
    expect((await repo.stats()).totalWorkouts, 0);
  });
}
