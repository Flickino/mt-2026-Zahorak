import 'dart:math' as math;

import 'pose_frame.dart';

/// Prečo poloha nie je klik.
enum PositionProblem {
  /// Telo nie je vodorovne – stojí alebo sedí.
  notHorizontal,

  /// Nohy sú pokrčené – kľačí, alebo detektor nevidí nohy (mimo záberu).
  kneesBent,
}

/// Čísla, z ktorých sa počítajú kliky a kontroluje forma.
class PoseMetrics {
  /// Uhol v lakti (rameno – lakeť – zápästie) v stupňoch.
  /// ~170° = vystreté ruky hore, ~90° a menej = dole.
  final double elbowAngle;

  /// O koľko stupňov sa telo odkláňa od priamky rameno – členok v bokoch.
  /// Kladné = boky prepadnuté (pod priamkou), záporné = zadok hore.
  final double hipDeviation;

  /// `null` = cvičenec je v polohe kliku. Inak dôvod, prečo nie – vtedy sa
  /// nič nepočíta ani nehlási.
  final PositionProblem? positionProblem;

  bool get inPushUpPosition => positionProblem == null;

  /// Uhol v kolene (bok – koleno – členok). Pri kliku sú nohy vystreté.
  final double? kneeAngle;

  const PoseMetrics({
    required this.elbowAngle,
    required this.hipDeviation,
    this.positionProblem,
    this.kneeAngle,
  });
}

/// Prevod bodov tela na [PoseMetrics].
class PoseAnalyzer {
  const PoseAnalyzer({
    this.minLikelihood = 0.5,
    this.maxBodyTilt = 45,
    this.minKneeAngle = 135,
  });

  /// Body s nižšou istotou sa neberú – telo nie je celé v zábere.
  final double minLikelihood;

  /// Najväčší sklon priamky rameno – členok od vodorovnej roviny (°), pri
  /// ktorom ešte ide o klik. Snímka je otočená podľa natočenia telefónu,
  /// takže os y v obraze zodpovedá smeru „dole“.
  final double maxBodyTilt;

  /// Najmenší uhol v kolene, pri ktorom sú nohy „vystreté“. Na kolenách je
  /// 70–110° – bez tejto kontroly by sa počítal aj pohyb rúk v kľaku.
  /// Rezerva pod 180° je pre nepresnosť detektora pri nohách na kraji záberu.
  final double minKneeAngle;

  /// Vráti `null`, ak telo nie je dostatočne vidieť.
  PoseMetrics? analyze(PoseFrame frame) {
    final side = frame.bestSide;
    if (side == null) return null;
    final j = frame.landmarks[side]!;
    if (j.values.any((l) => l.likelihood < minLikelihood)) return null;

    final shoulder = j[Joint.shoulder]!;
    final elbow = j[Joint.elbow]!;
    final wrist = j[Joint.wrist]!;
    final hip = j[Joint.hip]!;
    final knee = j[Joint.knee]!;
    final ankle = j[Joint.ankle]!;

    final kneeAngle = angleAt(hip, knee, ankle);
    return PoseMetrics(
      elbowAngle: angleAt(shoulder, elbow, wrist),
      hipDeviation: hipDeviation(shoulder, hip, ankle, floor: wrist),
      positionProblem: bodyTilt(shoulder, ankle) > maxBodyTilt
          ? PositionProblem.notHorizontal
          : kneeAngle < minKneeAngle
          ? PositionProblem.kneesBent
          : null,
      kneeAngle: kneeAngle,
    );
  }
}

/// Sklon priamky rameno – členok od vodorovnej roviny v obraze (0–90°).
double bodyTilt(Landmark shoulder, Landmark ankle) {
  final dx = (ankle.x - shoulder.x).abs();
  final dy = (ankle.y - shoulder.y).abs();
  return math.atan2(dy, dx) * 180 / math.pi;
}

/// Uhol ABC vo vrchole [b] v stupňoch (0–180).
double angleAt(Landmark a, Landmark b, Landmark c) {
  final abx = a.x - b.x, aby = a.y - b.y;
  final cbx = c.x - b.x, cby = c.y - b.y;
  final dot = abx * cbx + aby * cby;
  final lengths =
      math.sqrt(abx * abx + aby * aby) * math.sqrt(cbx * cbx + cby * cby);
  if (lengths == 0) return 0;
  final cos = (dot / lengths).clamp(-1.0, 1.0);
  return math.acos(cos) * 180 / math.pi;
}

/// Odklon bokov od priamky rameno – členok: 180° mínus uhol v bokoch.
///
/// Znamienko: **+** keď sú boky na tej istej strane priamky ako [floor]
/// (zápästie na zemi) – teda prepadnuté k zemi; **−** keď sú na opačnej
/// strane (zadok hore). Vďaka referencii na zem nezáleží na tom, ako je
/// telefón otočený ani či je obraz z prednej kamery zrkadlený.
double hipDeviation(
  Landmark shoulder,
  Landmark hip,
  Landmark ankle, {
  required Landmark floor,
}) {
  final deviation = 180 - angleAt(shoulder, hip, ankle);
  double side(Landmark p) =>
      (ankle.x - shoulder.x) * (p.y - shoulder.y) -
      (ankle.y - shoulder.y) * (p.x - shoulder.x);
  final towardsFloor = side(hip) * side(floor) > 0;
  return towardsFloor ? deviation : -deviation;
}
