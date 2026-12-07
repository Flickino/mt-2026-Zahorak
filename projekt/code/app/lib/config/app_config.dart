/// Konfigurácia mimo kódu – načíta sa pri spustení cez
/// `flutter run --dart-define-from-file=.env` (vzor je v `env.example`).
class AppConfig {
  /// Ukáže na obrazovke tréningu panel na simuláciu klikov – kým nie je
  /// pripojená kamera, alebo na predvedenie bez cvičenia.
  static const simulation = bool.fromEnvironment(
    'SIMULATION',
    defaultValue: true,
  );

  /// Jazyk hlasu trénera (BCP-47).
  static const ttsLanguage = String.fromEnvironment(
    'TTS_LANGUAGE',
    defaultValue: 'sk-SK',
  );
}
