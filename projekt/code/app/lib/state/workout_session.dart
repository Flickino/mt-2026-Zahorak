import 'dart:async';

import 'package:flutter/foundation.dart';

import '../models/form_issue.dart';
import '../models/workout.dart';
import '../pose/pose_analyzer.dart';
import '../pose/rep_counter.dart';
import '../services/voice_coach.dart';

/// Stav jedného prebiehajúceho tréningu.
///
/// Snímky ([PoseMetrics]) idú do [RepCounter]; jeho udalosti sa ukážu na
/// obrazovke a tréner ich povie nahlas. Zdrojom snímok je kamera s ML Kit
/// (`CameraView`) alebo [simulate] – posiela tie isté metriky ako pri
/// skutočnom kliku, takže sa skúša tá istá logika.
class WorkoutSession extends ChangeNotifier {
  WorkoutSession({
    required this.targetReps,
    required this._coach,
    RepCounter? counter,
    DateTime Function()? clock,
  }) : _counter = counter ?? RepCounter(),
       _clock = clock ?? DateTime.now {
    _startedAt = _clock();
    _ticker = Timer.periodic(
      const Duration(seconds: 1),
      (_) => notifyListeners(),
    );
  }

  final int targetReps;
  final VoiceCoach _coach;
  final RepCounter _counter;
  final DateTime Function() _clock;
  late final DateTime _startedAt;
  late final Timer _ticker;
  Timer? _simulation;

  FormIssue? _lastIssue;
  bool _issueInRep = false;
  bool _finished = false;

  PoseMetrics? _lastMetrics;
  bool _bodyVisible = true;
  bool _inPosition = true;
  PositionProblem? _positionProblem;
  int _outOfPositionFrames = 0;
  DateTime? _lastPositionCue;
  int _missingFrames = 0;
  DateTime? _lastBodyCue;

  /// Koľko snímok za sebou bez celého tela znamená „nevidím ťa“ (~1 s).
  static const missingFramesLimit = 15;

  int get count => _counter.count;
  Map<FormIssue, int> get issues => _counter.issues;

  /// Posledná chyba formy. Zostane na obrazovke, kým cvičenec nespraví
  /// klik bez chyby – inak by pri rýchlom kliku zmizla skôr, než ju uvidí.
  FormIssue? get lastIssue => _lastIssue;
  bool get isFinished => _finished;

  /// Posledné uhly – na obrazovke pomáhajú pri doladení prahov.
  PoseMetrics? get lastMetrics => _lastMetrics;

  /// Kamera vidí celé telo (ramená až členky).
  bool get bodyVisible => _bodyVisible;

  /// Cvičenec je v polohe kliku (telo vodorovne, nohy vystreté).
  bool get inPosition => _inPosition;

  /// Prečo nie je v polohe kliku (posledná snímka mimo polohy).
  PositionProblem? get positionProblem => _positionProblem;
  bool get isSimulating => _simulation != null;
  Duration get elapsed => _clock().difference(_startedAt);
  double get progress => (count / targetReps).clamp(0, 1);

  /// Spracuje jednu snímku z kamery (alebo simulácie).
  void addFrame(PoseMetrics metrics) {
    if (_finished) return;
    _lastMetrics = metrics;
    _missingFrames = 0;
    _bodyVisible = true;
    if (!metrics.inPushUpPosition) {
      _positionProblem = metrics.positionProblem;
      _onOutOfPosition();
      notifyListeners();
      return;
    }
    _inPosition = true;
    _outOfPositionFrames = 0;
    for (final event in _counter.process(metrics)) {
      switch (event) {
        case RepCompleted(:final count):
          if (!_issueInRep) _lastIssue = null;
          _issueInRep = false;
          if (count >= targetReps) {
            _coach.say('$count. Hotovo, výborne!');
            _finish();
          } else {
            _coach.sayCount(count);
          }
        case IssueDetected(:final issue):
          _lastIssue = issue;
          _issueInRep = true;
          _coach.sayIssue(issue);
      }
    }
    notifyListeners();
  }

  /// Stojí alebo sedí pred kamerou – nepočítať, po chvíli to povedať.
  void _onOutOfPosition() {
    _outOfPositionFrames++;
    if (_outOfPositionFrames < missingFramesLimit * 2) return;
    _inPosition = false;
    final now = _clock();
    if (_lastPositionCue == null ||
        now.difference(_lastPositionCue!) > const Duration(seconds: 15)) {
      _lastPositionCue = now;
      _coach.say('Zaujmi polohu kliku.');
    }
  }

  /// Snímka, na ktorej nie je vidieť celé telo (alebo žiadny človek).
  void addMissingFrame() {
    if (_finished) return;
    _missingFrames++;
    if (_missingFrames < missingFramesLimit || !_bodyVisible) return;
    _bodyVisible = false;
    final now = _clock();
    if (_lastBodyCue == null ||
        now.difference(_lastBodyCue!) > const Duration(seconds: 8)) {
      _lastBodyCue = now;
      _coach.say('Nevidím ťa celého. Polož telefón ďalej, bokom od seba.');
    }
    notifyListeners();
  }

  /// Prehrá jeden klik ako postupnosť snímok (25 snímok za sekundu).
  void simulate({FormIssue? issue}) {
    if (_finished || _simulation != null) return;
    final frames = simulatedRep(issue: issue);
    var i = 0;
    _simulation = Timer.periodic(const Duration(milliseconds: 40), (timer) {
      if (i >= frames.length || _finished) {
        timer.cancel();
        _simulation = null;
        notifyListeners();
        return;
      }
      addFrame(frames[i++]);
    });
    notifyListeners();
  }

  /// Ukončí tréning a vráti výsledok na uloženie.
  Workout finish() {
    _finish();
    return Workout(
      startedAt: _startedAt,
      duration: elapsed,
      targetReps: targetReps,
      completedReps: count,
      issues: issues,
    );
  }

  void _finish() {
    _finished = true;
    _simulation?.cancel();
    _simulation = null;
    _ticker.cancel();
  }

  @override
  void dispose() {
    _finish();
    _coach.stop();
    super.dispose();
  }
}

/// Uhly v lakti a odklon bokov počas jedného kliku – s chybou alebo bez.
@visibleForTesting
List<PoseMetrics> simulatedRep({FormIssue? issue}) {
  List<double> sweep(double from, double to, double step) => [
    for (var a = from; step < 0 ? a >= to : a <= to; a += step) a,
  ];

  final angles = switch (issue) {
    FormIssue.notDeepEnough => [...sweep(170, 115, -5), ...sweep(120, 170, 5)],
    FormIssue.noLockout => [
      ...sweep(170, 85, -5),
      ...sweep(90, 135, 5),
      ...sweep(130, 85, -5),
      ...sweep(90, 170, 5),
    ],
    _ => [...sweep(170, 80, -5), ...sweep(85, 170, 5)],
  };
  final hip = switch (issue) {
    FormIssue.hipsSagging => 30.0,
    FormIssue.hipsPiked => -30.0,
    _ => 3.0,
  };
  return [
    for (final a in angles) PoseMetrics(elbowAngle: a, hipDeviation: hip),
  ];
}
