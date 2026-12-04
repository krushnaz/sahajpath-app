import 'package:sahajpath_app/core/errors/failure.dart';
import 'package:sahajpath_app/features/practice/domain/entities/practice_entities.dart';
import 'package:sahajpath_app/features/practice/domain/entities/test_entities.dart';
import 'package:sahajpath_app/features/practice/domain/repositories/practice_repositories.dart';
import 'package:sahajpath_app/features/progress/domain/entities/progress_entities.dart';

/// Demo ids shared with Home and Today's plan.
abstract final class DemoTests {
  static const reflectionQuiz = 'test_reflection_quiz';
  static const weakDecimals = 'test_weak_decimals';
  static const chapter4 = 'test_ch4';
  static const fractionsHomework = 'hw_fractions';
}

/// Demo practice list for Aarav. Set [caughtUp] to show the "All caught up" state.
class MockPracticeRepository implements PracticeRepository {
  MockPracticeRepository({this.caughtUp = false});

  final bool caughtUp;

  static const _latency = Duration(milliseconds: 250);

  static const _chapter4Test = PracticeTask(
    id: DemoTests.chapter4,
    title: 'Chapter 4 test',
    kind: PracticeKind.test,
    state: PracticeState.scheduled,
    detail: 'Science · 15 questions · 25 min',
    footnote: 'Opens Friday, 5 PM',
    badge: 'Fri',
  );

  static const demo = PracticeOverview(
    dueCount: 1,
    upcomingCount: 2,
    doneThisWeek: 5,
    dueToday: [
      PracticeTask(
        id: DemoTests.reflectionQuiz,
        title: 'Reflection quiz',
        kind: PracticeKind.quiz,
        state: PracticeState.notStarted,
        detail: 'Science · 10 questions · 15 min',
        footnote: 'Not started',
        badge: 'Due 7 PM',
      ),
    ],
    weakSpot: WeakSpotPractice(
      testId: DemoTests.weakDecimals,
      description: '5 questions on Decimals, picked for you',
    ),
    upcoming: [
      _chapter4Test,
      PracticeTask(
        id: DemoTests.fractionsHomework,
        title: 'Fractions homework',
        kind: PracticeKind.homework,
        state: PracticeState.checked,
        detail: 'Maths · 8 questions',
        footnote: 'Checked by your tutor',
        badge: '8 / 10',
      ),
      PracticeTask(
        id: 'hw_hindi_reading',
        title: 'Hindi reading',
        kind: PracticeKind.homework,
        state: PracticeState.scheduled,
        detail: 'Hindi · 6 questions · 15 min',
        footnote: 'Opens Saturday, 10 AM',
        badge: 'Sat',
      ),
    ],
  );

  static const demoCaughtUp = PracticeOverview(
    dueCount: 0,
    upcomingCount: 1,
    doneThisWeek: 6,
    dueToday: [],
    upcoming: [_chapter4Test],
    weakSpot: WeakSpotPractice(
      testId: DemoTests.weakDecimals,
      description: '5 questions on Decimals, picked for you',
    ),
  );

  @override
  Future<PracticeOverview> overview() async {
    await Future<void>.delayed(_latency);
    return caughtUp ? demoCaughtUp : demo;
  }
}

/// Demo test service. Returns the designed result for any submission; real marking is done by
/// the backend against the approved textbook and is never computed on the device.
class MockTestRepository implements TestRepository {
  MockTestRepository({this.markingStep = const Duration(milliseconds: 900)});

  /// Delay between marking progress events.
  final Duration markingStep;

  static const _latency = Duration(milliseconds: 250);

  @override
  bool get liveMarking => true;

  static const _questions = [
    TestQuestion(
      id: 'q1',
      number: 1,
      type: QuestionType.mcq,
      marks: 1,
      prompt: 'Light travels in a straight line. What is this called?',
      options: [
        'Rectilinear propagation',
        'Reflection',
        'Refraction',
        'Dispersion',
      ],
    ),
    TestQuestion(
      id: 'q2',
      number: 2,
      type: QuestionType.mcq,
      marks: 1,
      prompt: 'A ray hits a mirror at 30° to the normal. What is the angle of reflection?',
      options: ['60°', '30°', '90°', '0°'],
    ),
    TestQuestion(
      id: 'q3',
      number: 3,
      type: QuestionType.mcq,
      marks: 1,
      prompt: 'Which image can be caught on a screen?',
      options: [
        'A real image',
        'A virtual image',
        'The image in a plane mirror',
        'None of these',
      ],
    ),
    TestQuestion(
      id: 'q4',
      number: 4,
      type: QuestionType.mcq,
      marks: 1,
      prompt: 'Which of these is true for the image in a plane mirror?',
      options: [
        'It is upside down',
        'It is laterally inverted',
        'It is smaller than the object',
        'It can be caught on a screen',
      ],
    ),
    TestQuestion(
      id: 'q5',
      number: 5,
      type: QuestionType.mcq,
      marks: 1,
      prompt: 'Both angles of incidence and reflection are measured from the…',
      options: ['Mirror surface', 'Normal', 'Incident ray', 'Object'],
    ),
    TestQuestion(
      id: 'q6',
      number: 6,
      type: QuestionType.mcq,
      marks: 1,
      prompt: 'A shadow forms when light is blocked by an…',
      options: [
        'Opaque object',
        'Transparent object',
        'Mirror',
        'Luminous object',
      ],
    ),
    TestQuestion(
      id: 'q7',
      number: 7,
      type: QuestionType.mcq,
      marks: 1,
      prompt: 'Which of these is a luminous object?',
      options: ['The Moon', 'A mirror', 'The Sun', 'A book'],
    ),
    TestQuestion(
      id: 'q8',
      number: 8,
      type: QuestionType.mcq,
      marks: 1,
      prompt: 'The word AMBULANCE is written in reverse on ambulances so that…',
      options: [
        'It looks stylish',
        'Drivers ahead read it in their mirrors',
        'It glows at night',
        'It is easier to paint',
      ],
    ),
    TestQuestion(
      id: 'q9',
      number: 9,
      type: QuestionType.shortAnswer,
      marks: 3,
      prompt: 'Why can you see your own image in a plane mirror? Answer in 2–3 lines.',
      targetWords: (min: 40, max: 60),
    ),
    TestQuestion(
      id: 'q10',
      number: 10,
      type: QuestionType.shortAnswer,
      marks: 3,
      prompt: 'How is a shadow different from an image? Answer in 2–3 lines.',
      targetWords: (min: 40, max: 60),
    ),
  ];

  static const reflectionQuiz = TestPaper(
    id: DemoTests.reflectionQuiz,
    title: 'Reflection quiz',
    description:
        '10 questions from Chapter 4. Written answers are checked instantly.',
    timeLimit: Duration(minutes: 15),
    dueLabel: 'Due today, 7:00 PM',
    questions: _questions,
  );

  static const _titles = {
    DemoTests.reflectionQuiz: 'Reflection quiz',
    DemoTests.weakDecimals: 'Weak-spot practice',
    DemoTests.chapter4: 'Chapter 4 test',
    DemoTests.fractionsHomework: 'Fractions homework',
    'hw_hindi_reading': 'Hindi reading',
  };

  static const demoResult = TestResult(
    testId: DemoTests.reflectionQuiz,
    title: 'Reflection quiz',
    percent: 82,
    mcqScore: 7,
    mcqTotal: 8,
    writtenScore: 4.5,
    writtenTotal: 6,
    timeTaken: Duration(minutes: 11, seconds: 20),
    firstQuestionId: 'q1',
    workOn: [
      WorkOnItem(
        questionId: 'q3',
        questionNumber: 3,
        concept: 'Real vs virtual images',
        level: MasteryLevel.needsSupport,
      ),
      WorkOnItem(
        questionId: 'q9',
        questionNumber: 9,
        concept: 'Lateral inversion',
        level: MasteryLevel.practising,
      ),
    ],
  );

  static const demoReviewQ9 = AnswerReview(
    testId: DemoTests.reflectionQuiz,
    questionId: 'q9',
    number: 9,
    totalQuestions: 10,
    type: QuestionType.shortAnswer,
    prompt: 'Why can you see your own image in a plane mirror?',
    answer: 'Light from me hits the mirror and bounces back into my eyes. The image is the same size as me.',
    creditedPhrase: 'bounces back into my eyes',
    score: 1.5,
    maxScore: 3,
    points: [
      MarkingPoint(
        text: 'Light from you reflects off the mirror into your eyes',
        outcome: MarkOutcome.awarded,
        marks: 1,
      ),
      MarkingPoint(
        text: 'Image is the same size — but didn’t say it’s behind the mirror',
        outcome: MarkOutcome.partial,
        marks: 0.5,
      ),
      MarkingPoint(
        text: 'Image is laterally inverted (left and right swap)',
        outcome: MarkOutcome.missed,
        marks: 0,
      ),
    ],
    modelAnswer:
        'Light from your body falls on the mirror and is reflected into your eyes, so you see an image. '
        'The image is the same size as you, appears as far behind the mirror as you are in front, '
        'and is laterally inverted — left and right are swapped.',
    citation: 'Ch 4, page 61',
  );

  String _titleFor(String testId) {
    final title = _titles[testId];
    if (title == null) {
      throw const Failure(
        code: 'NOT_FOUND',
        message: 'This test was not found.',
      );
    }
    return title;
  }

  @override
  Future<TestPaper> paper(String testId) async {
    await Future<void>.delayed(_latency);
    final title = _titleFor(testId);
    if (testId == DemoTests.reflectionQuiz) return reflectionQuiz;
    return TestPaper(
      id: testId,
      title: title,
      description: reflectionQuiz.description,
      timeLimit: reflectionQuiz.timeLimit,
      dueLabel: reflectionQuiz.dueLabel,
      questions: _questions,
    );
  }

  /// Demo data has no server timer: the attempt counts down locally.
  @override
  Future<TestTimer?> startTimer(String testId) async => null;

  @override
  Future<void> submit(TestSubmission submission) async {
    _titleFor(submission.testId);
    await Future<void>.delayed(_latency);
  }

  @override
  Stream<MarkingProgress> marking(String testId) async* {
    const base = MarkingProgress(
      mcqMarked: 0,
      mcqTotal: 8,
      writtenRead: 0,
      writtenTotal: 2,
      textbookMatched: false,
      chapterLabel: 'Ch 4',
      done: false,
    );
    const steps = [
      base,
      MarkingProgress(
        mcqMarked: 8,
        mcqTotal: 8,
        writtenRead: 0,
        writtenTotal: 2,
        textbookMatched: false,
        chapterLabel: 'Ch 4',
        done: false,
      ),
      MarkingProgress(
        mcqMarked: 8,
        mcqTotal: 8,
        writtenRead: 1,
        writtenTotal: 2,
        textbookMatched: false,
        chapterLabel: 'Ch 4',
        done: false,
      ),
      MarkingProgress(
        mcqMarked: 8,
        mcqTotal: 8,
        writtenRead: 2,
        writtenTotal: 2,
        textbookMatched: false,
        chapterLabel: 'Ch 4',
        done: false,
      ),
      MarkingProgress(
        mcqMarked: 8,
        mcqTotal: 8,
        writtenRead: 2,
        writtenTotal: 2,
        textbookMatched: true,
        chapterLabel: 'Ch 4',
        done: true,
      ),
    ];
    for (final step in steps) {
      yield step;
      if (!step.done) await Future<void>.delayed(markingStep);
    }
  }

  @override
  Future<TestResult> result(String testId) async {
    await Future<void>.delayed(_latency);
    final title = _titleFor(testId);
    if (testId == DemoTests.reflectionQuiz) return demoResult;
    return TestResult(
      testId: testId,
      title: title,
      percent: demoResult.percent,
      mcqScore: demoResult.mcqScore,
      mcqTotal: demoResult.mcqTotal,
      writtenScore: demoResult.writtenScore,
      writtenTotal: demoResult.writtenTotal,
      timeTaken: demoResult.timeTaken,
      workOn: demoResult.workOn,
      firstQuestionId: demoResult.firstQuestionId,
    );
  }

  @override
  Future<AnswerReview> review(String testId, String questionId) async {
    await Future<void>.delayed(_latency);
    _titleFor(testId);
    if (questionId == demoReviewQ9.questionId) return demoReviewQ9;
    final question = _questions.where((q) => q.id == questionId);
    if (question.isEmpty) {
      throw const Failure(code: 'NOT_FOUND', message: 'Question not found.');
    }
    final q = question.first;
    if (q.type == QuestionType.shortAnswer) {
      return AnswerReview(
        testId: testId,
        questionId: q.id,
        number: q.number,
        totalQuestions: _questions.length,
        type: q.type,
        prompt: q.prompt,
        answer:
            'A shadow is dark and has no colour. An image shows the object.',
        creditedPhrase: 'A shadow is dark',
        score: 3,
        maxScore: 3,
        points: const [
          MarkingPoint(
            text: 'A shadow is dark and shows only the outline',
            outcome: MarkOutcome.awarded,
            marks: 1.5,
          ),
          MarkingPoint(
            text: 'An image shows the colour and details of the object',
            outcome: MarkOutcome.awarded,
            marks: 1.5,
          ),
        ],
        modelAnswer:
            'A shadow is a dark area formed when an opaque object blocks light; it shows only the outline. '
            'An image is formed by reflected light and shows the colour and details of the object.',
        citation: 'Ch 4, page 57',
      );
    }
    // Demo: Q3 was the one MCQ answered wrongly.
    final wrong = q.id == 'q3';
    return AnswerReview(
      testId: testId,
      questionId: q.id,
      number: q.number,
      totalQuestions: _questions.length,
      type: q.type,
      prompt: q.prompt,
      answer: wrong ? q.options[1] : q.options[_demoCorrect[q.id] ?? 0],
      score: wrong ? 0 : 1,
      maxScore: 1,
      points: [
        MarkingPoint(
          text: wrong
              ? 'Correct answer: ${q.options[0]}'
              : 'Correct — ${q.options[_demoCorrect[q.id] ?? 0]}',
          outcome: wrong ? MarkOutcome.missed : MarkOutcome.awarded,
          marks: wrong ? 0 : 1,
        ),
      ],
      modelAnswer: q.options[_demoCorrect[q.id] ?? 0],
      citation: 'Ch 4, page 58',
    );
  }

  static const _demoCorrect = {
    'q1': 0,
    'q2': 1,
    'q3': 0,
    'q4': 1,
    'q5': 1,
    'q6': 0,
    'q7': 2,
    'q8': 1,
  };
}
