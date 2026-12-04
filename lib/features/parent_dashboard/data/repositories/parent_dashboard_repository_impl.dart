import 'package:intl/intl.dart';
import 'package:sahajpath_app/core/errors/failure.dart';
import 'package:sahajpath_app/core/network/api_client.dart';
import 'package:sahajpath_app/core/network/json_reader.dart';
import 'package:sahajpath_app/features/notifications/data/notification_inbox_repository_impl.dart';
import 'package:sahajpath_app/features/notifications/domain/inbox_notification.dart';
import 'package:sahajpath_app/features/notifications/presentation/notification_target.dart';
import 'package:sahajpath_app/features/parent_dashboard/domain/entities/parent_dashboard_entities.dart';
import 'package:sahajpath_app/features/parent_reports/data/repositories/reports_repository_impl.dart';
import 'package:sahajpath_app/features/parent_reports/domain/entities/report_entities.dart';
import 'package:sahajpath_app/features/parent_dashboard/domain/repositories/parent_dashboard_repository.dart';
import 'package:sahajpath_app/features/parent_dashboard/presentation/parent_dashboard_strings.dart';
import 'package:sahajpath_app/features/student_profile/domain/repositories/student_repository.dart';

/// Parent dashboard against the backend (docs/API_DOCUMENTATION.md, "Parent — /parents/me"):
///   GET /parents/me            -> { name, ... }
///   GET /parents/me/dashboard  -> { generatedAt, children: [ChildDashboard] }
///
/// Alerts are the parent's inbox (Full Step 5, `GET /me/notifications`, first 50, newest
/// first): server title/body as sent, read state on the server, `route` opened on tap.
/// The daily report and evening preview use the stored DAILY report (Full Step 6,
/// `GET /parents/me/reports/history?type=DAILY`) when there is one, else they are derived from
/// the dashboard. Reminders have no
/// endpoint and fail with `NOT_AVAILABLE`. The dashboard response is cached briefly so one
/// screen's calls share a request.
class ParentDashboardRepositoryImpl implements ParentDashboardRepository {
  ParentDashboardRepositoryImpl(
    this._api,
    this._students, {
    NotificationInboxRepository? inbox,
    DateTime Function()? now,
  }) : _inbox = inbox ?? NotificationInboxRepositoryImpl(_api),
       _now = now ?? DateTime.now;

  final ApiClient _api;
  final StudentRepository _students;
  final NotificationInboxRepository _inbox;
  final DateTime Function() _now;

  static const _cacheFor = Duration(seconds: 20);

  /// Backend default when the parent has not set a daily goal.
  static const defaultGoalMinutes = 30;

  Future<ParentDashboardData>? _pending;
  DateTime? _fetchedAt;

  static const notAvailable = Failure(
    code: 'NOT_AVAILABLE',
    message: 'Reminders are not available yet.',
  );

  Future<ParentDashboardData> _dashboard() {
    final fetchedAt = _fetchedAt;
    if (_pending != null &&
        fetchedAt != null &&
        _now().difference(fetchedAt) < _cacheFor) {
      return _pending!;
    }
    _fetchedAt = _now();
    final future = _api.get('/parents/me/dashboard').then(parse);
    _pending = future;
    future.catchError((Object _) {
      _pending = null;
      return ParentDashboardData(today: _now(), children: const []);
    });
    return future;
  }

  Future<ChildDashboardData> _child(String studentId) async {
    final data = await _dashboard();
    for (final c in data.children) {
      if (c.studentId == studentId) return c;
    }
    throw const Failure(
      code: 'NOT_FOUND',
      message: 'This profile is not on your account.',
      statusCode: 404,
    );
  }

  @override
  Future<String> parentFirstName() async {
    final data = Json.map(await _api.get('/parents/me'));
    final name = (Json.strOrNull(data, 'name') ?? '').trim();
    return name.isEmpty ? '' : name.split(RegExp(r'\s+')).first;
  }

  @override
  Future<DateTime> today() async => (await _dashboard()).today;

  Future<int> _goalMinutes(String studentId) async {
    try {
      final students = await _students.list();
      for (final s in students) {
        if (s.id == studentId) return s.dailyGoalMinutes ?? defaultGoalMinutes;
      }
    } on Failure {
      // The goal is decoration on the summary; fall back to the default.
    }
    return defaultGoalMinutes;
  }

  @override
  Future<ChildTodaySummary> todaySummary(String studentId) async {
    final child = await _child(studentId);
    final goal = await _goalMinutes(studentId);
    return child.toSummary(
      goalMinutes: goal,
      today: (await _dashboard()).today,
    );
  }

  @override
  Future<DailyReport> dailyReport(String studentId, DateTime date) async {
    final stored = await _storedDaily(studentId, date: date);
    if (stored != null) return fromStoredDaily(stored);
    final child = await _child(studentId);
    final today = (await _dashboard()).today;
    bool sameDay(DateTime a) =>
        a.year == date.year && a.month == date.month && a.day == date.day;
    final day = _istDay(date);
    final minutes = child.weekly
        .where((d) => sameDay(d.date))
        .fold<int>(0, (s, d) => s + d.minutes);
    final activity = child.recentActivity.where((a) => sameDay(_istDay(a.at)));
    final percents = [
      for (final a in activity)
        if (a.percent != null) a.percent!,
    ];
    return DailyReport(
      studentId: studentId,
      childName: child.name,
      date: day,
      sentAtLabel: '',
      studiedMinutes: sameDay(today) ? child.todayMinutes : minutes,
      goalMinutes: await _goalMinutes(studentId),
      quizScorePercent: percents.isEmpty
          ? null
          : (percents.reduce((a, b) => a + b) / percents.length).round(),
      // The dashboard has no per-day doubt count; only a stored report has one.
      doubts: null,
      learnt: [
        for (final a in activity)
          LearntItem(
            title: ParentDashboardStrings.activityTitle(a),
            detail: ParentDashboardStrings.activityDetail(a),
          ),
      ],
    );
  }

  @override
  Future<List<ParentAlert>> alerts() async {
    final page = await _inbox.list();
    final now = _now();
    return [for (final n in page.items) toAlert(n, now)];
  }

  /// Maps one inbox item to the Alerts card (public for tests). The kind only picks the tone
  /// and the Study/Scores filter; the server's words are shown as sent.
  static ParentAlert toAlert(InboxNotification n, DateTime now) {
    final kind = switch (n.kind) {
      'LOW_SCORE' => AlertKind.lowScore,
      'MISSED_DAYS' || 'INACTIVE' => AlertKind.missedDay,
      'HOMEWORK_DUE' || 'HOMEWORK_OVERDUE' => AlertKind.homework,
      _ => AlertKind.other,
    };
    return ParentAlert(
      id: n.id,
      kind: kind,
      category: kind == AlertKind.lowScore
          ? AlertCategory.scores
          : AlertCategory.study,
      studentId: n.studentId ?? '',
      title: n.title,
      body: n.body,
      timeLabel: NotificationStrings.timeLabel(n.createdAt, now),
      actionLabel: NotificationStrings.actionFor(n.route),
      read: n.read,
      route: n.route,
    );
  }

  @override
  Future<void> markAlertsRead() async {
    await _inbox.markAllRead();
  }

  @override
  Future<void> markAlertRead(String id) => _inbox.markRead(id);

  @override
  Future<void> remindChild(String studentId) async => throw notAvailable;

  @override
  Future<EveningSummary> eveningSummary() async {
    final data = await _dashboard();
    final child = data.children.firstOrNull;
    if (child == null) {
      throw const Failure(code: 'NOT_FOUND', message: 'Add a child first.');
    }
    final latest = child.recentActivity.firstOrNull;
    // The latest stored DAILY report (Full Step 6) is what the evening notification announces;
    // before the first one exists the preview is computed from the dashboard.
    final stored = await _storedDaily(child.studentId);
    final daily = stored?.daily;
    return EveningSummary(
      sentAt: stored?.createdAt ?? _now(),
      studentId: child.studentId,
      reportId: stored?.id,
      headline: ParentDashboardStrings.dayReady(child.name),
      body: daily != null
          ? ParentDashboardStrings.eveningBody(
              daily.minutes,
              daily.averagePercent,
            )
          : ParentDashboardStrings.eveningBody(
              child.todayMinutes,
              child.averageScore,
            ),
      secondaryTitle: latest == null
          ? ParentDashboardStrings.nothingYet
          : ParentDashboardStrings.activityTitle(latest),
      secondaryTime: latest == null
          ? ''
          : ParentDashboardStrings.clock(latest.at.toLocal()),
    );
  }

  /// The child's stored DAILY report for [date] (IST day), or the latest one without a date.
  /// Null when there is none or the history cannot be read (the caller falls back to the
  /// dashboard-derived view).
  Future<StoredReport?> _storedDaily(String studentId, {DateTime? date}) async {
    try {
      final page = ReportsRepositoryImpl.parseHistory(
        await _api.get(
          '/parents/me/reports/history',
          query: {
            'childId': studentId,
            'type': StoredReportType.daily.wire,
            'limit': date == null ? 1 : 20,
          },
        ),
      );
      if (date == null) return page.items.firstOrNull;
      final period = DateFormat('yyyy-MM-dd').format(date);
      return page.items.where((r) => r.period == period).firstOrNull;
    } on Failure {
      return null;
    }
  }

  /// Maps a stored DAILY report to the 8 PM daily report screen (public for tests). Chapters
  /// and results are what was learnt; the tip is the report's tip.
  static DailyReport fromStoredDaily(StoredReport report) {
    final d = report.daily!;
    return DailyReport(
      studentId: report.studentId,
      childName: d.childName,
      date: d.date,
      sentAtLabel: DateFormat('h:mm a').format(report.createdAt),
      studiedMinutes: d.minutes,
      goalMinutes: d.goalMinutes,
      quizScorePercent: d.averagePercent,
      doubts: d.doubts,
      learnt: [
        for (final chapter in d.chapters)
          LearntItem(title: chapter, detail: ParentDashboardStrings.chapter),
        for (final r in d.results)
          LearntItem(title: r.title, detail: '${r.percent}%'),
      ],
      tip: report.tip.isEmpty ? null : report.tip,
    );
  }

  /// Maps `GET /parents/me/dashboard` (public for tests).
  static ParentDashboardData parse(Object? body) {
    final data = Json.map(body, 'dashboard');
    final generated = Json.date(data, 'generatedAt');
    return ParentDashboardData(
      today: _istDay(generated ?? DateTime.now()),
      children: [
        for (final c in Json.list(data['children'], 'children')) _parseChild(c),
      ],
    );
  }

  static ChildDashboardData _parseChild(Map<String, dynamic> c) {
    final student = Json.map(c['student'], 'student');
    List<ConceptArea> areas(Object? value) => [
      for (final a in Json.list(value))
        ConceptArea(
          topic: Json.refName(a['topic']),
          subject: _nonEmpty(Json.refName(a['subject'])),
          chapter: _nonEmpty(Json.refName(a['chapter'])),
          percent: Json.integer(a, 'percent', 0),
        ),
    ];
    return ChildDashboardData(
      studentId: Json.str(student, 'id'),
      name: Json.strOrNull(student, 'name') ?? '',
      todayMinutes: Json.integer(c, 'todayMinutes', 0),
      weekMinutes: Json.integer(c, 'weekMinutes', 0),
      totalMinutes: Json.integer(c, 'totalMinutes', 0),
      weekly: [
        for (final d in Json.list(c['weekly']))
          if (DateTime.tryParse(Json.strOrNull(d, 'date') ?? '')
              case final date?)
            DayMinutes(date: date, minutes: Json.integer(d, 'minutes', 0)),
      ],
      streakDays: Json.integer(c, 'streakDays', 0),
      lastActiveAt: Json.date(c, 'lastActiveAt')?.toLocal(),
      averageScore: Json.intOrNull(c, 'averageScore'),
      attemptsCount: Json.integer(c, 'attemptsCount', 0),
      subjects: [
        for (final s in Json.list(c['subjects']))
          ChildSubjectProgress(
            id: Json.str(s, 'id'),
            name: Json.strOrNull(s, 'name') ?? '',
            minutes: Json.integer(s, 'minutes', 0),
            masteryPercent: Json.intOrNull(s, 'masteryPercent'),
            attemptsCount: Json.integer(s, 'attemptsCount', 0),
            completedChapters: Json.integer(s, 'completedChapters', 0),
            totalChapters: Json.integer(s, 'totalChapters', 0),
          ),
      ],
      recentActivity: [
        for (final a in Json.list(c['recentActivity']))
          if (Json.date(a, 'at') case final at?)
            ChildActivity(
              type: switch (Json.strOrNull(a, 'type')) {
                'PRACTICE' => ChildActivityType.practice,
                'TUTOR' => ChildActivityType.tutor,
                _ => ChildActivityType.lessonVideo,
              },
              at: at.toLocal(),
              title: Json.strOrNull(a, 'title'),
              subject: _nonEmpty(Json.refName(a['subject'])),
              chapter: _nonEmpty(Json.refName(a['chapter'])),
              topic: _nonEmpty(Json.refName(a['topic'])),
              minutes: Json.integer(a, 'minutes', 0),
              percent: Json.intOrNull(a, 'percent'),
              attemptId: Json.strOrNull(a, 'attemptId'),
            ),
      ],
      recentAttempts: [
        for (final a in Json.list(c['recentAttempts']))
          ChildAttempt(
            id: Json.str(a, 'id'),
            setId: Json.strOrNull(a, 'setId') ?? '',
            title: Json.strOrNull(a, 'title') ?? '',
            subject: _nonEmpty(Json.refName(a['subject'])),
            percent: Json.integer(a, 'percent', 0),
            submittedAt: Json.date(a, 'submittedAt')?.toLocal(),
          ),
      ],
      strongAreas: areas(c['strongAreas']),
      weakAreas: areas(c['weakAreas']),
      alerts: [
        for (final a in Json.list(c['alerts']))
          ChildAlert(
            code: switch (Json.strOrNull(a, 'code')) {
              'NO_ACTIVITY_YET' => ChildAlertCode.noActivityYet,
              'INACTIVE' => ChildAlertCode.inactive,
              'LOW_SCORE' => ChildAlertCode.lowScore,
              _ => ChildAlertCode.other,
            },
            warning: Json.strOrNull(a, 'severity') == 'WARNING',
            value: Json.intOrNull(a, 'value'),
          ),
      ],
    );
  }

  static String? _nonEmpty(String s) => s.isEmpty ? null : s;

  /// The calendar day in India for an instant (days are IST on the backend).
  static DateTime _istDay(DateTime t) {
    final ist = t.toUtc().add(const Duration(hours: 5, minutes: 30));
    return DateTime(ist.year, ist.month, ist.day);
  }
}

/// Parsed `GET /parents/me/dashboard`.
class ParentDashboardData {
  const ParentDashboardData({required this.today, required this.children});

  /// Today in IST (from `generatedAt`).
  final DateTime today;
  final List<ChildDashboardData> children;
}

class ChildDashboardData {
  const ChildDashboardData({
    required this.studentId,
    required this.name,
    required this.todayMinutes,
    required this.weekMinutes,
    required this.totalMinutes,
    required this.weekly,
    required this.streakDays,
    required this.lastActiveAt,
    required this.averageScore,
    required this.attemptsCount,
    required this.subjects,
    required this.recentActivity,
    required this.recentAttempts,
    required this.strongAreas,
    required this.weakAreas,
    required this.alerts,
  });

  final String studentId;
  final String name;
  final int todayMinutes;
  final int weekMinutes;
  final int totalMinutes;
  final List<DayMinutes> weekly;
  final int streakDays;
  final DateTime? lastActiveAt;
  final int? averageScore;
  final int attemptsCount;
  final List<ChildSubjectProgress> subjects;
  final List<ChildActivity> recentActivity;
  final List<ChildAttempt> recentAttempts;
  final List<ConceptArea> strongAreas;
  final List<ConceptArea> weakAreas;
  final List<ChildAlert> alerts;

  ChildTodaySummary toSummary({
    required int goalMinutes,
    required DateTime today,
  }) {
    bool isToday(DateTime t) =>
        t.year == today.year && t.month == today.month && t.day == today.day;
    final todayActivity = recentActivity.where((a) => isToday(a.at));
    final todayScores = [
      for (final a in todayActivity)
        if (a.percent != null) a.percent!,
    ];
    return ChildTodaySummary(
      studiedMinutes: todayMinutes,
      goalMinutes: goalMinutes,
      studyingNow: false,
      lessons: todayActivity
          .where((a) => a.type == ChildActivityType.lessonVideo)
          .length,
      quizScorePercent: todayScores.isEmpty
          ? null
          : (todayScores.reduce((a, b) => a + b) / todayScores.length).round(),
      homeworkDone: 0,
      homeworkTotal: 0,
      showHomework: false,
      strongIn: [for (final a in strongAreas) a.topic],
      workingOn: [for (final a in weakAreas) a.topic],
      weekMinutes: weekMinutes,
      totalMinutes: totalMinutes,
      weekly: weekly,
      streakDays: streakDays,
      lastActiveAt: lastActiveAt,
      averageScore: averageScore,
      attemptsCount: attemptsCount,
      subjects: subjects,
      recentActivity: recentActivity,
      recentAttempts: recentAttempts,
      strongAreas: strongAreas,
      weakAreas: weakAreas,
      alerts: alerts,
    );
  }
}
