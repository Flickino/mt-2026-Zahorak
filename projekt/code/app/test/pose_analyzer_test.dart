import 'package:flutter_test/flutter_test.dart';
import 'package:stc/pose/pose_analyzer.dart';
import 'package:stc/pose/pose_frame.dart';

/// Body jednej strany tela; koleno je, ak nie je zadané, v polovici medzi
/// bokom a členkom (vystreté nohy).
Map<Joint, Landmark> side({
  required Landmark shoulder,
  required Landmark elbow,
  required Landmark wrist,
  required Landmark hip,
  required Landmark ankle,
  Landmark? knee,
}) => {
  Joint.shoulder: shoulder,
  Joint.elbow: elbow,
  Joint.wrist: wrist,
  Joint.hip: hip,
  Joint.knee:
      knee ??
      Landmark(
        (hip.x + ankle.x) / 2,
        (hip.y + ankle.y) / 2,
        likelihood: (hip.likelihood + ankle.likelihood) / 2,
      ),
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

  test('boky k zemi = kladný odklon, nezávisle od otočenia obrazu', () {
    // Cvičenec leží vodorovne, zem je dole (väčšie y).
    const shoulder = Landmark(0, 100);
    const ankle = Landmark(200, 100);
    const wrist = Landmark(0, 160);
    expect(
      hipDeviation(shoulder, const Landmark(100, 120), ankle, floor: wrist),
      greaterThan(0),
    );
    expect(
      hipDeviation(shoulder, const Landmark(100, 80), ankle, floor: wrist),
      lessThan(0),
    );

    // Ten istý cvičenec na obraze otočenom o 90° (telefón na výšku): zem je
    // vľavo – výsledok sa nesmie zmeniť.
    Landmark rot(Landmark p) => Landmark(-p.y, p.x);
    expect(
      hipDeviation(
        rot(shoulder),
        rot(const Landmark(100, 120)),
        rot(ankle),
        floor: rot(wrist),
      ),
      greaterThan(0),
    );
    // Zrkadlový obraz (predná kamera).
    Landmark mirror(Landmark p) => Landmark(-p.x, p.y);
    expect(
      hipDeviation(
        mirror(shoulder),
        mirror(const Landmark(100, 80)),
        mirror(ankle),
        floor: mirror(wrist),
      ),
      lessThan(0),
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

  test('stojaci človek nie je v polohe kliku', () {
    Map<Joint, Landmark> body(Landmark ankle) => side(
      shoulder: const Landmark(100, 100),
      elbow: const Landmark(100, 150),
      wrist: const Landmark(100, 200),
      hip: Landmark((100 + ankle.x) / 2, (100 + ankle.y) / 2),
      ankle: ankle,
    );
    const analyzer = PoseAnalyzer();
    // Stojí: členky pod ramenami.
    expect(
      analyzer
          .analyze(PoseFrame({BodySide.left: body(const Landmark(110, 400))}))!
          .inPushUpPosition,
      isFalse,
    );
    // Leží: členky vedľa ramien, mierne nižšie.
    expect(
      analyzer
          .analyze(PoseFrame({BodySide.left: body(const Landmark(400, 160))}))!
          .inPushUpPosition,
      isTrue,
    );
  });

  test(
    'na kolenách (pokrčené nohy) to nie je klik, aj keď je trup predklonený',
    () {
      final kneeling = side(
        shoulder: const Landmark(100, 100),
        elbow: const Landmark(100, 150),
        wrist: const Landmark(100, 200),
        hip: const Landmark(260, 110),
        knee: const Landmark(300, 200),
        ankle: const Landmark(400, 200),
      );
      final metrics = const PoseAnalyzer().analyze(
        PoseFrame({BodySide.left: kneeling}),
      )!;
      expect(metrics.kneeAngle, lessThan(150));
      expect(metrics.inPushUpPosition, isFalse);
    },
  );
}
