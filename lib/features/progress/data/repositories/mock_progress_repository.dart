import 'package:sahajpath_app/core/errors/failure.dart';
import 'package:sahajpath_app/features/progress/domain/entities/progress_entities.dart';
import 'package:sahajpath_app/features/progress/domain/repositories/progress_repository.dart';

/// Demo progress for Aarav (Class 6, CBSE), matching the approved design. Replace with an
/// API-backed repository when the learning-progress module exists.
class MockProgressRepository implements ProgressRepository {
  static const _latency = Duration(milliseconds: 250);

  static const demoOverview = ProgressOverview(
    streakDays: 7,
    goalMonth: 'November',
    goalHours: 90,
    doneHours: 54,
    dailyPaceMinutes: 160,
    onTrack: true,
    week: [
      DayStudy(label: 'M', minutes: 105),
      DayStudy(label: 'T', minutes: 140),
      DayStudy(label: 'W', minutes: 115),
      DayStudy(label: 'T', minutes: 160),
      DayStudy(label: 'F', minutes: 65),
      DayStudy(label: 'S', minutes: 175),
      DayStudy(label: 'S', minutes: 90, isToday: true),
    ],
    weekTotal: Duration(hours: 14, minutes: 10),
    totalMinutes: 54 * 60,
    averageScore: 78,
    strongConcepts: [
      ConceptHighlight(
        name: 'Fractions',
        subject: 'Maths',
        level: MasteryLevel.mastered,
      ),
      ConceptHighlight(
        name: 'Nouns and pronouns',
        subject: 'English',
        level: MasteryLevel.mastered,
      ),
      ConceptHighlight(
        name: 'Laws of reflection',
        subject: 'Science',
        level: MasteryLevel.improving,
      ),
    ],
    weakConcepts: [
      ConceptHighlight(
        name: 'Lateral inversion',
        subject: 'Science',
        level: MasteryLevel.needsSupport,
      ),
      ConceptHighlight(
        name: 'Comparing decimals',
        subject: 'Maths',
        level: MasteryLevel.practising,
      ),
    ],
    recentTests: [
      RecentTest(
        testId: 'test_reflection_quiz',
        title: 'Reflection quiz',
        subject: 'Science',
        scorePercent: 80,
        dateLabel: 'Today',
      ),
      RecentTest(
        testId: 'hw_fractions',
        title: 'Fractions homework',
        subject: 'Maths',
        scorePercent: 90,
        dateLabel: 'Yesterday',
      ),
    ],
    subjects: [
      SubjectProgress(
        id: 'maths',
        name: 'Maths',
        percent: 72,
        level: MasteryLevel.practising,
      ),
      SubjectProgress(
        id: 'science',
        name: 'Science',
        percent: 48,
        level: MasteryLevel.needsSupport,
      ),
      SubjectProgress(
        id: 'english',
        name: 'English',
        percent: 86,
        level: MasteryLevel.improving,
      ),
      SubjectProgress(
        id: 'hindi',
        name: 'Hindi',
        percent: 64,
        level: MasteryLevel.learning,
      ),
    ],
  );

  static const demoScienceConcepts = SubjectConcepts(
    subjectId: 'science',
    subjectName: 'Science',
    classLabel: 'Class 6 · CBSE',
    counts: {
      MasteryLevel.mastered: 4,
      MasteryLevel.improving: 5,
      MasteryLevel.practising: 6,
      MasteryLevel.learning: 4,
      MasteryLevel.needsSupport: 2,
      MasteryLevel.notStarted: 3,
    },
    chapters: [
      ChapterConcepts(
        title: 'Ch 4 · Light, shadows & reflection',
        concepts: [
          Concept(
            name: 'Lateral inversion',
            note: 'Missed in today’s quiz',
            level: MasteryLevel.needsSupport,
          ),
          Concept(
            name: 'Laws of reflection',
            note: 'Practised today',
            level: MasteryLevel.improving,
          ),
          Concept(
            name: 'Plane mirror images',
            note: 'Practised 2 days ago',
            level: MasteryLevel.practising,
          ),
          Concept(
            name: 'How shadows form',
            note: 'Mastered last week',
            level: MasteryLevel.mastered,
          ),
        ],
      ),
      ChapterConcepts(
        title: 'Ch 3 · Fibre to fabric',
        concepts: [
          Concept(
            name: 'Real vs virtual images',
            note: 'Missed in today’s quiz',
            level: MasteryLevel.needsSupport,
          ),
          Concept(
            name: 'Plant fibres',
            note: 'Practised yesterday',
            level: MasteryLevel.practising,
          ),
          Concept(
            name: 'Spinning and weaving',
            note: 'Not started yet',
            level: MasteryLevel.notStarted,
          ),
        ],
      ),
    ],
  );

  static const demoTodayPlan = TodayPlan(
    dateLabel: 'Monday, 23 November',
    completed: 4,
    total: 6,
    percent: 62,
    minutesLeft: 45,
    goalHours: 90,
    studiedToday: Duration(hours: 1, minutes: 52),
    breakTip:
        'Break after this lesson — you’ll have studied 40 min. Stretch for 5!',
    items: [
      PlanItem(
        id: 'p1',
        title: 'What is light?',
        kind: PlanItemKind.video,
        detail: 'Video · 7 min · done',
        state: PlanItemState.done,
        targetId: 'lesson_what_is_light',
      ),
      PlanItem(
        id: 'p2',
        title: 'Fractions practice',
        kind: PlanItemKind.practice,
        detail: 'Practice · 8/10 · done',
        state: PlanItemState.done,
        targetId: 'hw_fractions',
      ),
      PlanItem(
        id: 'p3',
        title: 'Laws of reflection',
        kind: PlanItemKind.video,
        detail: 'Video · 7 min left',
        state: PlanItemState.current,
        targetId: 'lesson_laws_of_reflection',
      ),
      PlanItem(
        id: 'p4',
        title: 'Reflection quiz',
        kind: PlanItemKind.homework,
        detail: 'Homework · due 7 PM',
        state: PlanItemState.upcoming,
        durationLabel: '10 min',
        targetId: 'test_reflection_quiz',
      ),
      PlanItem(
        id: 'p5',
        title: 'Revise: Shadows',
        kind: PlanItemKind.revision,
        detail: 'Revision · 10 min',
        state: PlanItemState.upcoming,
        durationLabel: '10 min',
        targetId: 'lesson_shadows',
      ),
    ],
  );

  @override
  Future<ProgressOverview> overview() async {
    await Future<void>.delayed(_latency);
    return demoOverview;
  }

  @override
  Future<SubjectConcepts> concepts(String subjectId) async {
    await Future<void>.delayed(_latency);
    final subject = demoOverview.subjects.where((s) => s.id == subjectId);
    if (subject.isEmpty) {
      throw const Failure(code: 'NOT_FOUND', message: 'Subject not found.');
    }
    if (subjectId == demoScienceConcepts.subjectId) return demoScienceConcepts;
    return SubjectConcepts(
      subjectId: subjectId,
      subjectName: subject.first.name,
      classLabel: demoScienceConcepts.classLabel,
      counts: demoScienceConcepts.counts,
      chapters: demoScienceConcepts.chapters,
    );
  }

  @override
  Future<TodayPlan> todayPlan() async {
    await Future<void>.delayed(_latency);
    return demoTodayPlan;
  }
}
