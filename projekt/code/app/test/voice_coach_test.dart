import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:stc/models/app_settings.dart';
import 'package:stc/services/voice_coach.dart';

/// Engine TTS, ktorý po reštarte odmietne jazyk, kým sa naň appka nepripojí znova.
class FakeTts extends Fake implements FlutterTts {
  bool bound = true;
  bool hasSlovak = true;
  int reconnects = 0;
  final spoken = <String>[];

  @override
  Future<dynamic> setLanguage(String language) async =>
      bound && hasSlovak ? 1 : 0;

  @override
  Future<dynamic> setSpeechRate(double rate) async => 1;

  @override
  Future<dynamic> get getDefaultEngine async => 'com.google.android.tts';

  @override
  Future<dynamic> setEngine(String engine) async {
    reconnects++;
    bound = true;
    return 1;
  }

  @override
  Future<dynamic> speak(String text, {bool focus = false}) async {
    spoken.add(text);
    return 1;
  }
}

void main() {
  test(
    'po reštarte enginu sa tréner pripojí znova a hovorí po slovensky',
    () async {
      final tts = FakeTts();
      final coach = VoiceCoach(tts: tts);
      await coach.configure(const AppSettings());

      tts.bound = false; // systém reštartoval Google TTS
      await coach.say('Jeden');

      expect(tts.reconnects, 1);
      expect(tts.spoken, ['Jeden']);
      expect(coach.languageMissing, isFalse);
    },
  );

  test(
    'chýbajúci slovenský hlas sa zistí raz, nepripája sa stále dokola',
    () async {
      final tts = FakeTts()..hasSlovak = false;
      final coach = VoiceCoach(tts: tts);
      await coach.configure(const AppSettings());

      await coach.say('Jeden');
      await coach.say('Dva');

      expect(coach.languageMissing, isTrue);
      expect(tts.reconnects, 1);
      expect(tts.spoken, ['Jeden', 'Dva']);
    },
  );
}
