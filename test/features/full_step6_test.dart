import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:sahajpath_app/core/errors/failure.dart';
import 'package:sahajpath_app/core/network/api_client.dart';
import 'package:sahajpath_app/core/routing/routes.dart';
import 'package:sahajpath_app/core/state/load_state.dart';
import 'package:sahajpath_app/features/notifications/presentation/notification_target.dart';
import 'package:sahajpath_app/features/parent_dashboard/data/repositories/parent_dashboard_repository_impl.dart';
import 'package:sahajpath_app/features/parent_reports/data/repositories/mock_reports_repository.dart';
import 'package:sahajpath_app/features/parent_reports/data/repositories/reports_repository_impl.dart';
import 'package:sahajpath_app/features/parent_reports/domain/entities/report_entities.dart';
import 'package:sahajpath_app/features/parent_reports/presentation/bloc/reports_cubits.dart';
import 'package:sahajpath_app/features/parent_reports/presentation/parent_reports_strings.dart';
import 'package:sahajpath_app/features/parent_settings/data/repositories/parent_settings_repository_impl.dart';
import 'package:sahajpath_app/features/parent_settings/domain/entities/parent_settings_entities.dart';
import 'package:sahajpath_app/features/student_profile/data/repositories/mock_student_repository.dart';
import 'package:sahajpath_app/features/student_profile/domain/repositories/student_repository.dart';
import 'package:sahajpath_app/features/student_profile/domain/usecases/student_usecases.dart';

import '../support/fake_http.dart';

class _Students extends Mock implements StudentRepository {}

/// Full Step 6 in the app: stored parent reports and report settings
/// (docs/API_DOCUMENTATION.md, "Full Step 6").
void main() {
  ApiClient client(FakeHttpAdapter adapter) => ApiClient(
    baseUrl: 'http://test/api/v1',
    dio: Dio()..httpClientAdapter = adapter,
    readToken: () async => 't',
    onUnauthorized: () {},
  );

  Map<String, dynamic> daily({
    String id = 'r-day',
    String period = '2026-12-03',
    String tipSource = 'AI',
  }) => {
    'id': id,
    'studentId': 's1',
    'type': 'DAILY',
    'period': period,
    'data': {
      'child': {'id': 's1', 'name': 'Aarav', 'grade': 6},
      'date': period,
      'minutes': 40,
      'goalMinutes': 30,
      'goalMet': true,
      'lessons': 2,
      'doubts': 1,
      'chapters': ['Light', 'Fractions'],
      'results': [
        {
          'title': 'Light quiz',
          'type': 'QUIZ',
          'percent': 80,
          'submittedAt': '2026-12-03T12:00:00.000Z',
        },
        {
          'title': 'Fractions practice',
          'type': 'PRACTICE',
          'percent': 61,
          'submittedAt': '2026-12-03T13:00:00.000Z',
        },
      ],
      'homework': {'completed': 1, 'open': 2, 'overdue': 1},
      'weakTopics': ['Decimals'],
    },
    'tip': '  Ask Aarav about mirrors.  ',
    'tipSource': tipSource,
    'pdfAvailable': false,
    'createdAt': '2026-12-03T14:00:00.000Z',
  };

  final weekly = {
    'id': 'r-week',
    'studentId': 's1',
    'type': 'WEEKLY',
    'period': '2026-11-23',
    'data': {
      'id': '2026-11-23',
      'child': {'id': 's1', 'name': 'Aarav', 'grade': 6, 'board': 'CBSE'},
      'weekNumber': 48,
      'start': '2026-11-23',
      'end': '2026-11-29',
      'days': [
        for (var d = 23; d <= 29; d++) {'date': '2026-11-$d', 'minutes': 20},
      ],
      'goalMinutesPerDay': 30,
      'averageScore': 70,
      'scoreChange': -5,
      'scores': [
        {'title': 'Quiz', 'percent': 70, 'submittedAt': '2026-11-24T10:00:00Z'},
      ],
      'concepts': [
        {
          'topicId': 't1',
          'name': 'Decimals',
          'subject': 'Maths',
          'status': 'NEEDS_SUPPORT',
        },
      ],
      'doubts': 3,
      'totalMinutes': 140,
      'homework': {'completed': 3, 'open': 0, 'overdue': 0},
      'weakTopics': ['Decimals', 'Sandhi'],
    },
    'tip': 'Keep going.',
    'tipSource': 'RULE',
    'pdfAvailable': true,
    'createdAt': '2026-11-29T14:00:00.000Z',
  };

  group('stored reports repository', () {
    test('history sends child/type/limit and parses both kinds, '
        'skipping broken items', () async {
      final adapter = FakeHttpAdapter({
        'GET /parents/me/reports/history': (_) => (
          status: 200,
          body: {
            'items': [
              daily(),
              weekly,
              {'id': 'broken', 'type': 'MONTHLY'},
            ],
            'nextBefore': '2026-11-29T14:00:00.000Z',
          },
        ),
      });
      final repo = ReportsRepositoryImpl(client(adapter));
      final page = await repo.history(
        childId: 's1',
        type: StoredReportType.daily,
        before: DateTime.utc(2026, 12, 4),
      );
      expect(adapter.requests.single.queryParameters, {
        'childId': 's1',
        'type': 'DAILY',
        'before': '2026-12-04T00:00:00.000Z',
        'limit': 20,
      });
      expect(page.items.map((r) => r.id), ['r-day', 'r-week']);
      expect(page.nextBefore, DateTime.utc(2026, 11, 29, 14));

      final d = page.items.first;
      expect(d.type, StoredReportType.daily);
      expect(d.tip, 'Ask Aarav about mirrors.');
      expect(d.tipSource, ReportTipSource.ai);
      expect(
        d.homework,
        const HomeworkCounts(completed: 1, open: 2, overdue: 1),
      );
      expect(d.weakTopics, ['Decimals']);
      expect(d.daily!.date, DateTime(2026, 12, 3));
      expect(d.daily!.chapters, ['Light', 'Fractions']);
      expect(d.daily!.averagePercent, 71);
      expect(d.weekly, isNull);
      expect(
        ParentReportsStrings.savedLine(d),
        '40 m of 30 m · avg 71% · goal met 🎉',
      );

      final w = page.items.last;
      expect(w.type, StoredReportType.weekly);
      expect(w.pdfAvailable, isTrue);
      expect(w.tipSource, ReportTipSource.rule);
      expect(w.weekly!.weekNumber, 48);
      expect(w.weekly!.studyMinutes, 140);
      expect(w.weekly!.board, 'CBSE');
      expect(w.weakTopics, ['Decimals', 'Sandhi']);
      expect(w.daily, isNull);
      expect(
        ParentReportsStrings.savedWeeklyTitle(w),
        'Week 48 report · 23–29 Nov',
      );
    });

    test('detail and pdf-url; 404 while there is no PDF', () async {
      var pdfExists = false;
      final adapter = FakeHttpAdapter({
        'GET /parents/me/reports/r-week': (_) => (status: 200, body: weekly),
        'GET /parents/me/reports/r-week/pdf-url': (_) => pdfExists
            ? (
                status: 200,
                body: {
                  'url': 'https://files.test/r.pdf?sig=1',
                  'expiresAt': '2026-11-29T14:10:00.000Z',
                },
              )
            : (
                status: 404,
                body: {
                  'code': 'NOT_FOUND',
                  'message': 'No PDF for this report.',
                },
              ),
      });
      final repo = ReportsRepositoryImpl(client(adapter));
      expect((await repo.report('r-week')).weekly!.id, '2026-11-23');
      await expectLater(
        repo.pdfUrl('r-week'),
        throwsA(
          isA<Failure>()
              .having((f) => f.statusCode, 'status', 404)
              .having((f) => f.code, 'code', 'NOT_FOUND'),
        ),
      );
      pdfExists = true;
      final link = await repo.pdfUrl('r-week');
      expect(link.url, 'https://files.test/r.pdf?sig=1');
      expect(link.expiresAt!.toUtc(), DateTime.utc(2026, 11, 29, 14, 10));
    });

    test('overview and weekly view pass the chosen child', () async {
      final adapter = FakeHttpAdapter({
        'GET /parents/me/reports': (o) => (
          status: 200,
          body: {
            'child': {
              'id': o.queryParameters['childId'] ?? 's1',
              'name': 'A',
              'grade': 6,
            },
            'today': '2026-12-04',
            'dailyGoalMinutes': 30,
            'days': [],
            'latestWeek': null,
          },
        ),
        'GET /parents/me/reports/weekly/2026-11-23': (_) =>
            (status: 200, body: weekly['data']),
      });
      final repo = ReportsRepositoryImpl(client(adapter));
      final overview = await repo.overview(childId: 's2');
      expect(overview.childId, 's2');
      await repo.weeklyReport('2026-11-23');
      expect(adapter.requests.map((r) => r.queryParameters['childId']), [
        's2',
        's2',
      ]);
    });
  });

  group('parent dashboard uses the stored daily report', () {
    test('daily report and evening summary', () async {
      final adapter = FakeHttpAdapter({
        'GET /parents/me/reports/history': (o) => (
          status: 200,
          body: {
            'items': [daily()],
            'nextBefore': null,
          },
        ),
        'GET /parents/me/dashboard': (_) => (
          status: 200,
          body: {
            'generatedAt': '2026-12-04T10:00:00.000Z',
            'children': [
              {
                'student': {'id': 's1', 'name': 'Aarav', 'grade': 6},
              },
            ],
          },
        ),
      });
      final repo = ParentDashboardRepositoryImpl(client(adapter), _Students());
      final report = await repo.dailyReport('s1', DateTime(2026, 12, 3));
      expect(adapter.requests.first.queryParameters, {
        'childId': 's1',
        'type': 'DAILY',
        'limit': 20,
      });
      expect(report.studiedMinutes, 40);
      expect(report.goalMinutes, 30);
      expect(report.quizScorePercent, 71);
      expect(report.doubts, 1);
      expect(report.learnt.map((l) => l.title), [
        'Light',
        'Fractions',
        'Light quiz',
        'Fractions practice',
      ]);
      expect(report.tip, 'Ask Aarav about mirrors.');
      expect(report.sentAtLabel, isNotEmpty);

      final summary = await repo.eveningSummary();
      expect(summary.reportId, 'r-day');
      expect(summary.sentAt, DateTime.utc(2026, 12, 3, 14).toLocal());
    });
  });

  group('notification routes', () {
    test('/parent/reports/:id opens the stored report', () {
      expect(notificationTarget('/parent/reports/abc-123'), (
        location: Routes.storedReport('abc-123'),
        push: true,
      ));
      expect(Routes.storedReport('abc-123'), '/parent/report/saved/abc-123');
      expect(notificationTarget('/parent/reports'), (
        location: Routes.parentReports,
        push: false,
      ));
      expect(notificationTarget('/parent/reports/a/b'), isNull);
      expect(
        NotificationStrings.actionFor('/parent/reports/abc-123'),
        NotificationStrings.viewReport,
      );
      expect(
        NotificationStrings.actionFor('/parent/reports'),
        NotificationStrings.viewReport,
      );
    });
  });

  group('reports tab', () {
    test('child switcher: chooses a child and reloads its reports', () async {
      final cubit = ReportsOverviewCubit(
        MockReportsRepository(),
        ListStudents(MockStudentRepository()),
      );
      await cubit.load();
      var data = cubit.state.data!;
      expect(data.showChildSwitcher, isTrue);
      expect(data.children.map((c) => c.name), ['Aarav', 'Anya']);
      expect(data.selectedChildId, DemoStudents.aarav.id);
      expect(data.overview.childName, 'Aarav');
      expect(data.history!.map((r) => r.id), [
        MockReportsRepository.storedDailyId,
        MockReportsRepository.storedWeeklyId,
      ]);

      await cubit.selectChild(DemoStudents.anya.id);
      data = cubit.state.data!;
      expect(data.selectedChildId, DemoStudents.anya.id);
      expect(data.overview.childName, 'Anya');
      expect(data.history!.map((r) => r.id), [
        MockReportsRepository.anyaDailyId,
      ]);

      // The choice survives a reload (pull to refresh).
      await cubit.load();
      expect(cubit.state.data!.selectedChildId, DemoStudents.anya.id);
    });

    test('one child: no switcher; filter reloads the history', () async {
      final cubit = ReportsOverviewCubit(
        MockReportsRepository(),
        ListStudents(MockStudentRepository(seed: const [DemoStudents.aarav])),
      );
      await cubit.load();
      expect(cubit.state.data!.showChildSwitcher, isFalse);
      await cubit.setFilter(ReportFilter.weekly);
      expect(cubit.state.status, LoadStatus.success);
      expect(cubit.state.data!.filter, ReportFilter.weekly);
      expect(cubit.state.data!.history!.map((r) => r.type), [
        StoredReportType.weekly,
      ]);
    });

    test('stored report cubit: PDF link fails with 404 in demo mode', () async {
      final cubit = StoredReportCubit(
        MockReportsRepository(),
        MockReportsRepository.storedWeeklyId,
      );
      await cubit.load();
      expect(cubit.state.data!.weekly!.weekNumber, 47);
      expect(cubit.state.data!.pdfAvailable, isFalse);
      final result = await cubit.pdfLink();
      expect(result.link, isNull);
      expect(result.failure!.statusCode, 404);
    });
  });

  group('report preferences', () {
    final prefs = {
      'reportTime': '20:15',
      'weeklyDay': 6,
      'pushEnabled': false,
      'inAppEnabled': true,
      'quietStartHour': 22,
      'quietEndHour': 6,
      'children': [
        {
          'studentId': 's1',
          'name': 'Aarav',
          'dailyGoalMinutes': 45,
          'studyDays': [5, 1, 3],
          'studyTime': '17:30',
        },
        {
          'studentId': 's2',
          'name': 'Anya',
          'dailyGoalMinutes': null,
          'studyDays': [],
          'studyTime': null,
        },
      ],
    };

    test('round trip: GET parses, PUT sends only the change', () async {
      final adapter = FakeHttpAdapter({
        'GET /parents/me': (_) =>
            (status: 200, body: {'name': 'Neha', 'phone': '+919876543210'}),
        'GET /parents/me/preferences': (_) => (status: 200, body: prefs),
        'PUT /parents/me/preferences': (_) => (status: 200, body: prefs),
      });
      final repo = ParentSettingsRepositoryImpl(client(adapter));
      final settings = await repo.settings();
      final r = settings.reports;
      expect((r.reportHour, r.reportMinute, r.weeklyDay), (20, 15, 6));
      expect((r.pushEnabled, r.inAppEnabled), (false, true));
      expect((r.quietStartHour, r.quietEndHour), (22, 6));
      final aarav = settings.schedules.first;
      expect(aarav.dailyGoalMinutes, 45);
      expect(aarav.studyDays, [1, 3, 5]);
      expect((aarav.studyHour, aarav.studyMinute), (17, 30));
      expect(settings.schedules.last.hasTime, isFalse);
      expect(settings.schedules.last.dailyGoalMinutes, isNull);

      await repo.updatePreferences(
        const PreferencesUpdate(
          reportHour: 7,
          reportMinute: 5,
          pushEnabled: true,
          children: [
            ChildScheduleUpdate(
              studentId: 's1',
              dailyGoalMinutes: 60,
              studyDays: [1, 2],
              studyHour: 16,
              studyMinute: 0,
            ),
            ChildScheduleUpdate(
              studentId: 's2',
              studyDays: [],
              clearStudyTime: true,
            ),
          ],
        ),
      );
      expect(adapter.requests.last.data, {
        'reportTime': '07:05',
        'pushEnabled': true,
        'children': [
          {
            'studentId': 's1',
            'dailyGoalMinutes': 60,
            'studyDays': [1, 2],
            'studyTime': '16:00',
          },
          {'studentId': 's2', 'studyDays': [], 'studyTime': null},
        ],
      });
    });

    test('missing values fall back to the server defaults', () {
      final p = ParentSettingsRepositoryImpl.parsePreferences({});
      expect(p.reports, ReportPreferences.defaults);
      expect(p.children, isEmpty);
    });

    test('a 400 from the server reaches the caller', () async {
      final adapter = FakeHttpAdapter({
        'PUT /parents/me/preferences': (_) => (
          status: 400,
          body: {
            'code': 'VALIDATION_ERROR',
            'message': 'dailyGoalMinutes must not be greater than 240',
          },
        ),
      });
      final repo = ParentSettingsRepositoryImpl(client(adapter));
      await expectLater(
        repo.updatePreferences(
          const PreferencesUpdate(
            children: [
              ChildScheduleUpdate(studentId: 's1', dailyGoalMinutes: 999),
            ],
          ),
        ),
        throwsA(isA<Failure>().having((f) => f.statusCode, 'status', 400)),
      );
    });
  });
}
