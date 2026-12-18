import 'package:flutter/material.dart';

import 'data/app_database.dart';
import 'data/settings_store.dart';
import 'data/workout_repository.dart';
import 'services/app_lock_channel.dart';
import 'services/reminder_notifications.dart';
import 'services/voice_coach.dart';
import 'state/daily_goal.dart';
import 'state/settings_controller.dart';
import 'ui/app_scope.dart';
import 'ui/app_shell.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final store = SettingsStore();
  final settings = SettingsController(store, await store.load());
  final coach = VoiceCoach();
  await coach.configure(settings.value);
  settings.addListener(() => coach.configure(settings.value));

  final database = await AppDatabase.open();
  final workouts = SqliteWorkoutRepository(database);
  final historyVersion = ValueNotifier(0);
  final daily = DailyGoalSync(
    workouts: workouts,
    settings: settings,
    historyVersion: historyVersion,
    reminder: ReminderNotifications(),
    lock: ChannelAppLock(),
  )..start();

  runApp(
    AppScope(
      workouts: workouts,
      settings: settings,
      coach: coach,
      historyVersion: historyVersion,
      daily: daily,
      child: const StcApp(),
    ),
  );
}

class StcApp extends StatelessWidget {
  const StcApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'STC – Smart Training Coach',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(colorSchemeSeed: Colors.deepOrange),
      darkTheme: ThemeData(
        colorSchemeSeed: Colors.deepOrange,
        brightness: Brightness.dark,
      ),
      home: const AppShell(),
    );
  }
}
