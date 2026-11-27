import 'package:sahajpath_app/core/constants/app_assets.dart';
import 'package:sahajpath_app/features/lesson/domain/entities/doubt.dart';
import 'package:sahajpath_app/features/lesson/domain/entities/lesson.dart';
import 'package:sahajpath_app/features/lesson/domain/repositories/lesson_repositories.dart';

/// Demo lesson content from the approved design (Science · Ch 4 · Laws of reflection).
abstract final class DemoLessons {
  static const reflectionId = 'laws-of-reflection';
  static const planeMirrorsId = 'plane-mirrors';
  static const practiceTestId = 'reflection-quiz';

  static const planeMirrors = UpNextLesson(
    id: planeMirrorsId,
    title: 'Plane mirrors',
    duration: Duration(minutes: 9),
    posterImage: AppAssets.lessonReflection,
  );

  static Lesson reflection(String id) => Lesson(
    id: id,
    subjectName: 'Science',
    chapterNumber: 4,
    chapterTitle: 'Light, shadows & reflection',
    lessonNumber: 3,
    lessonCount: 6,
    title: 'Laws of reflection',
    teacherName: 'Ms. Priya Sharma',
    duration: const Duration(minutes: 11, seconds: 30),
    conceptStage: ConceptStage.learning,
    posterImage: AppAssets.lessonReflection,
    transcript: const [
      TranscriptLine(
        at: Duration(minutes: 3, seconds: 58),
        text: 'When light hits a smooth, shiny surface, it bounces back.',
      ),
      TranscriptLine(
        at: Duration(minutes: 4, seconds: 12),
        text: 'The angle of incidence equals the angle of reflection.',
      ),
      TranscriptLine(
        at: Duration(minutes: 4, seconds: 31),
        text: 'Both angles are measured from the normal.',
      ),
      TranscriptLine(
        at: Duration(minutes: 4, seconds: 50),
        text: 'Let’s try it with a torch and a mirror.',
      ),
    ],
    quickChecks: const [
      QuickCheck(
        id: 'qc-1',
        at: Duration(minutes: 7, seconds: 10),
        question: 'A ray hits a mirror at 30° to the normal. What is the angle of reflection?',
        options: ['60°', '30°', '90°', '0°'],
        correctIndex: 1,
        rewatchFrom: Duration(minutes: 4, seconds: 12),
      ),
      QuickCheck(
        id: 'qc-2',
        at: Duration(minutes: 10, seconds: 40),
        question: 'From which line are both angles measured?',
        options: ['The mirror', 'The normal', 'The floor', 'The light ray'],
        correctIndex: 1,
        rewatchFrom: Duration(minutes: 4, seconds: 31),
      ),
    ],
    notes: const [
      'Angle of incidence (i) = angle of reflection (r).',
      'Both angles are measured from the normal — the line at 90° to the mirror.',
      'The incident ray, the reflected ray and the normal lie in the same plane.',
    ],
    upNext: const [planeMirrors],
    commonDoubts: const [
      'What is the normal?',
      'Show it again',
      'Explain in Hindi',
    ],
  );
}

/// In-memory [LessonRepository] for demo mode.
///
/// Any lesson id other than [DemoLessons.planeMirrorsId] returns the "Laws of reflection"
/// demo lesson under that id, so links from other screens always open a playable lesson.
class MockLessonRepository implements LessonRepository {
  MockLessonRepository({this.latency = const Duration(milliseconds: 250)});

  final Duration latency;

  @override
  Future<Lesson> getLesson(String lessonId) async {
    await Future<void>.delayed(latency);
    final lesson = DemoLessons.reflection(lessonId);
    if (lessonId != DemoLessons.planeMirrorsId) return lesson;
    return Lesson(
      id: lessonId,
      subjectName: lesson.subjectName,
      chapterNumber: lesson.chapterNumber,
      chapterTitle: lesson.chapterTitle,
      lessonNumber: 4,
      lessonCount: lesson.lessonCount,
      title: DemoLessons.planeMirrors.title,
      teacherName: lesson.teacherName,
      duration: DemoLessons.planeMirrors.duration,
      conceptStage: ConceptStage.notStarted,
      posterImage: lesson.posterImage,
      transcript: const [
        TranscriptLine(
          at: Duration(seconds: 5),
          text: 'A plane mirror is a flat, shiny surface.',
        ),
        TranscriptLine(
          at: Duration(seconds: 40),
          text: 'Your image is as far behind the mirror as you are in front of it.',
        ),
      ],
      quickChecks: const [],
      commonDoubts: lesson.commonDoubts,
    );
  }

  /// 39 minutes studied (break reminder after one more minute of play) and one minute of live
  /// voice left, so both the break reminder and the daily limit can be demoed.
  @override
  Future<StudyLimits> getStudyLimits() async {
    await Future<void>.delayed(latency);
    return const StudyLimits(
      studiedToday: Duration(minutes: 39),
      breakEvery: Duration(minutes: 40),
      breakLength: Duration(minutes: 5),
      snooze: Duration(minutes: 5),
      liveVoiceRemaining: Duration(minutes: 1),
      liveVoiceDaily: Duration(minutes: 30),
      liveVoiceResetsAt: '6:00 AM',
    );
  }

  @override
  Future<LessonSummary> getSummary(String lessonId) async {
    await Future<void>.delayed(latency);
    return LessonSummary(
      lessonId: lessonId,
      subjectName: 'Science',
      chapterNumber: 4,
      lessonTitle: 'Laws of reflection',
      lessonNumber: 3,
      lessonCount: 6,
      minutesWatched: 12,
      doubtsAsked: 1,
      checksRight: 2,
      checksTotal: 2,
      conceptName: 'Laws of reflection',
      conceptFrom: ConceptStage.learning,
      conceptTo: ConceptStage.practising,
      practiceTestId: DemoLessons.practiceTestId,
      practiceQuestionCount: 5,
      upNext: DemoLessons.planeMirrors,
    );
  }
}

/// In-memory [DoubtRepository] returning the designed explanation. A stand-in for the backend
/// tutor (which does the safety filtering, grounding and citation); demo text only.
class MockDoubtRepository implements DoubtRepository {
  MockDoubtRepository({this.latency = const Duration(milliseconds: 600)});

  final Duration latency;

  @override
  Future<TutorExplanation> ask(DoubtQuestion question) async {
    await Future<void>.delayed(latency);
    final voiceUsed = question.mode == DoubtInputMode.voice
        ? const Duration(minutes: 1)
        : Duration.zero;
    if (question.rephrase) {
      return TutorExplanation(
        board: const [
          BoardLine([
            BoardSpan('Think of a '),
            BoardSpan('ball', highlight: true),
            BoardSpan(' and a wall'),
          ], large: true),
          BoardLine([BoardSpan('1. Throw it at the wall at a slant.')]),
          BoardLine([
            BoardSpan('2. It bounces off at the '),
            BoardSpan('same slant', highlight: true),
            BoardSpan('!'),
          ]),
        ],
        diagram: BoardDiagram.reflection,
        citation: const Citation('From your textbook · Ch 4, page 58'),
        voiceUsed: voiceUsed,
      );
    }
    return TutorExplanation(
      board: const [
        BoardLine([
          BoardSpan('Why is '),
          BoardSpan('∠i = ∠r', highlight: true),
          BoardSpan(' ?'),
        ], large: true),
        BoardLine([BoardSpan('1. Light bounces back — like a ball.')]),
        BoardLine([
          BoardSpan('2. Both measured from the '),
          BoardSpan('normal', highlight: true),
          BoardSpan('!'),
        ]),
      ],
      diagram: BoardDiagram.reflection,
      citation: const Citation('From your textbook · Ch 4, page 58'),
      voiceUsed: voiceUsed,
    );
  }
}
