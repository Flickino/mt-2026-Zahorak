import 'package:shared_preferences/shared_preferences.dart';

import '../models/app_settings.dart';

/// Nastavenia v `shared_preferences` – pár jednoduchých hodnôt.
class SettingsStore {
  SettingsStore({SharedPreferencesAsync? prefs})
    : _prefs = prefs ?? SharedPreferencesAsync();

  final SharedPreferencesAsync _prefs;

  Future<AppSettings> load() async {
    const d = AppSettings();
    final target = await _prefs.getInt('default_target');
    final rate = await _prefs.getDouble('speech_rate');
    return AppSettings(
      defaultTarget: (target ?? d.defaultTarget).clamp(
        AppSettings.minTarget,
        AppSettings.maxTarget,
      ),
      countAloud: await _prefs.getBool('count_aloud') ?? d.countAloud,
      formCues: await _prefs.getBool('form_cues') ?? d.formCues,
      speechRate: (rate ?? d.speechRate).clamp(0.3, 0.7),
      dailyGoal: (await _prefs.getInt('daily_goal') ?? d.dailyGoal).clamp(
        AppSettings.minTarget,
        AppSettings.maxDailyGoal,
      ),
      reminderOn: await _prefs.getBool('reminder_on') ?? d.reminderOn,
      reminderMinutes:
          (await _prefs.getInt('reminder_minutes') ?? d.reminderMinutes).clamp(
            0,
            24 * 60 - 1,
          ),
      lockOn: await _prefs.getBool('lock_on') ?? d.lockOn,
      lockedApps: await _prefs.getStringList('locked_apps') ?? d.lockedApps,
    );
  }

  Future<void> save(AppSettings s) async {
    await _prefs.setInt('default_target', s.defaultTarget);
    await _prefs.setBool('count_aloud', s.countAloud);
    await _prefs.setBool('form_cues', s.formCues);
    await _prefs.setDouble('speech_rate', s.speechRate);
    await _prefs.setInt('daily_goal', s.dailyGoal);
    await _prefs.setBool('reminder_on', s.reminderOn);
    await _prefs.setInt('reminder_minutes', s.reminderMinutes);
    await _prefs.setBool('lock_on', s.lockOn);
    await _prefs.setStringList('locked_apps', s.lockedApps);
  }
}
