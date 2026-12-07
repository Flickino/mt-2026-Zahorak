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
/// obrazovke a tréner ich povie nahlas. Zdrojom snímok bude kamera
/// s ML Kit, dovtedy [simulate] – posiela tie isté metriky ako pri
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

  int get count => _counter.count;
  Map<FormIssue, int> get issues => _counter.issues;
  /// Posledná chyba formy. Zostane na obrazovke, kým cvičenec nespraví
  /// klik bez chyby – inak by pri rýchlom kliku zmizla skôr, než ju uvidí.
  FormIssue? get lastIssue => _lastIssue;
  bool get isFinished => _finished;
  bool get isSimulating => _simulation != null;
  Duration get elapsed => _clock().difference(_startedAt);
  double get progress => (count / targetReps).clamp(0, 1);

  /// Spracuje jednu snímku z kamery (alebo simulácie).
  void addFrame(PoseMetrics metrics) {
    if (_finished) return;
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
