import 'package:flutter_test/flutter_test.dart';
import 'package:stc/models/form_issue.dart';
import 'package:stc/pose/pose_analyzer.dart';
import 'package:stc/services/voice_coach.dart';
import 'package:stc/state/workout_session.dart';

/// Tréner bez reproduktora – zapisuje, čo by povedal.
class FakeCoach extends VoiceCoach {
  FakeCoach() : super(tts: null);

  final said = <String>[];

  @override
  Future<void> sayCount(int count) async => said.add('$count');

  @override
  Future<void> sayIssue(FormIssue issue, {DateTime? now}) async =>
      said.add(issue.cue);

  @override
  Future<void> say(String text) async => said.add(text);

  @override
  Future<void> stop() async {}
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  void feed(WorkoutSession s, List<PoseMetrics> frames) =>
      frames.forEach(s.addFrame);

  test('simulovaný klik prejde počítadlom a tréner ho povie', () {
    final coach = FakeCoach();
    final session = WorkoutSession(targetReps: 3, coach: coach);

    feed(session, simulatedRep());
    feed(session, simulatedRep(issue: FormIssue.hipsSagging));

    expect(session.count, 2);
    expect(session.issues, {FormIssue.hipsSagging: 1});
    expect(coach.said, ['1', FormIssue.hipsSagging.cue, '2']);
    session.dispose();
  });

  test('po dosiahnutí cieľa sa tréning ukončí a ďalšie snímky ignoruje', () {
    final coach = FakeCoach();
    final session = WorkoutSession(targetReps: 1, coach: coach);

    feed(session, simulatedRep());
    feed(session, simulatedRep());

    expect(session.isFinished, isTrue);
    expect(session.count, 1);
    expect(coach.said.last, contains('Hotovo'));

    final workout = session.finish();
    expect(workout.completedReps, 1);
    expect(workout.goalReached, isTrue);
    session.dispose();
  });

  test('simulácie chýb vyvolajú správne upozornenia', () {
    for (final issue in FormIssue.values) {
      final session = WorkoutSession(targetReps: 10, coach: FakeCoach());
      feed(session, simulatedRep(issue: issue));
      expect(session.issues.keys, [issue], reason: issue.name);
      session.dispose();
    }
  });

  test('upozornenie ostane po chybnom kliku, zmizne po správnom', () {
    final session = WorkoutSession(targetReps: 10, coach: FakeCoach());

    feed(session, simulatedRep(issue: FormIssue.hipsSagging));
    expect(session.count, 1);
    expect(session.lastIssue, FormIssue.hipsSagging);

    feed(session, simulatedRep());
    expect(session.count, 2);
    expect(session.lastIssue, isNull);
    session.dispose();
  });

  test('keď kamera dlhšie nevidí telo, tréner to raz povie', () {
    final coach = FakeCoach();
    final session = WorkoutSession(targetReps: 10, coach: coach);

    for (var i = 0; i < WorkoutSession.missingFramesLimit * 3; i++) {
      session.addMissingFrame();
    }
    expect(session.bodyVisible, isFalse);
    expect(coach.said.where((t) => t.startsWith('Nevidím')), hasLength(1));

    session.addFrame(const PoseMetrics(elbowAngle: 170, hipDeviation: 0));
    expect(session.bodyVisible, isTrue);
    session.dispose();
  });

  test('mimo polohy kliku sa nič nepočíta ani nehlási', () {
    final coach = FakeCoach();
    final session = WorkoutSession(targetReps: 10, coach: coach);
    final standing = [
      for (final m in simulatedRep(issue: FormIssue.hipsSagging))
        PoseMetrics(
          elbowAngle: m.elbowAngle,
          hipDeviation: m.hipDeviation,
          positionProblem: PositionProblem.notHorizontal,
        ),
    ];

    feed(session, standing);

    expect(session.count, 0);
    expect(session.issues, isEmpty);
    expect(session.inPosition, isFalse);
    expect(coach.said, ['Zaujmi polohu kliku.']);
    session.dispose();
  });
}
