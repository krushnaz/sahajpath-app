import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sahajpath_app/core/errors/failure.dart';
import 'package:sahajpath_app/core/network/api_client.dart';
import 'package:sahajpath_app/features/child_setup/data/repositories/setup_options_repository.dart';
import 'package:sahajpath_app/features/parent_reports/data/repositories/reports_repository_impl.dart';
import 'package:sahajpath_app/features/parent_reports/domain/entities/report_entities.dart';
import 'package:sahajpath_app/features/parent_reports/presentation/parent_reports_strings.dart';
import 'package:sahajpath_app/features/student_account/data/repositories/student_account_repository_impl.dart';
import 'package:sahajpath_app/features/student_account/domain/entities/account_entities.dart';
import 'package:sahajpath_app/features/student_profile/domain/entities/student.dart';
import 'package:sahajpath_app/features/tutor_chat/data/repositories/tutor_chat_repository_impl.dart';
import 'package:sahajpath_app/features/tutor_chat/domain/entities/chat.dart';
import 'package:sahajpath_app/features/tutor_chat/presentation/bloc/tutor_chat_cubit.dart';
import 'package:sahajpath_app/features/tutor_intro/data/repositories/warmup_repository_impl.dart';
import 'package:sahajpath_app/features/tutor_intro/domain/entities/warmup.dart';

import '../support/fake_http.dart';

/// Real repositories for the Full Step 1 contracts (docs/API_DOCUMENTATION.md, "Full Step 1").
void main() {
  ApiClient client(FakeHttpAdapter adapter) => ApiClient(
    baseUrl: 'http://test/api/v1',
    dio: Dio()..httpClientAdapter = adapter,
    readToken: () async => 't',
    onUnauthorized: () {},
  );

  group('starting check', () {
    const base = '/students/s1/starting-check';
    const child = Student(
      id: 's1',
      name: 'Aarav',
      board: 'CBSE',
      grade: 6,
      language: 'en',
    );
    final check = {
      'id': 'chk1',
      'status': 'OPEN',
      'subjects': [
        {'id': 'm', 'name': 'Maths', 'questionCount': 2, 'minutes': 1},
      ],
      'questions': [
        {
          'id': 'q1',
          'subjectId': 'm',
          'subject': 'Maths',
          'topicId': 't1',
          'topic': 'Fractions',
          'prompt': 'What is 3/4 + 1/4?',
          'options': [
            {'id': 'a', 'text': '1/2'},
            {'id': 'b', 'text': '1'},
          ],
          'correctOptionId': 'b',
          'explanation': 'Four quarters make one whole.',
          'answered': false,
          'chosenOptionId': null,
        },
        {
          'id': 'q2',
          'subjectId': 'm',
          'subject': 'Maths',
          'topicId': 't2',
          'topic': 'Decimals',
          'prompt': 'Broken key',
          'options': [
            {'id': 'x', 'text': '1'},
          ],
          'correctOptionId': 'missing',
          'explanation': '',
          'answered': false,
          'chosenOptionId': null,
        },
      ],
    };
    final result = {
      'id': 'chk1',
      'completedAt': '2026-12-04T10:00:00.000Z',
      'subjects': [
        {
          'subjectId': 'm',
          'subject': 'Maths',
          'percent': 60,
          'correct': 3,
          'total': 5,
          'level': 'PRACTISING',
          'focusTopic': 'Decimals',
          'strongTopic': 'Fractions',
        },
        {
          'subjectId': 's',
          'subject': 'Science',
          'percent': 80,
          'correct': 4,
          'total': 5,
          'level': 'STRONG',
          'focusTopic': 'Light',
          'strongTopic': 'Food',
        },
        {
          'subjectId': 'e',
          'subject': 'English',
          'percent': 20,
          'correct': 1,
          'total': 5,
          'level': 'NEEDS_SUPPORT',
          'focusTopic': null,
          'strongTopic': null,
        },
      ],
      'plan': {'lessons': 2, 'practice': 1, 'minutes': 30},
    };

    late FakeHttpAdapter adapter;
    late WarmupRepositoryImpl repository;
    setUp(() {
      adapter = FakeHttpAdapter({
        'GET $base': (_) => (status: 200, body: check),
        'POST $base/chk1/answers': (o) => (
          status: 200,
          body: {'questionId': 'q1', 'correct': true, 'correctOptionId': 'b'},
        ),
        'POST $base/chk1/complete': (_) => (status: 200, body: result),
        'GET $base/result': (_) => (status: 200, body: result),
      });
      repository = WarmupRepositoryImpl(client(adapter));
    });

    test(
      'maps subjects and questions; drops a question without its key',
      () async {
        final subjects = await repository.subjects('s1');
        expect(subjects.single.name, 'Maths');
        expect(subjects.single.questionCount, 2);

        final questions = await repository.questions(child);
        expect(questions.map((q) => q.id), ['q1']);
        expect(questions.single.options, ['1/2', '1']);
        expect(questions.single.correctIndex, 1);
        expect(questions.single.topic, 'Fractions');
        expect(questions.single.personalisedFor, isNull);
      },
    );

    test('answers are sent as option ids; "not sure" as null', () async {
      await repository.questions(child);
      await repository.recordAnswer(
        studentId: 's1',
        questionId: 'q1',
        chosenIndex: 1,
      );
      await repository.recordAnswer(studentId: 's1', questionId: 'q1');
      final bodies = adapter.requests
          .where((r) => r.path.endsWith('/answers'))
          .map((r) => r.data)
          .toList();
      expect(bodies, [
        {'questionId': 'q1', 'optionId': 'b'},
        {'questionId': 'q1', 'optionId': null},
      ]);
    });

    test('starting point completes the open check and maps levels', () async {
      await repository.questions(child);
      final point = await repository.startingPoint('s1');
      expect(adapter.requests.last.path, '$base/chk1/complete');
      expect(point.subjects.map((s) => s.level), [
        SubjectLevel.practising,
        SubjectLevel.improving,
        SubjectLevel.needsSupport,
      ]);
      expect(point.subjects[0].percent, 0.6);
      expect(point.subjects[0].note, 'Work on: Decimals');
      expect(point.subjects[1].note, 'Strong: Food');
      expect(point.subjects[2].note, '');
      expect(point.planLessons, 2);
      expect(point.planMinutes, 30);
    });

    test('without a check in memory the latest result is read', () async {
      await repository.startingPoint('s1');
      expect(adapter.requests.single.path, '$base/result');
    });
  });

  group('typed tutor', () {
    const base = '/students/s1/tutor';
    Map<String, Object?> message(String id, String role, String text) => {
      'id': id,
      'role': role,
      'text': text,
      'board': [
        {
          'spans': [
            {'text': '3/12 = 1/', 'highlight': false},
            {'text': '4', 'highlight': true},
          ],
        },
      ],
      'citation': role == 'tutor' ? 'Maths · Fractions' : null,
      'notCovered': false,
      'createdAt': '2026-12-04T12:40:00.000Z',
    };

    late FakeHttpAdapter adapter;
    late TutorChatRepositoryImpl repository;
    Object? topic = {
      'chapterId': 'c1',
      'chapterName': 'Fractions',
      'subjectId': 'm',
      'subjectName': 'Maths',
      'tutorReady': true,
    };
    setUp(() {
      adapter = FakeHttpAdapter({
        'GET $base/chat/topics': (_) => (
          status: 200,
          body: {
            'items': [
              topic,
              {
                'chapterId': 'c2',
                'chapterName': 'Decimals',
                'subjectId': 'm',
                'subjectName': 'Maths',
                'tutorReady': false,
              },
            ],
          },
        ),
        'GET $base/chat': (_) => (
          status: 200,
          body: {
            'topic': topic,
            'messages': [
              message('m1', 'student', 'Simplify 3/12'),
              message('m2', 'tutor', 'Divide both by 3.'),
            ],
            'suggestions': ['Another one?'],
            'messagesLeftToday': 20,
          },
        ),
        'POST $base/chat': (o) => (o.data as Map)['text'] == 'limit'
            ? (
                status: 429,
                body: {
                  'code': 'CHAT_LIMIT_REACHED',
                  'message': 'That is all for today.',
                },
              )
            : (
                status: 201,
                body: {
                  'messages': [
                    message('m3', 'student', 'Why 3?'),
                    message('m4', 'tutor', '3 divides both.'),
                  ],
                  'suggestions': <String>[],
                  'messagesLeftToday': 19,
                  'safety': 'CONTINUE',
                },
              ),
        'GET $base/doubts': (_) => (
          status: 200,
          body: {
            'month': '2026-12',
            'totalThisMonth': 2,
            'subjectCounts': [
              {'subjectId': 'm', 'subjectName': 'Maths', 'count': 2},
            ],
            'recent': [
              {
                'id': 'd1',
                'question': 'Why 3?',
                'subjectName': 'Maths',
                'chapterId': 'c1',
                'chapterName': 'Fractions',
                'source': 'TUTOR_CHAT',
                'answered': true,
                'askedAt': '2026-12-04T12:40:00.000Z',
              },
              {
                'id': 'd2',
                'question': 'Simplify 3/12',
                'subjectName': 'Maths',
                'chapterId': 'c1',
                'chapterName': 'Fractions',
                'source': 'TUTOR_CHAT',
                'answered': true,
                'askedAt': '2026-12-03T12:40:00.000Z',
              },
            ],
          },
        ),
      });
      repository = TutorChatRepositoryImpl(client(adapter), () => 's1');
    });

    test('topics are tutor-ready chapters', () async {
      final topics = await repository.topics();
      expect(topics, const [
        ChatTopic(id: 'c1', subject: 'Maths', topic: 'Fractions'),
      ]);
    });

    test('thread maps roles, board spans and the server citation', () async {
      final thread = await repository.loadThread(
        topic: const ChatTopic(id: 'c1', subject: 'Maths', topic: 'Fractions'),
      );
      expect(adapter.requests.single.queryParameters, {'chapterId': 'c1'});
      expect(thread.topic.topic, 'Fractions');
      expect(thread.messages.map((m) => m.author), [
        ChatAuthor.child,
        ChatAuthor.tutor,
      ]);
      expect(thread.messages[0].citation, isNull);
      expect(
        thread.messages[1].citation,
        const ChatCitation('Maths · Fractions'),
      );
      expect(thread.messages[1].board.single.spans[1].highlight, isTrue);
      expect(thread.suggestions, ['Another one?']);
    });

    test('no topic is a failure, not invented text', () async {
      topic = null;
      addTearDown(
        () => topic = {
          'chapterId': 'c1',
          'chapterName': 'Fractions',
          'subjectId': 'm',
          'subjectName': 'Maths',
          'tutorReady': true,
        },
      );
      await expectLater(
        repository.loadThread(),
        throwsA(isA<Failure>().having((f) => f.code, 'code', 'NO_TOPIC')),
      );
    });

    test(
      'the cubit shows the child message once and the server limit message',
      () async {
        final cubit = TutorChatCubit(repository);
        addTearDown(cubit.close);
        await cubit.load();
        await cubit.send('Why 3?');
        expect(cubit.state.messages.map((m) => m.text), [
          'Simplify 3/12',
          'Divide both by 3.',
          'Why 3?',
          '3 divides both.',
        ]);
        expect(adapter.requests.last.data, {
          'chapterId': 'c1',
          'text': 'Why 3?',
        });

        await cubit.send('limit');
        expect(cubit.state.actionFailure?.code, 'CHAT_LIMIT_REACHED');
        expect(cubit.state.actionFailure?.message, 'That is all for today.');
      },
    );

    test('doubts map counts and sources', () async {
      final history = await repository.doubtHistory();
      expect(history.totalThisMonth, 2);
      expect(history.allAnswered, isTrue);
      expect(history.subjectCounts, {'Maths': 2});
      expect(history.recent.map((d) => d.source), [
        DoubtSource.tutor,
        DoubtSource.tutor,
      ]);
    });
  });

  group('child account', () {
    const base = '/students/s1';
    late FakeHttpAdapter adapter;
    late StudentAccountRepositoryImpl repository;
    setUp(() {
      adapter = FakeHttpAdapter({
        'GET $base/account': (_) => (
          status: 200,
          body: {
            'studentId': 's1',
            'name': 'Aarav Sharma',
            'grade': 6,
            'board': {'id': 'b1', 'code': 'CBSE', 'name': 'CBSE'},
            'language': 'hi',
            'streakDays': 4,
            'month': '2026-12',
            'minutesThisMonth': 135,
            'topicsMastered': null,
            'badges': <Object>[],
            'interests': ['Cricket', 'Origami'],
            'dailyGoalMinutes': 30,
            'dailyGoalIsDefault': true,
            'tutorVoice': false,
            'siblings': ['Anya'],
          },
        ),
        'GET $base/preferences': (_) => (
          status: 200,
          body: {
            'interests': ['Cricket', 'Origami'],
            'subjectFeelings': [
              {'subjectId': 'sub-m', 'feeling': 'LOVE'},
              {'subjectId': 'sub-h', 'feeling': 'TOUGH'},
            ],
            'tutorVoice': true,
          },
        ),
        'PUT $base/preferences': (o) => (status: 200, body: o.data),
        'GET $base/library/subjects': (_) => (
          status: 200,
          body: {
            'subjects': [
              {'id': 'sub-m', 'name': 'Mathematics'},
              {'id': 'sub-e', 'name': 'English'},
            ],
          },
        ),
        'GET /setup-options': (_) => (
          status: 200,
          body: {
            'boards': <Object>[],
            'languages': <Object>[],
            'interests': [
              {'label': 'Cricket', 'emoji': '🏏'},
              {'label': 'Space', 'emoji': '🚀'},
            ],
          },
        ),
      });
      final api = client(adapter);
      repository = StudentAccountRepositoryImpl(
        api,
        SetupOptionsRepositoryImpl(api),
      );
    });

    test('profile maps real data; no badges and no mastered count', () async {
      final profile = await repository.profile('s1');
      expect(profile.fullName, 'Aarav Sharma');
      expect(profile.classLine, 'Class 6 · CBSE · Hindi medium');
      expect(profile.streakDays, 4);
      expect(profile.hoursThisMonth, 2);
      expect(profile.mastered, isNull);
      expect(profile.badges, isEmpty);
      expect(profile.interests.map((i) => (i.label, i.emoji)), [
        ('Cricket', '🏏'),
        ('Origami', null),
      ]);
      expect(profile.tutorLanguage, 'Hindi');
      expect(profile.dailyGoal, '30 min');
      expect(profile.tutorVoice, isFalse);
      expect(profile.otherChildren, ['Anya']);
    });

    // Notifications moved to the Full Step 5 inbox (test/features/full_step5_test.dart).
    test('achievements are not available', () async {
      await expectLater(
        repository.achievements('s1'),
        throwsA(StudentAccountRepositoryImpl.notAvailable),
      );
    });

    test(
      'interests: options, kept extras and feelings by subject id',
      () async {
        final settings = await repository.interests('s1');
        expect(settings.options.map((o) => o.label), [
          'Cricket',
          'Space',
          'Origami',
        ]);
        expect(settings.selected, {'Cricket', 'Origami'});
        expect(settings.subjects, const [
          SubjectPreference(
            subjectId: 'sub-m',
            subject: 'Mathematics',
            feeling: SubjectFeeling.love,
          ),
          SubjectPreference(
            subjectId: 'sub-e',
            subject: 'English',
            feeling: SubjectFeeling.none,
          ),
        ]);

        await repository.saveInterests(
          's1',
          settings.copyWith(
            selected: {'Space', 'Origami'},
            subjects: [
              settings.subjects[0].copyWith(SubjectFeeling.tough),
              settings.subjects[1],
            ],
          ),
        );
        final put = adapter.requests.last;
        expect(put.method, 'PUT');
        expect(put.data, {
          'interests': ['Space', 'Origami'],
          'subjectFeelings': [
            {'subjectId': 'sub-m', 'feeling': 'TOUGH'},
          ],
        });
      },
    );

    test('tutor voice is saved as a preference', () async {
      await repository.setTutorVoice('s1', enabled: true);
      expect(adapter.requests.last.data, {'tutorVoice': true});
    });
  });

  group('parent reports', () {
    late FakeHttpAdapter adapter;
    late ReportsRepositoryImpl repository;
    setUp(() {
      adapter = FakeHttpAdapter({
        'GET /parents/me/reports': (_) => (
          status: 200,
          body: {
            'child': {'id': 'c1', 'name': 'Aarav', 'grade': 6},
            'today': '2026-12-04',
            'dailyGoalMinutes': 30,
            'days': [
              {
                'date': '2026-12-04',
                'minutes': 40,
                'studied': true,
                'lessons': 1,
                'quizAverage': 80,
                'doubts': 2,
                'goalMet': true,
              },
              {
                'date': '2026-12-03',
                'minutes': 0,
                'studied': false,
                'lessons': 0,
                'quizAverage': null,
                'doubts': 0,
                'goalMet': false,
              },
            ],
            'latestWeek': {
              'id': '2026-11-23',
              'weekNumber': 48,
              'start': '2026-11-23',
              'end': '2026-11-29',
              'minutes': 95,
              'averageScore': null,
            },
          },
        ),
        'GET /parents/me/reports/weekly/2026-11-23': (_) => (
          status: 200,
          body: {
            'id': '2026-11-23',
            'child': {'id': 'c1', 'name': 'Aarav', 'grade': 6, 'board': 'CBSE'},
            'weekNumber': 48,
            'start': '2026-11-23',
            'end': '2026-11-29',
            'days': [
              for (var d = 23; d <= 29; d++)
                {'date': '2026-11-$d', 'minutes': d == 24 ? 45 : 0},
            ],
            'goalMinutesPerDay': 30,
            'averageScore': 70,
            'scoreChange': null,
            'scores': [
              {
                'title': 'Fractions quiz',
                'percent': 70,
                'submittedAt': '2026-11-24T10:00:00.000Z',
              },
            ],
            'concepts': [
              {
                'topicId': 't1',
                'name': 'Decimals',
                'subject': 'Maths',
                'percent': 40,
                'status': 'NEEDS_SUPPORT',
              },
            ],
            'doubts': 3,
          },
        ),
      });
      repository = ReportsRepositoryImpl(client(adapter));
    });

    test('overview maps days and the latest week (no PDF yet)', () async {
      final overview = await repository.overview();
      expect(overview.childName, 'Aarav');
      expect(overview.grade, 6);
      expect(overview.days.first.date, DateTime(2026, 12, 4));
      expect(overview.days.first.quizPercent, 80);
      expect(overview.days.first.goalMet, isTrue);
      expect(overview.days.last.studied, isFalse);
      expect(overview.days.last.reminderSent, isFalse);
      final week = overview.latestWeek!;
      expect(week.avgScorePercent, isNull);
      expect(week.pdfAvailable, isFalse);
      expect(ParentReportsStrings.weekBannerLine(week), contains('avg –'));
    });

    test('weekly report asks for the same child and maps concepts', () async {
      await repository.overview();
      final report = await repository.weeklyReport('2026-11-23');
      expect(adapter.requests.last.queryParameters, {'childId': 'c1'});
      expect(report.board, 'CBSE');
      expect(report.days, hasLength(7));
      expect(report.activeDays, 1);
      expect(
        report.scores.single,
        const TestScore(title: 'Fractions quiz', percent: 70),
      );
      expect(report.concepts.single.status, ConceptStatus.needsSupport);
      expect(report.scoreChangePercent, isNull);
      expect(ParentReportsStrings.avgScore(report), 'avg 70%');
      expect(report.pdfAvailable, isFalse);
    });
  });
}
