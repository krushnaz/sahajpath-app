import 'package:sahajpath_app/core/errors/failure.dart';
import 'package:sahajpath_app/core/network/api_client.dart';
import 'package:sahajpath_app/core/network/json_reader.dart';
import 'package:sahajpath_app/features/parent_dashboard/domain/entities/parent_dashboard_entities.dart';
import 'package:sahajpath_app/features/parent_dashboard/domain/repositories/parent_dashboard_repository.dart';
import 'package:sahajpath_app/features/parent_dashboard/presentation/parent_dashboard_strings.dart';
import 'package:sahajpath_app/features/student_profile/domain/repositories/student_repository.dart';

/// Parent dashboard against the backend (docs/API_DOCUMENTATION.md, "Parent — /parents/me"):
///   GET /parents/me            -> { name, ... }
///   GET /parents/me/dashboard  -> { generatedAt, children: [ChildDashboard] }
///
/// The daily report, alerts and evening preview are derived from the same dashboard (there is
/// no separate reports/alerts API yet). Reminders have no endpoint and fail with
/// `NOT_AVAILABLE`. The response is cached briefly so one screen's calls share a request.
class ParentDashboardRepositoryImpl implements ParentDashboardRepository {
  ParentDashboardRepositoryImpl(
    this._api,
    this._students, {
    DateTime Function()? now,
  }) : _now = now ?? DateTime.now;

  final ApiClient _api;
  final StudentRepository _students;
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
      doubts: 0,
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
    final data = await _dashboard();
    return [
      for (final child in data.children)
        for (final (i, alert) in child.alerts.indexed)
          ParentAlert(
            id: '${child.studentId}-${alert.code.name}-$i',
            kind: alert.code == ChildAlertCode.lowScore
                ? AlertKind.lowScore
                : AlertKind.missedDay,
            category: alert.code == ChildAlertCode.lowScore
                ? AlertCategory.scores
                : AlertCategory.study,
            studentId: child.studentId,
            title: ParentDashboardStrings.alertTitle(alert, child.name),
            body: ParentDashboardStrings.alertBody(alert, child.name),
            timeLabel: '',
            actionLabel: alert.code == ChildAlertCode.lowScore
                ? ParentDashboardStrings.viewReport
                : ParentDashboardStrings.remind(child.name),
            targetId: alert.code == ChildAlertCode.lowScore
                ? child.recentAttempts.firstOrNull?.setId
                : null,
          ),
    ];
  }

  /// Read state is not stored on the server yet; nothing to send.
  @override
  Future<void> markAlertsRead() async {}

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
    return EveningSummary(
      sentAt: _now(),
      studentId: child.studentId,
      headline: ParentDashboardStrings.dayReady(child.name),
      body: ParentDashboardStrings.eveningBody(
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
