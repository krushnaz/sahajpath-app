import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sahajpath_app/core/errors/failure.dart';
import 'package:sahajpath_app/core/network/api_client.dart';
import 'package:sahajpath_app/features/practice/data/repositories/practice_repository_impl.dart';
import 'package:sahajpath_app/features/practice/domain/entities/practice_entities.dart';
import 'package:sahajpath_app/features/practice/domain/entities/test_entities.dart';

import '../support/fake_http.dart';

/// Practice sets and attempts against the backend contract (docs/API_DOCUMENTATION.md).
void main() {
  const base = '/students/s1';
  const setJson = {
    'id': 'set1',
    'title': 'Fractions — Practice',
    'description': 'Demo practice on Fractions.',
    'type': 'PRACTICE',
    'difficulty': 'EASY',
    'language': 'en',
    'durationMinutes': null,
    'subject': {'id': 'm', 'name': 'Mathematics'},
    'chapter': {'id': 'c', 'name': 'Fractions'},
    'topic': null,
    'questionCount': 5,
    'totalMarks': 6,
    'attemptCount': 0,
    'lastAttempt': null,
    'bestPercent': null,
  };

  final attempt = {
    'id': 'att1',
    'setId': 'set1',
    'title': 'Fractions — Practice',
    'type': 'PRACTICE',
    'score': 3.5,
    'maxScore': 6,
    'percent': 58,
    'correctCount': 3,
    'questionCount': 5,
    'durationSec': 125,
    'submittedAt': '2026-11-27T11:02:00.000Z',
    'hasAutoCheckedAnswers': true,
    'answers': [
      {
        'questionId': 'q1',
        'number': 1,
        'type': 'MCQ',
        'prompt': 'What is 2/7 + 3/7?',
        'options': [
          {'id': 'a', 'text': '5/14'},
          {'id': 'b', 'text': '5/7'},
        ],
        'answer': 'a',
        'answered': true,
        'isCorrect': false,
        'marksAwarded': 0,
        'marks': 1,
        'correctOptionIds': ['b'],
        'acceptedAnswers': <String>[],
        'modelAnswer': null,
        'keywords': <String>[],
        'matchedKeywords': <String>[],
        'gradingMethod': 'EXACT',
        'autoChecked': false,
        'explanation': 'Add the numerators.',
        'source': {
          'textbookId': 't',
          'textbookTitle': 'Maths 6',
          'edition': null,
          'pageFrom': 40,
          'pageTo': 41,
        },
      },
      {
        'questionId': 'q5',
        'number': 2,
        'type': 'SHORT_ANSWER',
        'prompt': 'What do we need to see a shadow?',
        'options': <Object>[],
        'answer': 'Light and an opaque object.',
        'answered': true,
        'isCorrect': false,
        'marksAwarded': 1.5,
        'marks': 2,
        'correctOptionIds': <String>[],
        'acceptedAnswers': <String>[],
        'modelAnswer': 'A source of light, an opaque object and a screen.',
        'keywords': ['light', 'opaque', 'screen|surface'],
        'matchedKeywords': ['light', 'opaque'],
        'gradingMethod': 'KEYWORD_MATCH',
        'autoChecked': true,
        'explanation': '',
        'source': null,
      },
    ],
  };

  late FakeHttpAdapter adapter;
  late PracticeRepositoryImpl repository;

  setUp(() {
    adapter = FakeHttpAdapter({
      'GET $base/practice-sets': (_) => (
        status: 200,
        body: {
          'items': [
            setJson,
            {
              ...setJson,
              'id': 'set2',
              'title': 'Light quiz',
              'type': 'QUIZ',
              'difficulty': 'HARD',
              'durationMinutes': 10,
              'subject': {'id': 's', 'name': 'Science'},
              'attemptCount': 2,
              'lastAttempt': {
                'id': 'att9',
                'percent': 80,
                'submittedAt': '2026-11-26T10:00:00.000Z',
              },
              'bestPercent': 90,
            },
          ],
        },
      ),
      'GET $base/practice-sets/set1': (_) => (
        status: 200,
        body: {
          ...setJson,
          'questions': [
            {
              'id': 'q1',
              'number': 1,
              'type': 'MCQ',
              'prompt': 'What is 2/7 + 3/7?',
              'options': [
                {'id': 'a', 'text': '5/14'},
                {'id': 'b', 'text': '5/7'},
              ],
              'marks': 1,
            },
            {
              'id': 'q2',
              'number': 2,
              'type': 'MULTI_SELECT',
              'prompt': 'Pick the even numbers',
              'options': [
                {'id': 'x', 'text': '2'},
                {'id': 'y', 'text': '3'},
                {'id': 'z', 'text': '4'},
              ],
              'marks': 1,
            },
            {
              'id': 'q3',
              'number': 3,
              'type': 'TRUE_FALSE',
              'prompt': '0.7 is the same as 7/100.',
              'options': [
                {'id': 'true', 'text': 'True'},
                {'id': 'false', 'text': 'False'},
              ],
              'marks': 1,
            },
            {
              'id': 'q4',
              'number': 4,
              'type': 'FILL_BLANK',
              'prompt': '3/10 as a decimal is ____.',
              'options': <Object>[],
              'marks': 1,
            },
            {
              'id': 'q5',
              'number': 5,
              'type': 'SHORT_ANSWER',
              'prompt': 'What do we need to see a shadow?',
              'options': <Object>[],
              'marks': 2,
            },
          ],
        },
      ),
      'POST $base/practice-sets/set1/attempts': (_) =>
          (status: 201, body: attempt),
      'GET $base/attempts': (_) => (
        status: 200,
        body: {
          'data': [
            {'id': 'att1', 'setId': 'set1', 'percent': 58},
          ],
          'nextCursor': null,
        },
      ),
      'GET $base/attempts/att1': (_) => (status: 200, body: attempt),
    });
    final dio = Dio()..httpClientAdapter = adapter;
    repository = PracticeRepositoryImpl(
      ApiClient(
        baseUrl: 'http://test/api/v1',
        dio: dio,
        readToken: () async => 't',
        onUnauthorized: () {},
      ),
      () => 's1',
      now: () => DateTime.utc(2026, 11, 27, 12),
    );
  });

  test('overview splits sets into to do and done, with filter data', () async {
    final overview = await repository.overview();
    expect(overview.library, isTrue);
    expect(overview.dueToday.map((t) => t.id), ['set1']);
    expect(overview.upcoming.map((t) => t.id), ['set2']);
    expect(overview.doneThisWeek, 1);
    final todo = overview.dueToday.single;
    expect(todo.kind, PracticeKind.practice);
    expect(todo.state, PracticeState.notStarted);
    expect(todo.subject, 'Mathematics');
    expect(todo.difficulty, 'EASY');
    expect(todo.badge, 'Easy');
    final done = overview.upcoming.single;
    expect(done.kind, PracticeKind.quiz);
    expect(done.state, PracticeState.checked);
    expect(done.badge, '80%');
    expect(done.detail, 'Science · 5 questions · 10 min');
  });

  test(
    'paper maps all five question types; untimed when no duration',
    () async {
      final paper = await repository.paper('set1');
      expect(paper.timed, isFalse);
      expect(paper.questions.map((q) => q.type), [
        QuestionType.mcq,
        QuestionType.multiSelect,
        QuestionType.trueFalse,
        QuestionType.fillBlank,
        QuestionType.shortAnswer,
      ]);
      expect(paper.questions[1].optionIds, ['x', 'y', 'z']);
      expect(paper.writtenCount, 2);
    },
  );

  test(
    'submit sends answers in the API format and the result is ready',
    () async {
      await repository.paper('set1');
      await repository.submit(
        const TestSubmission(
          testId: 'set1',
          answers: {'q1': '1', 'q2': '0,2', 'q3': '1', 'q4': ' 0.3 ', 'q5': ''},
          flagged: {},
          timeTaken: Duration(seconds: 125),
          timedOut: false,
        ),
      );
      final post = adapter.requests.last;
      expect(post.method, 'POST');
      final body = post.data is String
          ? jsonDecode(post.data as String)
          : post.data;
      expect(body, {
        'answers': [
          {'questionId': 'q1', 'answer': 'b'},
          {
            'questionId': 'q2',
            'answer': ['x', 'z'],
          },
          {'questionId': 'q3', 'answer': false},
          {'questionId': 'q4', 'answer': '0.3'},
        ],
        'durationSec': 125,
      });
      expect(repository.liveMarking, isFalse);

      final requestsBefore = adapter.requests.length;
      final result = await repository.result('set1');
      expect(adapter.requests.length, requestsBefore, reason: 'cached');
      expect(result.percent, 58);
      expect(result.autoChecked, isTrue);
      expect(result.correctCount, 3);
      expect(result.mcqScore, 0);
      expect(result.writtenScore, 1.5);
      expect(result.timeTaken, const Duration(seconds: 125));
      expect(result.workOn.map((w) => w.questionId), ['q1', 'q5']);
    },
  );

  test('result of an earlier attempt loads the latest one', () async {
    final result = await repository.result('set1');
    expect(result.firstQuestionId, 'q1');
    expect(
      adapter.requests.map((r) => r.path),
      contains('$base/attempts/att1'),
    );
    expect(adapter.requests.first.queryParameters, {
      'setId': 'set1',
      'limit': 1,
    });
  });

  test('review shows correct answer, explanation and source', () async {
    final review = await repository.review('set1', 'q1');
    expect(review.answer, '5/14');
    expect(review.isCorrect, isFalse);
    expect(review.correctAnswer, '5/7');
    expect(review.explanation, 'Add the numerators.');
    expect(review.citation, 'Maths 6, pages 40–41');
    expect(review.autoChecked, isFalse);
    expect(review.nextQuestionId, 'q5');
  });

  test('keyword-checked short answer is labelled auto-checked', () async {
    final review = await repository.review('set1', 'q5');
    expect(review.autoChecked, isTrue);
    expect(review.explanation, isNull);
    expect(review.points.map((p) => p.outcome), [
      MarkOutcome.awarded,
      MarkOutcome.awarded,
      MarkOutcome.missed,
    ]);
    expect(review.points.last.text, contains('screen / surface'));
    expect(review.modelAnswer, isNotEmpty);
    expect(review.nextQuestionId, isNull);
  });

  test('no attempt yet surfaces NOT_FOUND', () async {
    adapter.routes['GET $base/attempts'] = (_) =>
        (status: 200, body: {'data': <Object>[], 'nextCursor': null});
    await expectLater(
      repository.result('set1'),
      throwsA(isA<Failure>().having((f) => f.code, 'code', 'NOT_FOUND')),
    );
  });
}
