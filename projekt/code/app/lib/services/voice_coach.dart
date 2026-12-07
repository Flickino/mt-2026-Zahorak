import 'package:flutter/foundation.dart';
import 'package:flutter_tts/flutter_tts.dart';

import '../config/app_config.dart';
import '../models/app_settings.dart';
import '../models/form_issue.dart';

/// Hlasový tréner (text-to-speech telefónu).
///
/// Počet sa hovorí vždy hneď; upozornenie na tú istú chybu najviac raz za
/// [issueCooldown], aby tréner neopakoval stále tú istú vetu.
class VoiceCoach {
  VoiceCoach({FlutterTts? tts, this.issueCooldown = const Duration(seconds: 4)})
    : _tts = tts ?? FlutterTts();

  final FlutterTts _tts;
  final Duration issueCooldown;
  final Map<FormIssue, DateTime> _lastSaid = {};
  AppSettings _settings = const AppSettings();

  Future<void> configure(AppSettings settings) async {
    _settings = settings;
    try {
      await _tts.setLanguage(AppConfig.ttsLanguage);
      await _tts.setSpeechRate(settings.speechRate);
    } catch (e) {
      // Zariadenie nemá slovenský hlas – tréner bude hovoriť predvoleným.
      debugPrint('VoiceCoach: nastavenie hlasu zlyhalo: $e');
    }
  }

  Future<void> sayCount(int count) async {
    if (_settings.countAloud) await _say('$count');
  }

  Future<void> sayIssue(FormIssue issue, {DateTime? now}) async {
    if (!_settings.formCues) return;
    now ??= DateTime.now();
    final last = _lastSaid[issue];
    if (last != null && now.difference(last) < issueCooldown) return;
    _lastSaid[issue] = now;
    await _say(issue.cue);
  }

  Future<void> say(String text) => _say(text);

  Future<void> _say(String text) async {
    try {
      await _tts.speak(text);
    } catch (e) {
      // Hlas je doplnok – keď TTS nie je dostupné, tréning pokračuje.
      debugPrint('VoiceCoach: TTS zlyhalo: $e');
    }
  }

  Future<void> stop() async {
    try {
      await _tts.stop();
    } catch (e) {
      debugPrint('VoiceCoach: zastavenie zlyhalo: $e');
    }
  }
}
