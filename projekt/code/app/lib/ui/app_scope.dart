import 'package:flutter/widgets.dart';

import '../data/workout_repository.dart';
import '../services/voice_coach.dart';
import '../state/daily_goal.dart';
import '../state/settings_controller.dart';

/// Služby appky dostupné všetkým obrazovkám cez `AppScope.of(context)`.
class AppScope extends InheritedWidget {
  const AppScope({
    super.key,
    required this.workouts,
    required this.settings,
    required this.coach,
    required this.historyVersion,
    required this.daily,
    required super.child,
  });

  final WorkoutRepository workouts;
  final SettingsController settings;
  final VoiceCoach coach;

  /// Zvýši sa pri každej zmene histórie – obrazovky so zoznamom sa obnovia.
  final ValueNotifier<int> historyVersion;

  /// Denný cieľ – dnešné kliky, pripomienky a zámok aplikácií.
  final DailyGoalSync daily;

  static AppScope of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AppScope>()!;

  /// Bez závislosti – dá sa volať aj v `initState`.
  static AppScope read(BuildContext context) =>
      context.getInheritedWidgetOfExactType<AppScope>()!;

  @override
  bool updateShouldNotify(AppScope old) => false;
}
