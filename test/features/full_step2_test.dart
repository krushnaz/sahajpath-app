import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sahajpath_app/app/break_reminder/break_reminder.dart';
import 'package:sahajpath_app/core/network/api_client.dart';
import 'package:sahajpath_app/features/progress/data/repositories/progress_repository_impl.dart';
import 'package:sahajpath_app/features/progress/domain/entities/progress_entities.dart';
import 'package:sahajpath_app/features/progress/presentation/progress_strings.dart';
import 'package:sahajpath_app/features/student_home/data/repositories/home_repository_impl.dart';
import 'package:sahajpath_app/features/student_home/domain/entities/home_overview.dart'
    as home;

import '../support/fake_http.dart';

/// Full Step 2 learning intelligence in the app (docs/API_DOCUMENTATION.md, "Full Step 2").
void main() {
  ApiClient client(FakeHttpAdapter adapter) => ApiClient(
    baseUrl: 'http://test/api/v1',
    dio: Dio()..httpClientAdapter = adapter,
    readToken: () async => 't',
    onUnauthorized: () {},
  );

  const base = '/students/s1';

  Map<String, dynamic> topic(
    String id,
    String state, {
    String subjectId = 'sci',
    String chapterId = 'c1',
    String chapterName = 'Light',
    int graded = 0,
    int score = 0,
    bool revisionDue = false,
  }) => {
    'topicId': id,
    'topicName': 'Topic $id',
    'chapterId': chapterId,
    'chapterName': chapterName,
    'subjectId': subjectId,
    'subjectName': 'Science',
    'state': state,
    'score': score,
    'gradedCount': graded,
    'lastPercent': null,
    'lastActivityAt': null,
    'nextReviewAt': null,
    'revisionDue': revisionDue,
  };

  final nextItem = {
    'kind': 'REVISION',
    'topicId': 't1',
    'topicName': 'Fractions',
    'chapterId': 'c9',
    'chapterName': 'Fractions',
    'subjectId': 'm',
    'subjectName': 'Maths',
    'practiceSetId': 'ps1',
    'lessonId': 'l1',
    'minutes': 8,
    'reasonCode': 'REVISION',
    'reason': 'Time to revise Fractions',
  };
  final lessonItem = {
    ...nextItem,
    'kind': 'CONTINUE_LESSON',
    'topicId': 't2',
    'topicName': 'Shadows',
    'subjectName': 'Science',
    'practiceSetId': null,
    'lessonId': 'l2',
    'minutes': 10,
    'reason': 'Carry on with Shadows',
  };
  final plan = {
    'today': '2026-12-04',
    'goalMinutes': 60,
    'doneMinutes': 15,
    'plannedMinutes': 18,
    'breakAfterMinutes': 20,
    'items': [nextItem, lessonItem],
  };

  group('progress', () {
    final progress = {
      'today': '2026-12-04',
      'streakDays': 3,
      'minutesThisWeek': 40,
      'totalMinutes': 200,
      'averageScore': 70,
      'weekly': [
        {'date': '2026-12-04', 'minutes': 40},
      ],
      'subjects': [
        {'id': 'sci', 'name': 'Science', 'attemptsCount': 2},
        {'id': 'm', 'name': 'Maths', 'attemptsCount': 1},
        {'id': 'e', 'name': 'English', 'attemptsCount': 0},
      ],
    };
    final studyTime = {
      'month': '2026-12',
      'daysInMonth': 31,
      'dayOfMonth': 4,
      'goalMinutes': 1800,
      'doneMinutes': 150,
      'dailyPaceMinutes': 59,
      'onTrack': false,
      'days': [],
      'dailyGoalMinutes': 60,
    };
    final touched = {
      'subjectId': null,
      'counts': {},
      'topics': [
        topic('a', 'PRACTISING'),
        topic('b', 'PRACTISING'),
        topic('c', 'MASTERED'),
        topic('d', 'LEARNING', subjectId: 'm'),
        topic('e', 'NEEDS_SUPPORT', subjectId: 'm'),
      ],
      'strengths': [],
      'weakTopics': [],
      'revisionDue': [],
    };

    test('overview: monthly goal from /study-time, levels from /mastery', () async {
      final adapter = FakeHttpAdapter({
        'GET $base/progress': (_) => (status: 200, body: progress),
        'GET $base/study-time': (_) => (status: 200, body: studyTime),
        'GET $base/mastery': (_) => (status: 200, body: touched),
      });
      final data = await ProgressRepositoryImpl(
        client(adapter),
        () => 's1',
      ).overview();
      expect(data.goalMonth, 'December');
      expect(data.goalHours, 30);
      expect(data.doneHours, 2);
      expect(data.dailyPaceMinutes, 59);
      expect(data.onTrack, isFalse);
      final levels = {for (final s in data.subjects) s.id: s.level};
      expect(levels, {
        'sci': MasteryLevel.practising, // majority
        'm': MasteryLevel.needsSupport, // tie → weaker
        'e': MasteryLevel.notStarted, // nothing touched
      });
    });

    test('overview still renders when the Step 2 calls fail', () async {
      final adapter = FakeHttpAdapter({
        'GET $base/progress': (_) => (status: 200, body: progress),
        'GET $base/study-time': (_) => (
          status: 500,
          body: {'message': 'boom'},
        ),
      });
      final data = await ProgressRepositoryImpl(
        client(adapter),
        () => 's1',
      ).overview();
      expect(data.goalHours, 0); // goal card hidden
      expect(data.subjects.first.level, isNull); // attempts, level unknown
      expect(data.subjects.last.level, MasteryLevel.notStarted);
    });

    test('concepts: grouped by chapter, counts and notes', () async {
      final adapter = FakeHttpAdapter({
        'GET $base/mastery': (o) => (
          status: 200,
          body: {
            'subjectId': o.queryParameters['subjectId'],
            'counts': {
              'NOT_STARTED': 1,
              'LEARNING': 0,
              'PRACTISING': 1,
              'NEEDS_SUPPORT': 0,
              'IMPROVING': 0,
              'MASTERED': 1,
            },
            'topics': [
              topic('a', 'MASTERED', graded: 2, score: 90, revisionDue: true),
              topic('b', 'PRACTISING', graded: 1, score: 65),
              topic('c', 'NOT_STARTED', chapterId: 'c2', chapterName: 'Food'),
            ],
          },
        ),
      });
      final data = await ProgressRepositoryImpl(
        client(adapter),
        () => 's1',
        classLabel: () => 'Class 6 · CBSE',
      ).concepts('sci');
      expect(adapter.requests.single.queryParameters, {'subjectId': 'sci'});
      expect(data.subjectId, 'sci');
      expect(data.subjectName, 'Science');
      expect(data.classLabel, 'Class 6 · CBSE');
      expect(data.total, 3);
      expect(data.counts[MasteryLevel.mastered], 1);
      expect(data.chapters.map((c) => c.title), ['Light', 'Food']);
      final a = data.chapters.first.concepts.first;
      expect(a.level, MasteryLevel.mastered);
      expect(a.percent, 90);
      expect(a.revisionDue, isTrue);
      expect(ProgressStrings.conceptNote(a), 'Time to revise');
      final c = data.chapters.last.concepts.single;
      expect(c.percent, isNull); // never graded: no score shown
      expect(ProgressStrings.conceptNote(c), 'Not started yet');
    });

    test('today plan: minutes against the daily goal, targets kept', () async {
      final adapter = FakeHttpAdapter({
        'GET $base/plan/today': (_) => (status: 200, body: plan),
      });
      final data = await ProgressRepositoryImpl(
        client(adapter),
        () => 's1',
      ).todayPlan();
      expect(data.date, DateTime(2026, 12, 4));
      expect(data.goalMinutes, 60);
      expect(data.studiedToday, const Duration(minutes: 15));
      expect(data.minutesLeft, 45);
      expect(data.percent, 25);
      expect(data.breakAfterMinutes, 20);
      expect(data.total, 2);
      final first = data.items.first;
      expect(first.kind, PlanItemKind.revision);
      expect(first.title, 'Fractions');
      expect(first.detail, 'Time to revise Fractions · Maths');
      expect(first.durationLabel, '8 min');
      expect(first.practiceSetId, 'ps1');
      expect(data.items.last.kind, PlanItemKind.video);
      expect(data.items.last.lessonId, 'l2');
      expect(
        data.items.every((i) => i.state == PlanItemState.upcoming),
        isTrue,
      );
    });

    test('state and subject-level rules', () {
      expect(
        ProgressRepositoryImpl.masteryLevel('IMPROVING'),
        MasteryLevel.improving,
      );
      expect(
        ProgressRepositoryImpl.masteryLevel('SOMETHING_NEW'),
        MasteryLevel.notStarted,
      );
      expect(
        ProgressRepositoryImpl.subjectLevel(const []),
        MasteryLevel.notStarted,
      );
      expect(
        ProgressRepositoryImpl.subjectLevel(const [
          MasteryLevel.notStarted,
          MasteryLevel.notStarted,
          MasteryLevel.learning,
        ]),
        MasteryLevel.learning,
      );
      expect(
        ProgressRepositoryImpl.subjectLevel(const [
          MasteryLevel.mastered,
          MasteryLevel.improving,
        ]),
        MasteryLevel.improving,
      );
      expect(ProgressRepositoryImpl.monthName('2026-13'), '');
    });
  });

  group('home', () {
    final homeBody = {
      'streakDays': 2,
      'todayMinutes': 15,
      'dailyGoalMinutes': 60,
      'subjects': [],
      'suggestedPractice': [],
    };

    test('plan from /plan/today and up next from /next', () async {
      final adapter = FakeHttpAdapter({
        'GET $base/home': (_) => (status: 200, body: homeBody),
        'GET $base/plan/today': (_) => (status: 200, body: plan),
        'GET $base/next': (_) => (
          status: 200,
          body: {
            'next': nextItem,
            'items': [nextItem],
          },
        ),
      });
      final data = await HomeRepositoryImpl(client(adapter)).overview('s1');
      expect(data.plan.items, hasLength(2));
      expect(data.plan.goalMinutes, 60);
      expect(data.plan.progress, 0.25);
      expect(data.plan.minutesLeft, 45);
      final row = data.plan.items.first;
      expect(row.kind, home.PlanItemKind.practice);
      expect(row.status, home.PlanItemStatus.upcoming);
      expect(row.practiceSetId, 'ps1');
      expect(row.reason, 'Time to revise Fractions');
      expect(row.minutes, 8);
      expect(data.plan.items.last.kind, home.PlanItemKind.video);
      final next = data.upNext!;
      expect(next.kind, home.UpNextKind.revision);
      expect(next.topic, 'Fractions');
      expect(next.subject, 'Maths');
      expect(next.practiceSetId, 'ps1');
      expect(next.lessonId, 'l1');
      expect(next.reason, 'Time to revise Fractions');
    });

    test('no suggestion, or failing Step 2 calls, hide the cards', () async {
      final adapter = FakeHttpAdapter({
        'GET $base/home': (_) => (status: 200, body: homeBody),
        'GET $base/next': (_) => (
          status: 200,
          body: {'next': null, 'items': []},
        ),
      });
      final data = await HomeRepositoryImpl(client(adapter)).overview('s1');
      expect(data.upNext, isNull);
      expect(data.plan.items, isEmpty);
      expect(data.plan.minutesLeft, 45);
    });
  });

  group('break reminder', () {
    late DateTime now;
    late BreakReminder reminder;
    void advance(int minutes) => now = now.add(Duration(minutes: minutes));

    setUp(() {
      now = DateTime(2026, 12, 4, 10);
      reminder = BreakReminder(now: () => now);
    });

    test('due after 25 active minutes by default, then counts again', () {
      reminder.setActive(true);
      advance(24);
      expect(reminder.check(), isFalse);
      expect(reminder.timeUntilDue, const Duration(minutes: 1));
      advance(1);
      expect(reminder.check(), isTrue);
      expect(reminder.check(), isFalse); // reset once reported
      advance(25);
      expect(reminder.check(), isTrue);
    });

    test('short background pauses; more than 5 minutes resets', () {
      reminder.setActive(true);
      advance(20);
      reminder.setActive(false);
      expect(reminder.timeUntilDue, isNull);
      advance(4);
      reminder.setActive(true);
      expect(reminder.activeTime, const Duration(minutes: 20));
      advance(5);
      expect(reminder.check(), isTrue);

      advance(20);
      reminder.setActive(false);
      advance(6);
      reminder.setActive(true);
      expect(reminder.activeTime, Duration.zero);
      advance(24);
      expect(reminder.check(), isFalse);
    });

    test('inactive time never counts and never fires', () {
      reminder.setActive(false);
      advance(60);
      expect(reminder.check(), isFalse);
      expect(reminder.activeTime, Duration.zero);
    });

    test('server interval replaces the default; bad values are ignored', () {
      reminder
        ..setIntervalMinutes(0)
        ..setIntervalMinutes(null);
      expect(reminder.interval, BreakReminder.defaultInterval);
      reminder
        ..setIntervalMinutes(10)
        ..setActive(true);
      advance(10);
      expect(reminder.check(), isTrue);
    });
  });
}
