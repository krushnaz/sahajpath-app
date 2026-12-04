import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:sahajpath_app/core/errors/failure.dart';
import 'package:sahajpath_app/core/network/api_client.dart';
import 'package:sahajpath_app/core/routing/app_router.dart';
import 'package:sahajpath_app/core/routing/routes.dart';
import 'package:sahajpath_app/core/state/load_state.dart';
import 'package:sahajpath_app/features/assignments/data/assignment_repository_impl.dart';
import 'package:sahajpath_app/features/assignments/data/mock_assignment_repository.dart';
import 'package:sahajpath_app/features/assignments/domain/assignment.dart';
import 'package:sahajpath_app/features/assignments/presentation/assignment_cubits.dart';
import 'package:sahajpath_app/features/assignments/presentation/assignments_strings.dart';
import 'package:sahajpath_app/features/authentication/domain/entities/auth_session.dart';
import 'package:sahajpath_app/features/authentication/presentation/bloc/session_cubit.dart';
import 'package:sahajpath_app/features/practice/data/repositories/mock_practice_repositories.dart';
import 'package:sahajpath_app/features/practice/data/repositories/practice_repository_impl.dart';
import 'package:sahajpath_app/features/practice/domain/entities/test_entities.dart';
import 'package:sahajpath_app/features/practice/domain/repositories/practice_repositories.dart';
import 'package:sahajpath_app/features/practice/presentation/bloc/test_attempt_cubit.dart';

import '../support/fake_http.dart';

class _MockTestRepository extends Mock implements TestRepository {}

class _FakeSubmission extends Fake implements TestSubmission {}

/// Full Step 3 assessments in the app (docs/API_DOCUMENTATION.md, "Full Step 3").
void main() {
  ApiClient client(FakeHttpAdapter adapter) => ApiClient(
    baseUrl: 'http://test/api/v1',
    dio: Dio()..httpClientAdapter = adapter,
    readToken: () async => 't',
    onUnauthorized: () {},
  );

  const base = '/students/s1';

  Map<String, dynamic> shortAnswer({
    required String id,
    required String gradingMethod,
    Map<String, dynamic>? aiMarking,
    num awarded = 2,
  }) => {
    'questionId': id,
    'number': 2,
    'type': 'SHORT_ANSWER',
    'prompt': 'Why do we see the moon?',
    'options': <Object>[],
    'answer': 'It reflects sunlight.',
    'answered': true,
    'isCorrect': false,
    'marksAwarded': awarded,
    'marks': 3,
    'modelAnswer': 'The moon reflects light from the sun.',
    'keywords': ['reflect', 'sun'],
    'matchedKeywords': ['reflect'],
    'gradingMethod': gradingMethod,
    'autoChecked': true,
    'aiMarking': aiMarking,
  };

  final ai = {
    'feedback': 'Good start! Say where the light comes from.',
    'criteria': [
      {
        'criterion': 'Says the moon reflects light',
        'met': true,
        'comment': 'Yes, well said.',
      },
      {'criterion': 'Names the sun as the source', 'met': false},
      {'criterion': '  ', 'met': true},
    ],
    'mistakes': ['You did not say the light comes from the sun.', ''],
  };

  Map<String, dynamic> attempt(List<Map<String, dynamic>> answers) => {
    'id': 'att1',
    'setId': 'set1',
    'title': 'Light quiz',
    'type': 'QUIZ',
    'percent': 67,
    'correctCount': 1,
    'questionCount': answers.length,
    'durationSec': 90,
    'hasAutoCheckedAnswers': true,
    'answers': answers,
  };

  group('AI marking', () {
    test('review shows the AI feedback and criteria instead of keywords', () {
      final review = PracticeRepositoryImpl.parseReview(
        'set1',
        'q2',
        attempt([
          shortAnswer(id: 'q2', gradingMethod: 'AI_RUBRIC', aiMarking: ai),
        ]),
      );
      expect(review.aiMarking, isNotNull);
      expect(
        review.aiMarking!.feedback,
        'Good start! Say where the light comes from.',
      );
      expect(review.aiMarking!.criteria, const [
        AiCriterion(
          criterion: 'Says the moon reflects light',
          met: true,
          comment: 'Yes, well said.',
        ),
        AiCriterion(criterion: 'Names the sun as the source', met: false),
      ]);
      expect(review.aiMarking!.mistakes, [
        'You did not say the light comes from the sun.',
      ]);
      expect(review.points, isEmpty);
      expect(review.autoChecked, isFalse, reason: 'not keyword-checked');
      expect(review.score, 2);
      expect(review.attemptId, 'att1');
    });

    test('keyword-marked answers keep the keyword points', () {
      final review = PracticeRepositoryImpl.parseReview(
        'set1',
        'q2',
        attempt([shortAnswer(id: 'q2', gradingMethod: 'KEYWORD_MATCH')]),
      );
      expect(review.aiMarking, isNull);
      expect(review.autoChecked, isTrue);
      expect(review.points.map((p) => p.outcome), [
        MarkOutcome.awarded,
        MarkOutcome.missed,
      ]);
    });

    test('AI_RUBRIC without usable feedback falls back to keyword points', () {
      final review = PracticeRepositoryImpl.parseReview(
        'set1',
        'q2',
        attempt([
          shortAnswer(
            id: 'q2',
            gradingMethod: 'AI_RUBRIC',
            aiMarking: {'feedback': ' ', 'criteria': <Object>[]},
          ),
        ]),
      );
      expect(review.aiMarking, isNull);
      expect(review.points, hasLength(2));
    });

    test(
      'result flags AI marking and only keyword marking as auto-checked',
      () {
        final aiOnly = PracticeRepositoryImpl.parseResult(
          'set1',
          attempt([
            shortAnswer(id: 'q2', gradingMethod: 'AI_RUBRIC', aiMarking: ai),
          ]),
        );
        expect(aiOnly.aiMarked, isTrue);
        expect(aiOnly.autoChecked, isFalse);
        expect(aiOnly.writtenScore, 2);

        final mixed = PracticeRepositoryImpl.parseResult(
          'set1',
          attempt([
            shortAnswer(id: 'q2', gradingMethod: 'AI_RUBRIC', aiMarking: ai),
            shortAnswer(id: 'q3', gradingMethod: 'KEYWORD_MATCH'),
          ]),
        );
        expect(mixed.aiMarked, isTrue);
        expect(mixed.autoChecked, isTrue);

        final keyword = PracticeRepositoryImpl.parseResult(
          'set1',
          attempt([shortAnswer(id: 'q3', gradingMethod: 'KEYWORD_MATCH')]),
        );
        expect(keyword.aiMarked, isFalse);
        expect(keyword.autoChecked, isTrue);
      },
    );
  });

  group('timed tests', () {
    final startBody = {
      'startId': 'st1',
      'durationMinutes': 10,
      'startedAt': '2026-12-04T10:00:00.000Z',
      'endsAt': '2026-12-04T10:10:00.000Z',
      'deadlineAt': '2026-12-04T10:11:00.000Z',
      'serverNow': '2026-12-04T10:02:00.000Z',
    };

    test('start corrects the device clock with serverNow', () async {
      final adapter = FakeHttpAdapter({
        'POST $base/practice-sets/set1/attempts/start': (_) =>
            (status: 201, body: startBody),
      });
      // The device clock is 5 minutes fast.
      final device = DateTime.utc(2026, 12, 4, 10, 7);
      final repo = PracticeRepositoryImpl(
        client(adapter),
        () => 's1',
        now: () => device,
      );
      final timer = (await repo.startTimer('set1'))!;
      expect(timer.startId, 'st1');
      expect(timer.duration, const Duration(minutes: 10));
      expect(timer.clockOffset, const Duration(minutes: -5));
      expect(timer.remainingAt(device), const Duration(minutes: 8));
      expect(timer.elapsedAt(device), const Duration(minutes: 2));
      expect(
        timer.remainingAt(device.add(const Duration(minutes: 9))),
        Duration.zero,
      );
      expect(
        timer.elapsedAt(device.add(const Duration(minutes: 30))),
        const Duration(minutes: 10),
      );
      expect(adapter.requests.single.method, 'POST');
    });

    test('a missing endsAt is a malformed response', () {
      expect(
        () => PracticeRepositoryImpl.parseTimer({
          'startId': 'st1',
          'startedAt': '2026-12-04T10:00:00.000Z',
        }, DateTime.utc(2026)),
        throwsA(isA<Failure>()),
      );
    });

    test('a late submission surfaces the 409 code', () async {
      final adapter = FakeHttpAdapter({
        'GET $base/practice-sets/set1': (_) => (
          status: 200,
          body: {
            'id': 'set1',
            'title': 'Timed',
            'type': 'TEST',
            'durationMinutes': 10,
            'questions': <Object>[],
          },
        ),
        'POST $base/practice-sets/set1/attempts': (_) => (
          status: 409,
          body: {
            'code': 'TEST_TIME_UP',
            'message': 'Time is up for this test.',
          },
        ),
      });
      final repo = PracticeRepositoryImpl(client(adapter), () => 's1');
      await expectLater(
        repo.submit(
          const TestSubmission(
            testId: 'set1',
            answers: {},
            flagged: {},
            timeTaken: Duration(minutes: 10),
            timedOut: true,
          ),
        ),
        throwsA(
          isA<Failure>()
              .having((f) => f.code, 'code', TestRepository.timeUpCode)
              .having((f) => f.statusCode, 'status', 409),
        ),
      );
    });

    test('demo data has no server timer', () async {
      expect(await MockTestRepository().startTimer('x'), isNull);
    });
  });

  group('TestAttemptCubit with a server timer', () {
    const paper = TestPaper(
      id: 'set1',
      title: 'Timed',
      description: '',
      timeLimit: Duration(minutes: 10),
      dueLabel: '',
      questions: [
        TestQuestion(
          id: 'q1',
          number: 1,
          type: QuestionType.mcq,
          marks: 1,
          prompt: 'Q1',
          options: ['a', 'b'],
          optionIds: ['a', 'b'],
        ),
      ],
    );
    // Server: started 10:00, ends 10:10. The device clock is 5 minutes fast.
    final timer = TestTimer(
      startId: 'st1',
      duration: const Duration(minutes: 10),
      startedAt: DateTime.utc(2026, 12, 4, 10),
      endsAt: DateTime.utc(2026, 12, 4, 10, 10),
      deadlineAt: DateTime.utc(2026, 12, 4, 10, 11),
      clockOffset: const Duration(minutes: -5),
    );

    late _MockTestRepository repo;
    late DateTime device;

    setUpAll(() => registerFallbackValue(_FakeSubmission()));

    setUp(() {
      repo = _MockTestRepository();
      device = DateTime.utc(2026, 12, 4, 10, 7); // server time 10:02
      when(() => repo.liveMarking).thenReturn(false);
      when(() => repo.paper('set1')).thenAnswer((_) async => paper);
      when(() => repo.startTimer('set1')).thenAnswer((_) async => timer);
      when(() => repo.submit(any())).thenAnswer((_) async {});
    });

    TestAttemptCubit build() => TestAttemptCubit(
      repo,
      'set1',
      autoStartTimer: false,
      now: () => device,
    );

    test('starts the server timer before showing questions', () async {
      final cubit = build();
      await cubit.load();
      verifyInOrder([() => repo.paper('set1'), () => repo.startTimer('set1')]);
      expect(cubit.state.status, AttemptStatus.inProgress);
      expect(cubit.state.remaining, const Duration(minutes: 8));
      expect(cubit.state.elapsed, const Duration(minutes: 2));
      await cubit.close();
    });

    test('untimed sets are not started', () async {
      when(() => repo.paper('set1')).thenAnswer(
        (_) async => const TestPaper(
          id: 'set1',
          title: 'Practice',
          description: '',
          timeLimit: Duration.zero,
          dueLabel: '',
          questions: [],
        ),
      );
      final cubit = build();
      await cubit.load();
      verifyNever(() => repo.startTimer(any()));
      await cubit.close();
    });

    test(
      'counts down from the server end time and auto-submits at zero',
      () async {
        final cubit = build();
        await cubit.load();
        cubit.chooseOption(1);
        device = device.add(const Duration(minutes: 7, seconds: 30));
        cubit.tick();
        expect(cubit.state.remaining, const Duration(seconds: 30));
        expect(cubit.state.lastMinute, isTrue);
        device = device.add(const Duration(seconds: 31));
        cubit.tick();
        await Future<void>.delayed(Duration.zero);
        expect(cubit.state.timedOut, isTrue);
        expect(cubit.state.status, AttemptStatus.submitted);
        final submission =
            verify(() => repo.submit(captureAny())).captured.single
                as TestSubmission;
        expect(submission.timedOut, isTrue);
        expect(submission.timeTaken, const Duration(minutes: 10));
        expect(submission.answers, {'q1': '1'});
        await cubit.close();
      },
    );

    test('reopening after the end submits straight away', () async {
      device = DateTime.utc(2026, 12, 4, 10, 15, 30); // server 10:10:30
      final cubit = build();
      await cubit.load();
      await Future<void>.delayed(Duration.zero);
      expect(cubit.state.timedOut, isTrue);
      verify(() => repo.submit(any())).called(1);
      await cubit.close();
    });

    for (final code in [
      TestRepository.timeUpCode,
      TestRepository.notStartedCode,
    ]) {
      test('409 $code offers a fresh start', () async {
        when(() => repo.submit(any())).thenThrow(
          Failure(code: code, message: 'Start again', statusCode: 409),
        );
        final cubit = build();
        await cubit.load();
        await cubit.submit();
        expect(cubit.state.status, AttemptStatus.expired);
        expect(cubit.state.failure?.code, code);

        when(() => repo.submit(any())).thenAnswer((_) async {});
        await cubit.restart();
        verify(() => repo.startTimer('set1')).called(2);
        expect(cubit.state.status, AttemptStatus.inProgress);
        expect(cubit.state.answers, isEmpty);
        expect(cubit.state.failure, isNull);
        await cubit.close();
      });
    }

    test('other submit failures keep the attempt going', () async {
      when(() => repo.submit(any())).thenThrow(const Failure.network());
      final cubit = build();
      await cubit.load();
      cubit.chooseOption(0);
      await cubit.submit();
      expect(cubit.state.status, AttemptStatus.inProgress);
      expect(cubit.state.answers, {'q1': '0'});
      expect(TestAttemptCubit.isTimerRefusal(cubit.state.failure!), isFalse);
      await cubit.close();
    });
  });

  group('assignments', () {
    Map<String, dynamic> item(
      String id, {
      String status = 'ASSIGNED',
      String kind = 'HOMEWORK',
      String assignedBy = 'PARENT',
      bool overdue = false,
      String? dueAt = '2026-12-06T18:29:00.000Z',
      int? percent,
    }) => {
      'id': id,
      'setId': 'set-$id',
      'title': 'Set $id',
      'setType': 'PRACTICE',
      'subjectId': 'sci',
      'subjectName': 'Science',
      'topicId': null,
      'kind': kind,
      'dueAt': dueAt,
      'status': status,
      'overdue': overdue,
      'assignedBy': assignedBy,
      'reason': ' Finish before dinner ',
      'attemptId': percent == null ? null : 'att-$id',
      'percent': percent,
      'completedAt': percent == null ? null : '2026-12-03T10:00:00.000Z',
      'createdAt': '2026-12-01T10:00:00.000Z',
    };

    test('parses open and recent homework', () {
      final list = AssignmentRepositoryImpl.parseList({
        'open': [
          item('a', overdue: true, kind: 'REMEDIAL', assignedBy: 'SYSTEM'),
          item('b', kind: 'CHAPTER_TEST', dueAt: null, assignedBy: 'ADMIN'),
        ],
        'recent': [item('c', status: 'COMPLETED', percent: 80)],
      });
      final a = list.open.first;
      expect(a.kind, AssignmentKind.remedial);
      expect(a.assignedBy, Assigner.system);
      expect(a.overdue, isTrue);
      expect(a.isOpen, isTrue);
      expect(a.reason, 'Finish before dinner');
      expect(a.dueAt, DateTime.utc(2026, 12, 6, 18, 29));
      expect(a.subjectName, 'Science');
      expect(list.open[1].kind, AssignmentKind.chapterTest);
      expect(list.open[1].assignedBy, Assigner.admin);
      expect(list.open[1].dueAt, isNull);
      final done = list.recent.single;
      expect(done.status, AssignmentStatus.completed);
      expect(done.percent, 80);
      expect(done.attemptId, 'att-c');
    });

    test('lists, gives, and removes against the API', () async {
      final adapter = FakeHttpAdapter({
        'GET $base/assignments': (_) => (
          status: 200,
          body: {
            'open': [item('a')],
            'recent': <Object>[],
          },
        ),
        'POST $base/assignments': (o) => (status: 201, body: item('n')),
        'DELETE $base/assignments/a': (_) => (status: 204, body: null),
        'GET $base/practice-sets': (_) => (
          status: 200,
          body: {
            'items': [
              {
                'id': 'set1',
                'title': 'Light quiz',
                'type': 'QUIZ',
                'subject': {'id': 'sci', 'name': 'Science'},
                'questionCount': 5,
                'durationMinutes': 10,
              },
            ],
          },
        ),
      });
      final repo = AssignmentRepositoryImpl(client(adapter));

      expect((await repo.list('s1')).open.single.id, 'a');
      final sets = await repo.assignableSets('s1');
      expect(sets.single.id, 'set1');
      expect(sets.single.title, 'Light quiz');

      final due = DateTime.utc(2026, 12, 6, 18, 29);
      final given = await repo.assign(
        's1',
        setId: 'set1',
        dueAt: due,
        note: '  Finish before dinner ',
      );
      expect(given.id, 'n');
      final post = adapter.requests.firstWhere((r) => r.method == 'POST');
      final body = post.data is String
          ? jsonDecode(post.data as String)
          : post.data;
      expect(body, {
        'setId': 'set1',
        'dueAt': '2026-12-06T18:29:00.000Z',
        'note': 'Finish before dinner',
      });

      await repo.remove('s1', 'a');
      expect(adapter.requests.last.method, 'DELETE');
    });

    test('a blank note and no due date are left out', () {
      expect(AssignmentRepositoryImpl.assignBody(setId: 'x', note: '  '), {
        'setId': 'x',
      });
    });

    test(
      'already given (409) and bad due date (422) come back as failures',
      () async {
        for (final (status, code) in [
          (409, 'CONFLICT'),
          (422, 'VALIDATION_FAILED'),
        ]) {
          final adapter = FakeHttpAdapter({
            'POST $base/assignments': (_) =>
                (status: status, body: {'code': code, 'message': 'No'}),
            'GET $base/assignments': (_) =>
                (status: 200, body: {'open': <Object>[], 'recent': <Object>[]}),
          });
          final cubit = AssignmentsCubit(
            AssignmentRepositoryImpl(client(adapter)),
            's1',
          );
          final failure = await cubit.assign(setId: 'set1');
          expect(failure?.statusCode, status);
          expect(failure?.code, code);
          await cubit.close();
        }
      },
    );

    test('demo repository gives, refuses duplicates and removes', () async {
      final repo = MockAssignmentRepository(
        now: () => DateTime(2026, 12, 4, 9),
      );
      final cubit = AssignmentsCubit(repo, 's1');
      await cubit.load();
      final before = cubit.state.data!.open.length;
      expect(await cubit.assign(setId: DemoTests.chapter4), isNull);
      expect(cubit.state.data!.open, hasLength(before + 1));
      final again = await cubit.assign(setId: DemoTests.chapter4);
      expect(again?.statusCode, 409);
      final added = cubit.state.data!.open.last;
      expect(await cubit.remove(added.id), isNull);
      expect(cubit.state.status, LoadStatus.success);
      expect(cubit.state.data!.open, hasLength(before));
      await cubit.close();
    });

    test('due labels', () {
      final now = DateTime(2026, 12, 4, 9);
      expect(AssignmentsStrings.due(null, now), 'No due date');
      expect(
        AssignmentsStrings.due(DateTime(2026, 12, 4, 19), now),
        'Due today, 7:00 PM',
      );
      expect(
        AssignmentsStrings.due(DateTime(2026, 12, 5, 23, 59), now),
        'Due tomorrow',
      );
      expect(
        AssignmentsStrings.due(DateTime(2026, 12, 7, 23, 59), now),
        'Due Mon, 7 Dec',
      );
      expect(
        AssignmentsStrings.due(DateTime(2026, 12, 3, 23, 59), now),
        'Was due 3 Dec',
      );
      expect(AssignmentsStrings.done(80), 'Done · 80%');
    });

    test('routes: child homework needs a chosen child; parent link', () {
      const parent = SessionState.authenticated(
        AuthSession(accessToken: 't', role: UserRole.parent, userId: 'p1'),
      );
      expect(
        resolveRedirect(
          location: Routes.homework,
          session: parent,
          hasActiveStudent: false,
          hasSeenIntro: true,
        ),
        isNotNull,
      );
      expect(
        resolveRedirect(
          location: Routes.homework,
          session: parent,
          hasActiveStudent: true,
          hasSeenIntro: true,
        ),
        isNull,
      );
      expect(
        Routes.parentHomework('s1', name: 'Aarav K'),
        '/parent/child/s1/homework?name=Aarav+K',
      );
      expect(Routes.parentHomework('s1'), '/parent/child/s1/homework');
    });
  });
}
