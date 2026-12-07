/// Bod tela z detektora postoja. Súradnice sú v pixeloch obrázka
/// (os y smeruje **dole**), [likelihood] je istota detektora 0–1.
class Landmark {
  final double x;
  final double y;
  final double likelihood;

  const Landmark(this.x, this.y, {this.likelihood = 1});
}

/// Kĺby, ktoré potrebujeme na kliky – pre jednu stranu tela.
enum Joint { shoulder, elbow, wrist, hip, knee, ankle }

enum BodySide { left, right }

/// Jedna snímka z kamery prevedená na body tela.
///
/// Nezávisí od Google ML Kit – adaptér v ďalšej verzii prevedie jeho
/// `Pose` na tento typ. Vďaka tomu sa dá celá logika testovať bez kamery.
class PoseFrame {
  final Map<BodySide, Map<Joint, Landmark>> landmarks;

  const PoseFrame(this.landmarks);

  /// Strana tela, ktorú kamera vidí lepšie (telefón stojí bokom od cvičenca,
  /// vzdialenejšia strana je zakrytá a detektor si ju „domýšľa“).
  BodySide? get bestSide {
    BodySide? best;
    var bestScore = -1.0;
    for (final side in BodySide.values) {
      final joints = landmarks[side];
      if (joints == null || joints.length < Joint.values.length) continue;
      final score = joints.values
          .map((l) => l.likelihood)
          .reduce((a, b) => a + b);
      if (score > bestScore) {
        bestScore = score;
        best = side;
      }
    }
    return best;
  }
}
