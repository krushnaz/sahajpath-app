import 'package:sahajpath_app/core/network/server_url.dart';
import 'package:sahajpath_app/core/errors/failure.dart';
import 'package:sahajpath_app/core/network/api_client.dart';
import 'package:sahajpath_app/core/network/json_reader.dart';
import 'package:sahajpath_app/features/parent_reports/domain/entities/report_entities.dart';
import 'package:sahajpath_app/features/parent_reports/domain/repositories/reports_repository.dart';

/// Parent reports against `/parents/me/reports` (docs/API_DOCUMENTATION.md, "Full Step 1" and
/// "Full Step 6").
///
/// - `GET /parents/me/reports?childId` and `/weekly/:weekId?childId`: live views computed on
///   request (Step 1). Without `childId` the server uses the first child; the weekly view then
///   asks for the same child the last overview showed.
/// - `GET /parents/me/reports/history`, `/:id`, `/:id/pdf-url`: reports the server generated
///   and stored at the parent's report time (Step 6), with the parent tip and PDF flag.
///
/// Mapping notes: the live weekly view has no PDF (`pdfPageCount` 0); `reminderSent` is not in
/// the API and stays false; a week without tests has no average score (null, shown as "–").
class ReportsRepositoryImpl implements ReportsRepository {
  ReportsRepositoryImpl(this._api);

  final ApiClient _api;

  /// The child the last overview was for.
  String? _childId;

  @override
  Future<ReportsOverview> overview({String? childId}) async {
    final id = childId ?? _childId;
    final data = Json.map(
      await _api.get(
        '/parents/me/reports',
        query: id == null ? null : {'childId': id},
      ),
      'reports',
    );
    _childId = Json.refId(data['child']) ?? id;
    return parseOverview(data);
  }

  @override
  Future<WeeklyReport> weeklyReport(String weekId, {String? childId}) async {
    final id = childId ?? _childId;
    return parseWeekly(
      await _api.get(
        '/parents/me/reports/weekly/${Uri.encodeComponent(weekId)}',
        query: id == null ? null : {'childId': id},
      ),
    );
  }

  @override
  Future<ReportHistoryPage> history({
    String? childId,
    StoredReportType? type,
    DateTime? before,
  }) async => parseHistory(
    await _api.get(
      '/parents/me/reports/history',
      query: {
        'childId': ?childId,
        'type': ?type?.wire,
        if (before != null) 'before': before.toUtc().toIso8601String(),
        'limit': 20,
      },
    ),
  );

  @override
  Future<StoredReport> report(String id) async => parseStored(
    await _api.get('/parents/me/reports/${Uri.encodeComponent(id)}'),
  );

  @override
  Future<ReportPdfLink> pdfUrl(String id) async {
    final data = Json.map(
      await _api.get('/parents/me/reports/${Uri.encodeComponent(id)}/pdf-url'),
      'pdf link',
    );
    return ReportPdfLink(
      url: _onApiServer(Json.str(data, 'url')),
      expiresAt: Json.date(data, 'expiresAt')?.toLocal(),
    );
  }

  /// Maps `GET /parents/me/reports` (public for unit tests).
  static ReportsOverview parseOverview(Object? body) {
    final data = Json.map(body, 'reports');
    final child = Json.map(data['child'], 'child');
    final week = Json.mapOrNull(data['latestWeek']);
    return ReportsOverview(
      childId: Json.strOrNull(child, 'id'),
      childName: Json.strOrNull(child, 'name') ?? '',
      grade: Json.integer(child, 'grade', 0),
      latestWeek: week == null
          ? null
          : WeeklyReportSummary(
              id: Json.str(week, 'id'),
              weekNumber: Json.integer(week, 'weekNumber', 0),
              start: _day(week, 'start'),
              end: _day(week, 'end'),
              studyMinutes: Json.integer(week, 'minutes', 0),
              avgScorePercent: Json.intOrNull(week, 'averageScore'),
              pdfAvailable: false,
            ),
      days: [
        for (final d in Json.list(data['days'], 'days'))
          DailyReportSummary(
            date: _day(d, 'date'),
            studied: Json.boolean(d, 'studied'),
            studyMinutes: Json.integer(d, 'minutes', 0),
            lessons: Json.intOrNull(d, 'lessons'),
            quizPercent: Json.intOrNull(d, 'quizAverage'),
            doubts: Json.intOrNull(d, 'doubts'),
            goalMet: Json.boolean(d, 'goalMet'),
          ),
      ],
    );
  }

  /// Maps `GET /parents/me/reports/weekly/:weekId`, which is also the `data` of a stored
  /// WEEKLY report (public for unit tests).
  static WeeklyReport parseWeekly(Object? body) {
    final data = Json.map(body, 'weekly report');
    final child = Json.map(data['child'], 'child');
    return WeeklyReport(
      id: Json.str(data, 'id'),
      childName: Json.strOrNull(child, 'name') ?? '',
      grade: Json.integer(child, 'grade', 0),
      board: Json.strOrNull(child, 'board') ?? Json.refName(child['board']),
      weekNumber: Json.integer(data, 'weekNumber', 0),
      start: _day(data, 'start'),
      end: _day(data, 'end'),
      days: [
        for (final d in Json.list(data['days'], 'days'))
          DayStudy(
            date: _day(d, 'date'),
            minutes: Json.integer(d, 'minutes', 0),
          ),
      ],
      goalMinutesPerDay: Json.integer(data, 'goalMinutesPerDay', 0),
      avgScorePercent: Json.intOrNull(data, 'averageScore'),
      scoreChangePercent: Json.intOrNull(data, 'scoreChange'),
      scores: [
        for (final s in Json.list(data['scores'], 'scores'))
          TestScore(
            title: Json.strOrNull(s, 'title') ?? '',
            percent: Json.integer(s, 'percent', 0),
          ),
      ],
      concepts: [
        for (final c in Json.list(data['concepts'], 'concepts'))
          ConceptToRevise(
            name: Json.strOrNull(c, 'name') ?? '',
            subject: Json.strOrNull(c, 'subject') ?? '',
            status: switch (Json.strOrNull(c, 'status')) {
              'NEEDS_SUPPORT' => ConceptStatus.needsSupport,
              'IMPROVING' => ConceptStatus.improving,
              'MASTERED' => ConceptStatus.mastered,
              _ => ConceptStatus.practising,
            },
          ),
      ],
      pdfPageCount: 0,
      pdfSizeKb: 0,
    );
  }

  /// Maps `GET /parents/me/reports/history`; malformed items are skipped (public for tests).
  static ReportHistoryPage parseHistory(Object? body) {
    final data = Json.map(body, 'report history');
    final items = <StoredReport>[];
    for (final item in Json.list(data['items'], 'items')) {
      try {
        items.add(parseStored(item));
      } on Failure {
        // One broken report must not hide the rest.
      }
    }
    return ReportHistoryPage(
      items: items,
      nextBefore: Json.date(data, 'nextBefore'),
    );
  }

  /// Maps a `StoredReport` (public for unit tests).
  static StoredReport parseStored(Object? body) {
    final m = Json.map(body, 'report');
    final type = StoredReportType.fromWire(m['type']);
    if (type == null) throw const Failure.unknown('Malformed response (type).');
    final data = Json.map(m['data'], 'report data');
    final createdAt = Json.date(m, 'createdAt');
    if (createdAt == null) {
      throw const Failure.unknown('Malformed response (createdAt).');
    }
    return StoredReport(
      id: Json.str(m, 'id'),
      studentId: Json.strOrNull(m, 'studentId') ?? '',
      type: type,
      period: Json.strOrNull(m, 'period') ?? '',
      createdAt: createdAt.toLocal(),
      tip: (Json.strOrNull(m, 'tip') ?? '').trim(),
      tipSource: Json.strOrNull(m, 'tipSource') == 'AI'
          ? ReportTipSource.ai
          : ReportTipSource.rule,
      pdfAvailable: Json.boolean(m, 'pdfAvailable'),
      homework: _homework(data['homework']),
      weakTopics: Json.strings(data['weakTopics']),
      daily: type == StoredReportType.daily ? _daily(data) : null,
      weekly: type == StoredReportType.weekly ? parseWeekly(data) : null,
    );
  }

  static DailyReportData _daily(Map<String, dynamic> data) {
    final child = Json.map(data['child'], 'child');
    return DailyReportData(
      childName: Json.strOrNull(child, 'name') ?? '',
      grade: Json.integer(child, 'grade', 0),
      date: _day(data, 'date'),
      minutes: Json.integer(data, 'minutes', 0),
      goalMinutes: Json.integer(data, 'goalMinutes', 0),
      goalMet: Json.boolean(data, 'goalMet'),
      lessons: Json.integer(data, 'lessons', 0),
      doubts: Json.integer(data, 'doubts', 0),
      chapters: Json.strings(data['chapters']),
      results: [
        for (final r in Json.list(data['results'], 'results'))
          ReportResult(
            title: Json.strOrNull(r, 'title') ?? '',
            type: Json.strOrNull(r, 'type') ?? '',
            percent: Json.integer(r, 'percent', 0),
            submittedAt: Json.date(r, 'submittedAt')?.toLocal(),
          ),
      ],
    );
  }

  static HomeworkCounts _homework(Object? value) {
    final h = Json.mapOrNull(value);
    if (h == null) return HomeworkCounts.zero;
    return HomeworkCounts(
      completed: Json.integer(h, 'completed', 0),
      open: Json.integer(h, 'open', 0),
      overdue: Json.integer(h, 'overdue', 0),
    );
  }

  /// `yyyy-mm-dd` (an IST calendar day) → local midnight of that date.
  static DateTime _day(Map<String, dynamic> m, String key) {
    final parsed = DateTime.tryParse(Json.str(m, key));
    if (parsed == null) throw Failure.unknown('Malformed response ($key).');
    return DateTime(parsed.year, parsed.month, parsed.day);
  }
}

/// A local-storage PDF link on a loopback address opens through the app's own server.
String _onApiServer(String url) {
  final uri = Uri.tryParse(url);
  return uri == null ? url : onApiServer(uri).toString();
}
