import 'package:flutter_test/flutter_test.dart';
import 'package:stc/models/form_issue.dart';
import 'package:stc/pose/pose_analyzer.dart';
import 'package:stc/pose/rep_counter.dart';

/// Postupnosť uhlov v lakti → snímky s rovným telom (alebo s [hip]).
List<PoseMetrics> frames(List<double> angles, {double hip = 0}) => [
  for (final a in angles) PoseMetrics(elbowAngle: a, hipDeviation: hip),
];

/// Jeden pekný klik: hore → dole → hore.
final goodRep = <double>[170, 150, 130, 110, 90, 80, 90, 110, 130, 150, 170];

List<CoachEvent> run(RepCounter counter, List<PoseMetrics> metrics) => [
  for (final m in metrics) ...counter.process(m),
];

void main() {
  test('tri správne kliky sa započítajú', () {
    final counter = RepCounter();
    final events = run(counter, frames([...goodRep, ...goodRep, ...goodRep]));

    expect(counter.count, 3);
    expect(events.whereType<RepCompleted>().map((e) => e.count), [1, 2, 3]);
    expect(counter.issues, isEmpty);
  });

  test('šum okolo prahu nezapočíta klik dvakrát', () {
    final counter = RepCounter();
    run(
      counter,
      frames([170, 120, 90, 94, 89, 96, 92, 130, 160, 152, 158, 170]),
    );
    expect(counter.count, 1);
  });

  test('plytký klik sa nezapočíta a ohlási „Málo dole“', () {
    final counter = RepCounter();
    final events = run(counter, frames([170, 150, 130, 115, 130, 150, 170]));

    expect(counter.count, 0);
    expect(events.whereType<IssueDetected>().map((e) => e.issue), [
      FormIssue.notDeepEnough,
    ]);
  });

  test('prepadnuté boky sa ohlásia raz za klik, klik sa započíta', () {
    final counter = RepCounter();
    final events = run(counter, frames(goodRep, hip: 30));

    expect(counter.count, 1);
    expect(events.whereType<IssueDetected>().map((e) => e.issue), [
      FormIssue.hipsSagging,
    ]);
    expect(counter.issues[FormIssue.hipsSagging], 1);
  });

  test('zadok hore = záporný odklon', () {
    final counter = RepCounter();
    run(counter, frames(goodRep, hip: -30));
    expect(counter.issues.keys, [FormIssue.hipsPiked]);
  });

  test('polovičné zdvihnutie bez vystretia rúk', () {
    final counter = RepCounter();
    final events = run(
      counter,
      frames([170, 130, 90, 110, 135, 110, 90, 130, 170]),
    );

    expect(counter.count, 1);
    expect(events.whereType<IssueDetected>().map((e) => e.issue), [
      FormIssue.noLockout,
    ]);
  });

  test('kým cvičenec nevystrie ruky, nepočíta sa', () {
    final counter = RepCounter();
    run(counter, frames([90, 80, 90, 100]));
    expect(counter.count, 0);
    expect(counter.issues, isEmpty);
  });
}
