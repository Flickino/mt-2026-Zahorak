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
    );
  }

  Future<void> save(AppSettings s) async {
    await _prefs.setInt('default_target', s.defaultTarget);
    await _prefs.setBool('count_aloud', s.countAloud);
    await _prefs.setBool('form_cues', s.formCues);
    await _prefs.setDouble('speech_rate', s.speechRate);
  }
}
