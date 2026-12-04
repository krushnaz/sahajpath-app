import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:sahajpath_app/core/errors/failure.dart';
import 'package:sahajpath_app/core/state/load_state.dart';
import 'package:sahajpath_app/features/practice/data/repositories/mock_practice_repositories.dart';
import 'package:sahajpath_app/features/practice/domain/entities/test_entities.dart';
import 'package:sahajpath_app/features/practice/domain/repositories/practice_repositories.dart';
import 'package:sahajpath_app/features/practice/presentation/bloc/practice_cubits.dart';
import 'package:sahajpath_app/features/practice/presentation/bloc/test_attempt_cubit.dart';

class _MockTestRepository extends Mock implements TestRepository {}

class _FakeSubmission extends Fake implements TestSubmission {}

const _paper = TestPaper(
  id: 't1',
  title: 'Quiz',
  description: 'd',
  timeLimit: Duration(seconds: 3),
  dueLabel: 'today',
  questions: [
    TestQuestion(
      id: 'a',
      number: 1,
      type: QuestionType.mcq,
      marks: 1,
      prompt: 'Q1',
      options: ['x', 'y'],
    ),
    TestQuestion(
      id: 'b',
      number: 2,
      type: QuestionType.shortAnswer,
      marks: 3,
      prompt: 'Q2',
    ),
  ],
);

void main() {
  late _MockTestRepository repo;

  setUpAll(() => registerFallbackValue(_FakeSubmission()));

  setUp(() {
    repo = _MockTestRepository();
    when(() => repo.paper('t1')).thenAnswer((_) async => _paper);
    // No server timer: the local countdown (demo data).
    when(() => repo.startTimer('t1')).thenAnswer((_) async => null);
    when(() => repo.submit(any())).thenAnswer((_) async {});
  });

  TestAttemptCubit build() =>
      TestAttemptCubit(repo, 't1', autoStartTimer: false);

  group('TestAttemptCubit', () {
    blocTest<TestAttemptCubit, TestAttemptState>(
      'loads the paper with the full time limit',
      build: build,
      act: (c) => c.load(),
      skip: 1,
      expect: () => [
        isA<TestAttemptState>()
            .having((s) => s.status, 'status', AttemptStatus.inProgress)
            .having((s) => s.remaining, 'remaining', _paper.timeLimit)
            .having((s) => s.index, 'index', 0),
      ],
    );

    blocTest<TestAttemptCubit, TestAttemptState>(
      'navigates within bounds and records answers per question',
      build: build,
      act: (c) async {
        await c.load();
        c
          ..previous() // ignored on the first question
          ..chooseOption(1)
          ..next()
          ..writeAnswer('Light bounces back')
          ..next(); // ignored on the last question
      },
      verify: (c) {
        expect(c.state.index, 1);
        expect(c.state.isLast, isTrue);
        expect(c.state.selectedOption('a'), 1);
        expect(c.state.isAnswered('b'), isTrue);
      },
    );

    blocTest<TestAttemptCubit, TestAttemptState>(
      'toggles a flag on the current question',
      build: build,
      act: (c) async {
        await c.load();
        c
          ..toggleFlag()
          ..goTo(1)
          ..toggleFlag()
          ..toggleFlag();
      },
      verify: (c) => expect(c.state.flagged, {'a'}),
    );

    blocTest<TestAttemptCubit, TestAttemptState>(
      'counts down and auto-submits when time runs out',
      build: build,
      act: (c) async {
        await c.load();
        c.chooseOption(0);
        c.tick();
        expect(c.state.lastMinute, isTrue);
        c
          ..tick()
          ..tick(); // reaches zero → submit
        await Future<void>.delayed(Duration.zero);
      },
      verify: (c) {
        expect(c.state.status, AttemptStatus.submitted);
        expect(c.state.timedOut, isTrue);
        expect(c.state.remaining, Duration.zero);
        final submission =
            verify(() => repo.submit(captureAny())).captured.single
                as TestSubmission;
        expect(submission.timedOut, isTrue);
        expect(submission.answers, {'a': '0'});
        expect(submission.timeTaken, _paper.timeLimit);
      },
    );

    blocTest<TestAttemptCubit, TestAttemptState>(
      'stays in progress and reports the failure when submit fails',
      setUp: () =>
          when(() => repo.submit(any())).thenThrow(const Failure.network()),
      build: build,
      act: (c) async {
        await c.load();
        await c.submit();
      },
      verify: (c) {
        expect(c.state.status, AttemptStatus.inProgress);
        expect(c.state.failure, const Failure.network());
      },
    );

    blocTest<TestAttemptCubit, TestAttemptState>(
      'emits failure when the paper cannot load',
      setUp: () =>
          when(() => repo.paper('t1'))
              .thenThrow(const Failure(code: 'NOT_FOUND', message: 'x')),
      build: build,
      act: (c) => c.load(),
      skip: 1,
      expect: () => [
        isA<TestAttemptState>().having(
          (s) => s.status,
          'status',
          AttemptStatus.failure,
        ),
      ],
    );
  });

  group('CheckingCubit', () {
    blocTest<CheckingCubit, CheckingState>(
      'follows marking progress until done',
      build: () => CheckingCubit(
        MockTestRepository(markingStep: Duration.zero),
        DemoTests.reflectionQuiz,
      ),
      act: (c) => c.start(),
      wait: const Duration(milliseconds: 50),
      verify: (c) {
        expect(c.state.done, isTrue);
        expect(c.state.progress!.fraction, 1);
      },
    );
  });

  group('Mock repositories', () {
    test('practice overview has due work, caught-up mode has none', () async {
      expect((await MockPracticeRepository().overview()).allCaughtUp, isFalse);
      expect(
        (await MockPracticeRepository(caughtUp: true).overview()).allCaughtUp,
        isTrue,
      );
    });

    test('unknown tests are a NOT_FOUND failure', () async {
      final cubit = TestIntroCubit(MockTestRepository(), 'nope');
      await cubit.load();
      expect(cubit.state.status, LoadStatus.failure);
      expect(cubit.state.failure!.code, 'NOT_FOUND');
    });

    test('written review carries a backend citation', () async {
      final review = await MockTestRepository().review(
        DemoTests.reflectionQuiz,
        'q9',
      );
      expect(review.citation, isNotNull);
      expect(review.points, hasLength(3));
    });
  });
}
