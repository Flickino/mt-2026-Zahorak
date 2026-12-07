import '../models/form_issue.dart';
import 'pose_analyzer.dart';

/// Udalosť z počítadla – na ňu reaguje obrazovka aj hlasový tréner.
sealed class CoachEvent {
  const CoachEvent();
}

/// Dokončený správny klik.
class RepCompleted extends CoachEvent {
  final int count;
  const RepCompleted(this.count);
}

/// Chyba formy.
class IssueDetected extends CoachEvent {
  final FormIssue issue;
  const IssueDetected(this.issue);
}

enum _Phase { top, descending, bottom }

/// Počítanie klikov podľa uhla v lakti a kontrola formy.
///
/// Stavy: **hore** (ruky vystreté) → **ide dole** → **dole** (lakte pod
/// [bottomAngle]) → späť **hore** = 1 klik. Medzi prahmi je rezerva, aby
/// šum detektora nepočítal jeden klik dvakrát.
class RepCounter {
  RepCounter({
    this.topAngle = 155,
    this.startDescentAngle = 140,
    this.bottomAngle = 95,
    this.reboundAngle = 125,
    this.hipTolerance = 20,
    this.hipFramesToReport = 4,
  });

  /// Nad týmto uhlom sú ruky vystreté.
  final double topAngle;

  /// Pod týmto uhlom sa začína pohyb dole.
  final double startDescentAngle;

  /// Pod týmto uhlom je klik dostatočne hlboký.
  final double bottomAngle;

  /// Keď sa po dosiahnutí spodku zdvihne nad tento uhol a znova klesne bez
  /// vystretia rúk, je to „polovičný“ klik bez vystretia.
  final double reboundAngle;

  /// Povolený odklon bokov v stupňoch.
  final double hipTolerance;

  /// Koľko snímok za sebou musia byť boky mimo, aby to nebol šum.
  final int hipFramesToReport;

  _Phase _phase = _Phase.top;
  bool _started = false;
  int _count = 0;
  int _hipFrames = 0;
  double _maxSinceBottom = 0;
  final Set<FormIssue> _reportedThisRep = {};
  final Map<FormIssue, int> _issues = {};

  int get count => _count;

  /// Koľkokrát sa ktorá chyba vyskytla (každá najviac raz za klik).
  Map<FormIssue, int> get issues => Map.unmodifiable(_issues);

  /// Spracuje jednu snímku a vráti udalosti, ktoré z nej vznikli.
  List<CoachEvent> process(PoseMetrics m) {
    final events = <CoachEvent>[];
    final angle = m.elbowAngle;

    // Kým cvičenec raz nevystrie ruky, nič nepočítame (napr. ešte kľačí).
    if (!_started) {
      if (angle >= topAngle) _started = true;
      return events;
    }

    _checkHips(m.hipDeviation, events);

    switch (_phase) {
      case _Phase.top:
        if (angle < startDescentAngle) _phase = _Phase.descending;
      case _Phase.descending:
        if (angle <= bottomAngle) {
          _phase = _Phase.bottom;
          _maxSinceBottom = angle;
        } else if (angle >= topAngle) {
          // Vrátil sa hore bez toho, aby došiel dosť nízko.
          _report(FormIssue.notDeepEnough, events);
          _endRep();
        }
      case _Phase.bottom:
        if (angle >= topAngle) {
          _count++;
          events.add(RepCompleted(_count));
          _endRep();
        } else {
          if (angle > _maxSinceBottom) _maxSinceBottom = angle;
          if (_maxSinceBottom >= reboundAngle && angle <= bottomAngle) {
            // Zdvihol sa len do polovice a ide znova dole.
            _report(FormIssue.noLockout, events);
            _maxSinceBottom = angle;
          }
        }
    }
    return events;
  }

  void _checkHips(double deviation, List<CoachEvent> events) {
    if (deviation.abs() <= hipTolerance) {
      _hipFrames = 0;
      return;
    }
    _hipFrames++;
    if (_hipFrames >= hipFramesToReport) {
      _report(
        deviation > 0 ? FormIssue.hipsSagging : FormIssue.hipsPiked,
        events,
      );
    }
  }

  void _report(FormIssue issue, List<CoachEvent> events) {
    if (!_reportedThisRep.add(issue)) return;
    _issues[issue] = (_issues[issue] ?? 0) + 1;
    events.add(IssueDetected(issue));
  }

  void _endRep() {
    _phase = _Phase.top;
    _reportedThisRep.clear();
    _hipFrames = 0;
  }
}
