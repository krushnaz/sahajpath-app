import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sahajpath_app/core/errors/failure.dart';
import 'package:sahajpath_app/core/network/api_client.dart';
import 'package:sahajpath_app/features/learn/data/repositories/learn_repository_impl.dart';
import 'package:sahajpath_app/features/learn/domain/entities/learn_entities.dart';

import '../support/fake_http.dart';

/// Learn tab against the student library API contract (backend `StudentLibraryController`).
void main() {
  const base = '/students/s1/library';
  const context = {
    'studentId': 's1',
    'board': {'id': 'b1', 'name': 'Test State Board', 'code': 'TSB'},
    'grade': {'id': 'g1', 'name': 'Class 6', 'number': 6},
    'language': 'mr',
  };

  late FakeHttpAdapter adapter;
  late LearnRepositoryImpl repository;

  setUp(() {
    adapter = FakeHttpAdapter({
      'GET $base/subjects': (_) => (
        status: 200,
        body: {
          'context': context,
          'subjects': [
            {'id': 'sci', 'name': 'Science', 'code': null, 'chapterCount': 2},
            {'id': 'mat', 'name': 'गणित', 'code': 'MATH', 'chapterCount': 1},
          ],
        },
      ),
      'GET $base/subjects/sci/chapters': (_) => (
        status: 200,
        body: {
          'context': context,
          'subject': {'id': 'sci', 'name': 'Science', 'code': null},
          'chapters': [
            {
              'id': 'c1',
              'number': 1,
              'name': 'Light',
              'topicCount': 3,
              'pageFrom': 3,
              'pageTo': 15,
            },
            {
              'id': 'c4',
              'number': 4,
              'name': 'Water',
              'topicCount': 1,
              'pageFrom': 40,
              'pageTo': 52,
            },
          ],
        },
      ),
      // Video library: one lesson published in the child's medium, one only in Hindi.
      'GET $base/chapters/c1/lessons': (_) => (
        status: 200,
        body: {
          'chapterId': 'c1',
          'language': 'en',
          'topics': [
            {
              'id': 't1',
              'name': 'Shadows',
              'lessons': [
                {
                  'id': 'l1',
                  'title': 'How shadows form',
                  'description': '',
                  'languages': ['en', 'hi'],
                  'video': {'language': 'en', 'durationSec': 95, 'version': 2},
                },
                {
                  'id': 'l2',
                  'title': 'Hindi only',
                  'description': '',
                  'languages': ['hi'],
                  'video': null,
                },
              ],
            },
          ],
        },
      ),
      'GET $base/chapters/c1': (_) => (
        status: 200,
        body: {
          'context': context,
          'subject': {'id': 'sci', 'name': 'Science', 'code': null},
          'chapter': {
            'id': 'c1',
            'number': 1,
            'name': 'Light',
            'description': '',
          },
          'textbook': {
            'id': 't1',
            'title': 'Science 6',
            'edition': null,
            'pageFrom': 3,
            'pageTo': 15,
          },
          'approvedContent': {'EXPLANATION': 2, 'QUESTION': 5},
          'topics': [
            {
              'id': 't-a',
              'number': 1,
              'name': 'Shadows',
              'concepts': <Object>[],
              'approvedContent': <String, int>{},
            },
            {
              'id': 't-b',
              'number': 2,
              'name': 'Reflection',
              'concepts': <Object>[],
              'approvedContent': <String, int>{},
            },
          ],
        },
      ),
      'GET $base/search': (o) => (
        status: 200,
        body: {
          'query': o.queryParameters['q'],
          'chapters': <Object>[],
          'topics': [
            {
              'id': 't-a',
              'name': 'Shadows',
              'subjectId': 'sci',
              'chapterId': 'c1',
              'chapterName': 'Light',
            },
          ],
          'concepts': [
            {
              'id': 'k1',
              'name': 'Opaque objects',
              'subjectId': 'sci',
              'chapterId': 'c1',
              'chapterName': 'Light',
            },
          ],
        },
      ),
    });
    final dio = Dio()..httpClientAdapter = adapter;
    repository = LearnRepositoryImpl(
      ApiClient(
        baseUrl: 'http://test/api/v1',
        dio: dio,
        readToken: () async => 't',
        onUnauthorized: () {},
      ),
    );
  });

  test('overview maps context and subjects', () async {
    final overview = await repository.overview('s1');
    expect(overview.grade, 6);
    expect(overview.board, 'TSB');
    expect(overview.medium, 'Marathi');
    expect(overview.recentlyWatched, isEmpty);
    expect(overview.subjects.map((s) => (s.name, s.kind, s.totalChapters)), [
      ('Science', SubjectKind.science, 2),
      ('गणित', SubjectKind.maths, 1),
    ]);
  });

  test(
    'subject keeps textbook chapter numbers and has no fake progress',
    () async {
      final data = await repository.subject('s1', 'sci');
      expect(data.chapters.map((c) => c.number), [1, 4]);
      expect(data.chapters.first.lessonCount, 3);
      expect(data.count(ProgressStatus.notStarted), 2);
      expect(data.subject.totalChapters, 2);
    },
  );

  test(
    'lessons are the published Video library lessons in the child medium',
    () async {
      final chapter = await repository.chapter('s1', 'sci', 'c1');
      // The Hindi-only lesson cannot be played in this child's medium, so it is not listed.
      expect(chapter.lessons.map((l) => l.id), ['l1']);
      expect(chapter.lessons.single.title, 'How shadows form');
      expect(chapter.lessons.single.duration, '1:35');
      expect(chapter.lessons.single.minutes, 2);
      expect(chapter.minutes, 2);
      expect(chapter.practice?.questionCount, 5);
      expect(chapter.resumeIndex, 0);
    },
  );

  test(
    'search sends the query; topics are not offered as playable lessons',
    () async {
      final results = await repository.search('s1', '  shadow ');
      expect(adapter.requests.last.queryParameters, {'q': 'shadow'});
      expect(results.lessons, isEmpty);
      expect(results.concepts.single.level, ConceptLevel.notStarted);
    },
  );

  test('very short searches do not call the server', () async {
    expect((await repository.search('s1', 'a')).isEmpty, isTrue);
    expect(adapter.requests, isEmpty);
  });

  test('a 404 chapter surfaces as a Failure', () async {
    adapter.routes['GET $base/chapters/hidden'] = (_) => (
      status: 404,
      body: {'code': 'NOT_FOUND', 'message': 'Chapter not found.'},
    );
    await expectLater(
      repository.chapter('s1', 'sci', 'hidden'),
      throwsA(isA<Failure>().having((f) => f.code, 'code', 'NOT_FOUND')),
    );
  });

  test('offline downloads are empty until the lesson cache exists', () async {
    expect(await repository.downloads('s1'), isEmpty);
  });
}
