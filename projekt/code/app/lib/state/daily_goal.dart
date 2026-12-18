import 'package:flutter/foundation.dart';

import '../data/workout_repository.dart';
import 'settings_controller.dart';

/// Pripomienky tréningu (notifikácie).
abstract interface class DailyReminder {
  /// Povolenie notifikácií; false = používateľ ich odmietol.
  Future<bool> requestPermission();

  /// Nahradí naplánované pripomienky novými časmi.
  Future<void> schedule(List<DateTime> times, String body);
  Future<void> cancel();
}

/// Zámok vybraných aplikácií (Android – služba prístupnosti).
abstract interface class AppLock {
  /// [metDay] = deň (`dayKey`), keď bol cieľ splnený; v iný deň zámok platí.
  /// [remaining] = koľko klikov dnes chýba (text notifikácie zámku).
  Future<void> update({
    required bool enabled,
    required List<String> packages,
    required String metDay,
    required int remaining,
  });

  /// Je služba zámku zapnutá v nastaveniach prístupnosti?
  Future<bool> isServiceEnabled();
  Future<void> openServiceSettings();

  /// Spúšťateľné aplikácie v telefóne: balík → názov.
  Future<Map<String, String>> installedApps();

  /// Názov aplikácie, z ktorej zámok práve presmeroval do STC (raz, potom null).
  Future<String?> takeLockedApp();
}

String dayKey(DateTime d) =>
    '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

/// Časy pripomienok na najbližších [days] dní o [minutes] od polnoci.
/// Dnešok len vtedy, keď cieľ ešte nie je splnený a čas ešte nenastal.
List<DateTime> reminderTimes({
  required DateTime now,
  required int minutes,
  required bool doneToday,
  int days = 7,
}) => [
  for (var i = 0; i < days; i++)
    DateTime(now.year, now.month, now.day + i, minutes ~/ 60, minutes % 60),
].where((t) => t.isAfter(now) && !(doneToday && t.day == now.day)).toList();

/// Drží pripomienky a zámok v súlade s nastaveniami a dnešnými klikmi.
/// Spustí sa pri štarte, pri zmene nastavení a po uložení tréningu.
class DailyGoalSync {
  DailyGoalSync({
    required this.workouts,
    required this.settings,
    required this.historyVersion,
    required this.reminder,
    required this.lock,
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

  final WorkoutRepository workouts;
  final SettingsController settings;
  final ValueListenable<int> historyVersion;
  final DailyReminder reminder;
  final AppLock lock;
  final DateTime Function() _clock;

  /// Dnes odcvičené kliky.
  final repsToday = ValueNotifier(0);

  void start() {
    settings.addListener(sync);
    historyVersion.addListener(sync);
    sync();
  }

  Future<void> sync() async {
    final now = _clock();
    final s = settings.value;
    try {
      final stats = await workouts.stats(now: now);
      repsToday.value = stats.repsToday;
      final done = stats.repsToday >= s.dailyGoal;
      if (s.reminderOn) {
        await reminder.schedule(
          reminderTimes(now: now, minutes: s.reminderMinutes, doneToday: done),
          'Dnešný cieľ je ${s.dailyGoal} klikov – poď si zacvičiť.',
        );
      } else {
        await reminder.cancel();
      }
      await lock.update(
        enabled: s.lockOn,
        packages: s.lockedApps,
        metDay: done ? dayKey(now) : '',
        remaining: done ? 0 : s.dailyGoal - stats.repsToday,
      );
    } catch (e) {
      // Pripomienky a zámok sú doplnok – tréning funguje aj bez nich.
      debugPrint('DailyGoalSync: $e');
    }
  }
}
