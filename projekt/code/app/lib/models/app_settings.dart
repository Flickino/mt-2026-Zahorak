/// Nastavenia, ktoré prežijú reštart (`shared_preferences`).
class AppSettings {
  /// Predvolený počet klikov v tréningu.
  final int defaultTarget;

  /// Tréner nahlas počíta kliky.
  final bool countAloud;

  /// Tréner nahlas upozorňuje na chyby formy.
  final bool formCues;

  /// Rýchlosť reči 0,3 – 0,7 (0,5 = normálna).
  final double speechRate;

  const AppSettings({
    this.defaultTarget = 10,
    this.countAloud = true,
    this.formCues = true,
    this.speechRate = 0.5,
  });

  static const minTarget = 1;
  static const maxTarget = 100;

  AppSettings copyWith({
    int? defaultTarget,
    bool? countAloud,
    bool? formCues,
    double? speechRate,
  }) => AppSettings(
    defaultTarget: defaultTarget ?? this.defaultTarget,
    countAloud: countAloud ?? this.countAloud,
    formCues: formCues ?? this.formCues,
    speechRate: speechRate ?? this.speechRate,
  );
}
