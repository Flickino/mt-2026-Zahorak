import 'package:flutter_test/flutter_test.dart';
import 'package:stc/pose/pose_analyzer.dart';
import 'package:stc/pose/pose_frame.dart';

Map<Joint, Landmark> side({
  required Landmark shoulder,
  required Landmark elbow,
  required Landmark wrist,
  required Landmark hip,
  required Landmark ankle,
}) => {
  Joint.shoulder: shoulder,
  Joint.elbow: elbow,
  Joint.wrist: wrist,
  Joint.hip: hip,
  Joint.ankle: ankle,
};

void main() {
  test('uhol v pravom uhle je 90°', () {
    expect(
      angleAt(
        const Landmark(0, 0),
        const Landmark(0, 10),
        const Landmark(10, 10),
      ),
      closeTo(90, 0.001),
    );
  });

  test('boky pod priamkou rameno–členok = kladný odklon (oba smery)', () {
    // Os y ide dole: bok s väčším y je nižšie.
    const shoulder = Landmark(0, 100);
    const ankle = Landmark(200, 100);
    expect(
      hipDeviation(shoulder, const Landmark(100, 120), ankle),
      greaterThan(0),
    );
    expect(hipDeviation(shoulder, const Landmark(100, 80), ankle), lessThan(0));
    // Cvičenec leží opačným smerom – výsledok musí byť rovnaký.
    expect(
      hipDeviation(ankle, const Landmark(100, 120), shoulder),
      greaterThan(0),
    );
  });

  test('vyberie lepšie viditeľnú stranu a vyráta uhol v lakti', () {
    final right = side(
      shoulder: const Landmark(0, 0, likelihood: 0.9),
      elbow: const Landmark(0, 10, likelihood: 0.9),
      wrist: const Landmark(10, 10, likelihood: 0.9),
      hip: const Landmark(50, 0, likelihood: 0.9),
      ankle: const Landmark(100, 0, likelihood: 0.9),
    );
    final left = {
      for (final e in right.entries)
        e.key: Landmark(e.value.x, e.value.y, likelihood: 0.2),
    };
    final metrics = const PoseAnalyzer().analyze(
      PoseFrame({BodySide.left: left, BodySide.right: right}),
    );

    expect(metrics, isNotNull);
    expect(metrics!.elbowAngle, closeTo(90, 0.001));
    expect(metrics.hipDeviation, closeTo(0, 0.001));
  });

  test('telo mimo záberu → žiadne metriky', () {
    final blurry = side(
      shoulder: const Landmark(0, 0, likelihood: 0.3),
      elbow: const Landmark(0, 10, likelihood: 0.3),
      wrist: const Landmark(10, 10, likelihood: 0.3),
      hip: const Landmark(50, 0, likelihood: 0.3),
      ankle: const Landmark(100, 0, likelihood: 0.3),
    );
    expect(
      const PoseAnalyzer().analyze(PoseFrame({BodySide.left: blurry})),
      isNull,
    );
  });
}
