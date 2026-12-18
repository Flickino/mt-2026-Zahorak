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

  /// Denný cieľ – koľko klikov treba za deň spolu odcvičiť.
  final int dailyGoal;

  /// Denná pripomienka notifikáciou, kým nie je cieľ splnený.
  final bool reminderOn;

  /// Čas pripomienky v minútach od polnoci.
  final int reminderMinutes;

  /// Zámok vybraných aplikácií, kým nie je denný cieľ splnený.
  final bool lockOn;

  /// Balíky (package name) zamknutých aplikácií.
  final List<String> lockedApps;

  const AppSettings({
    this.defaultTarget = 10,
    this.countAloud = true,
    this.formCues = true,
    this.speechRate = 0.5,
    this.dailyGoal = 30,
    this.reminderOn = false,
    this.reminderMinutes = 18 * 60,
    this.lockOn = false,
    this.lockedApps = const [],
  });

  static const minTarget = 1;
  static const maxTarget = 100;
  static const maxDailyGoal = 500;

  AppSettings copyWith({
    int? defaultTarget,
    bool? countAloud,
    bool? formCues,
    double? speechRate,
    int? dailyGoal,
    bool? reminderOn,
    int? reminderMinutes,
    bool? lockOn,
    List<String>? lockedApps,
  }) => AppSettings(
    defaultTarget: defaultTarget ?? this.defaultTarget,
    countAloud: countAloud ?? this.countAloud,
    formCues: formCues ?? this.formCues,
    speechRate: speechRate ?? this.speechRate,
    dailyGoal: dailyGoal ?? this.dailyGoal,
    reminderOn: reminderOn ?? this.reminderOn,
    reminderMinutes: reminderMinutes ?? this.reminderMinutes,
    lockOn: lockOn ?? this.lockOn,
    lockedApps: lockedApps ?? this.lockedApps,
  );
}
