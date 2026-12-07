import 'dart:math' as math;

import 'pose_frame.dart';

/// Čísla, z ktorých sa počítajú kliky a kontroluje forma.
class PoseMetrics {
  /// Uhol v lakti (rameno – lakeť – zápästie) v stupňoch.
  /// ~170° = vystreté ruky hore, ~90° a menej = dole.
  final double elbowAngle;

  /// O koľko stupňov sa telo odkláňa od priamky rameno – členok v bokoch.
  /// Kladné = boky prepadnuté (pod priamkou), záporné = zadok hore.
  final double hipDeviation;

  const PoseMetrics({required this.elbowAngle, required this.hipDeviation});
}

/// Prevod bodov tela na [PoseMetrics].
class PoseAnalyzer {
  const PoseAnalyzer({this.minLikelihood = 0.5});

  /// Body s nižšou istotou sa neberú – telo nie je celé v zábere.
  final double minLikelihood;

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
    final ankle = j[Joint.ankle]!;

    return PoseMetrics(
      elbowAngle: angleAt(shoulder, elbow, wrist),
      hipDeviation: hipDeviation(shoulder, hip, ankle),
    );
  }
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

/// Odklon bokov od priamky rameno – členok: 180° mínus uhol v bokoch,
/// so znamienkom podľa toho, či sú boky pod priamkou (+) alebo nad ňou (−).
double hipDeviation(Landmark shoulder, Landmark hip, Landmark ankle) {
  final deviation = 180 - angleAt(shoulder, hip, ankle);
  // Vektorový súčin určí, na ktorej strane priamky leží bok. Os y ide dole,
  // takže „pod priamkou“ znamená väčšie y; znamienko upravíme podľa smeru
  // rameno → členok, aby nezáležalo na tom, ktorým smerom cvičenec leží.
  final cross =
      (ankle.x - shoulder.x) * (hip.y - shoulder.y) -
      (ankle.y - shoulder.y) * (hip.x - shoulder.x);
  final below = ankle.x >= shoulder.x ? cross > 0 : cross < 0;
  return below ? deviation : -deviation;
}
