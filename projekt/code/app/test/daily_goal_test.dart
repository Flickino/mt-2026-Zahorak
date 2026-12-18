import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:stc/data/settings_store.dart';
import 'package:stc/data/workout_repository.dart';
import 'package:stc/models/app_settings.dart';
import 'package:stc/models/workout.dart';
import 'package:stc/state/daily_goal.dart';
import 'package:stc/services/voice_coach.dart';
import 'package:stc/state/settings_controller.dart';
import 'package:stc/ui/app_scope.dart';
import 'package:stc/ui/screens/settings_screen.dart';

class _Store implements SettingsStore {
  @override
  Future<AppSettings> load() async => const AppSettings();
  @override
  Future<void> save(AppSettings s) async {}
}

class _Workouts implements WorkoutRepository {
  int today = 0;
  @override
  Future<WorkoutStats> stats({DateTime? now}) async =>
      WorkoutStats(repsToday: today);
  @override
  Future<List<Workout>> getAll() async => [];
  @override
  Future<Workout> add(Workout workout) async => workout;
  @override
  Future<void> delete(int id) async {}
}

class _Reminder implements DailyReminder {
  List<DateTime>? times;
  @override
  Future<bool> requestPermission() async => true;
  @override
  Future<void> schedule(List<DateTime> t, String body) async => times = t;
  @override
  Future<void> cancel() async => times = null;
}

class _Lock implements AppLock {
  String? metDay;
  bool? enabled;
  int? remaining;
  @override
  Future<void> update({
    required bool enabled,
    required List<String> packages,
    required String metDay,
    required int remaining,
  }) async {
    this.enabled = enabled;
    this.metDay = metDay;
    this.remaining = remaining;
  }

  @override
  Future<bool> isServiceEnabled() async => true;
  @override
  Future<void> openServiceSettings() async {}
  @override
  Future<Map<String, String>> installedApps() async => {};
  @override
  Future<String?> takeLockedApp() async => null;
}

void main() {
  final now = DateTime(2026, 12, 18, 12);

  test('pripomienky na 7 dní, dnešok len keď cieľ nie je splnený', () {
    final open = reminderTimes(now: now, minutes: 18 * 60, doneToday: false);
    expect(open.length, 7);
    expect(open.first, DateTime(2026, 12, 18, 18));
    expect(open.last, DateTime(2026, 12, 24, 18));

    final done = reminderTimes(now: now, minutes: 18 * 60, doneToday: true);
    expect(done.first, DateTime(2026, 12, 19, 18));
    expect(done.length, 6);
  });

  test('čas, ktorý dnes už prešiel, sa preskočí; prechod cez mesiac', () {
    final t = reminderTimes(
      now: DateTime(2026, 12, 30, 20),
      minutes: 7 * 60 + 30,
      doneToday: false,
      days: 3,
    );
    expect(t, [DateTime(2026, 12, 31, 7, 30), DateTime(2027, 1, 1, 7, 30)]);
  });

  test('dayKey má tvar yyyy-MM-dd ako v natívnej službe zámku', () {
    expect(dayKey(DateTime(2026, 1, 5)), '2026-01-05');
  });

  test('zámok sa uvoľní na dnešok, keď je denný cieľ splnený', () async {
    final workouts = _Workouts();
    final settings = SettingsController(
      _Store(),
      const AppSettings(dailyGoal: 20, reminderOn: true, lockOn: true),
    );
    final reminder = _Reminder();
    final lock = _Lock();
    final history = ValueNotifier(0);
    DailyGoalSync(
      workouts: workouts,
      settings: settings,
      historyVersion: history,
      reminder: reminder,
      lock: lock,
      clock: () => now,
    ).start();
    await pumpEventQueue();

    expect(lock.enabled, isTrue);
    expect(lock.metDay, '');
    expect(lock.remaining, 20);
    expect(reminder.times!.first, DateTime(2026, 12, 18, 18));

    workouts.today = 20; // uložený tréning
    history.value++;
    await pumpEventQueue();

    expect(lock.metDay, '2026-12-18');
    expect(lock.remaining, 0);
    expect(reminder.times!.first, DateTime(2026, 12, 19, 18));

    await settings.update(settings.value.copyWith(reminderOn: false));
    await pumpEventQueue();
    expect(reminder.times, isNull);
  });

  testWidgets('zmena denného cieľa a zámku sa ukáže hneď, bez reštartu', (
    tester,
  ) async {
    final workouts = _Workouts();
    final settings = SettingsController(_Store(), const AppSettings());
    final history = ValueNotifier(0);
    await tester.pumpWidget(
      AppScope(
        workouts: workouts,
        settings: settings,
        coach: VoiceCoach(),
        historyVersion: history,
        daily: DailyGoalSync(
          workouts: workouts,
          settings: settings,
          historyVersion: history,
          reminder: _Reminder(),
          lock: _Lock(),
        ),
        child: const MaterialApp(home: SettingsScreen()),
      ),
    );
    expect(find.text('30 klikov za deň'), findsOneWidget);

    await tester.tap(find.byTooltip('Viac'));
    await tester.pump();
    expect(find.text('35 klikov za deň'), findsOneWidget);

    expect(find.byKey(const Key('lock-apps')), findsNothing);
    await tester.tap(find.byKey(const Key('lock-switch')));
    await tester.pump();
    expect(find.byKey(const Key('lock-apps')), findsOneWidget);
  });
}
