import 'package:equatable/equatable.dart';

/// How a concept is going for the child (mirrors the backend mastery bands).
enum ConceptStatus { needsSupport, practising, improving, mastered }

/// One row of the "THIS WEEK" list on the Reports tab.
class DailyReportSummary extends Equatable {
  const DailyReportSummary({
    required this.date,
    required this.studied,
    this.studyMinutes = 0,
    this.lessons,
    this.quizPercent,
    this.doubts,
    this.goalMet = false,
    this.reminderSent = false,
  });

  /// Local calendar date of the report.
  final DateTime date;

  /// False when the child did not study that day.
  final bool studied;
  final int studyMinutes;
  final int? lessons;
  final int? quizPercent;
  final int? doubts;
  final bool goalMet;

  /// For a no-study day: whether the evening reminder went out.
  final bool reminderSent;

  /// Route id (`yyyy-mm-dd`).
  String get id =>
      '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';

  @override
  List<Object?> get props => [
    date,
    studied,
    studyMinutes,
    lessons,
    quizPercent,
    doubts,
    goalMet,
    reminderSent,
  ];
}

/// The latest weekly report banner.
class WeeklyReportSummary extends Equatable {
  const WeeklyReportSummary({
    required this.id,
    required this.weekNumber,
    required this.start,
    required this.end,
    required this.studyMinutes,
    required this.avgScorePercent,
    this.pdfAvailable = true,
  });

  final String id;
  final int weekNumber;
  final DateTime start;
  final DateTime end;
  final int studyMinutes;

  /// Null when no test was taken.
  final int? avgScorePercent;

  /// False until the server generates the PDF (Step 6).
  final bool pdfAvailable;

  @override
  List<Object?> get props => [
    id,
    weekNumber,
    start,
    end,
    studyMinutes,
    avgScorePercent,
    pdfAvailable,
  ];
}

/// Reports tab read model.
class ReportsOverview extends Equatable {
  const ReportsOverview({
    this.childId,
    required this.childName,
    required this.grade,
    required this.latestWeek,
    required this.days,
  });

  /// The child the overview is for.
  final String? childId;
  final String childName;
  final int grade;

  /// Null until the first weekly report is generated.
  final WeeklyReportSummary? latestWeek;

  /// Most recent first.
  final List<DailyReportSummary> days;

  @override
  List<Object?> get props => [childId, childName, grade, latestWeek, days];
}

/// Minutes studied on one day of the week chart.
class DayStudy extends Equatable {
  const DayStudy({required this.date, required this.minutes});

  final DateTime date;
  final int minutes;

  bool get missed => minutes == 0;

  @override
  List<Object?> get props => [date, minutes];
}

class TestScore extends Equatable {
  const TestScore({required this.title, required this.percent});

  final String title;
  final int percent;

  @override
  List<Object?> get props => [title, percent];
}

class ConceptToRevise extends Equatable {
  const ConceptToRevise({
    required this.name,
    required this.subject,
    required this.status,
    this.weekLabel,
  });

  /// Concept name, e.g. "Lateral inversion".
  final String name;

  /// Subject shown in the PDF, e.g. "Science", "Hindi vyakaran".
  final String subject;
  final ConceptStatus status;

  /// Optional label used in the weekly screen ("Hindi vyakaran — sandhi").
  final String? weekLabel;

  @override
  List<Object?> get props => [name, subject, status, weekLabel];
}

/// Full weekly report (screen + PDF preview).
class WeeklyReport extends Equatable {
  const WeeklyReport({
    required this.id,
    required this.childName,
    required this.grade,
    required this.board,
    required this.weekNumber,
    required this.start,
    required this.end,
    required this.days,
    required this.goalMinutesPerDay,
    required this.avgScorePercent,
    required this.scoreChangePercent,
    required this.scores,
    required this.concepts,
    required this.pdfPageCount,
    required this.pdfSizeKb,
  });

  final String id;
  final String childName;
  final int grade;
  final String board;
  final int weekNumber;
  final DateTime start;
  final DateTime end;

  /// Monday → Sunday.
  final List<DayStudy> days;
  final int goalMinutesPerDay;

  /// Null when no test was taken.
  final int? avgScorePercent;

  /// Change against the previous week, in percentage points; null without both weeks' scores.
  final int? scoreChangePercent;
  final List<TestScore> scores;
  final List<ConceptToRevise> concepts;

  /// 0 until the server generates the PDF (Step 6).
  final int pdfPageCount;
  final int pdfSizeKb;

  bool get pdfAvailable => pdfPageCount > 0;

  int get studyMinutes => days.fold(0, (sum, d) => sum + d.minutes);
  int get goalMinutes => goalMinutesPerDay * days.length;
  int get activeDays => days.where((d) => !d.missed).length;
  String get pdfFileName => '$childName-week-$weekNumber.pdf';

  @override
  List<Object?> get props => [
    id,
    childName,
    grade,
    board,
    weekNumber,
    start,
    end,
    days,
    goalMinutesPerDay,
    avgScorePercent,
    scoreChangePercent,
    scores,
    concepts,
    pdfPageCount,
    pdfSizeKb,
  ];
}

// ── Full Step 6: stored reports ────────────────────────────────────────────────

/// Kind of a stored report (`DAILY` / `WEEKLY` on the wire).
enum StoredReportType {
  daily('DAILY'),
  weekly('WEEKLY');

  const StoredReportType(this.wire);

  final String wire;

  static StoredReportType? fromWire(Object? value) {
    for (final t in values) {
      if (t.wire == value) return t;
    }
    return null;
  }
}

/// Who wrote the parent tip: the AI model (from the report's numbers only) or a fixed rule.
enum ReportTipSource { ai, rule }

/// A child the parent can pick on the Reports tab.
class ReportChild extends Equatable {
  const ReportChild({required this.id, required this.name});

  final String id;
  final String name;

  @override
  List<Object?> get props => [id, name];
}

/// Homework counts in a stored report (`data.homework`).
class HomeworkCounts extends Equatable {
  const HomeworkCounts({
    required this.completed,
    required this.open,
    required this.overdue,
  });

  static const zero = HomeworkCounts(completed: 0, open: 0, overdue: 0);

  /// Completed during the report's day or week.
  final int completed;

  /// Still open now (when the report was made).
  final int open;
  final int overdue;

  @override
  List<Object?> get props => [completed, open, overdue];
}

/// One submitted practice/test in a daily report (`data.results[]`).
class ReportResult extends Equatable {
  const ReportResult({
    required this.title,
    required this.type,
    required this.percent,
    this.submittedAt,
  });

  final String title;

  /// Server set type (e.g. `QUIZ`, `HOMEWORK`); shown only as data, not translated.
  final String type;
  final int percent;
  final DateTime? submittedAt;

  @override
  List<Object?> get props => [title, type, percent, submittedAt];
}

/// `data` of a stored DAILY report.
class DailyReportData extends Equatable {
  const DailyReportData({
    required this.childName,
    required this.grade,
    required this.date,
    required this.minutes,
    required this.goalMinutes,
    required this.goalMet,
    required this.lessons,
    required this.doubts,
    required this.chapters,
    required this.results,
  });

  final String childName;
  final int grade;
  final DateTime date;
  final int minutes;
  final int goalMinutes;
  final bool goalMet;
  final int lessons;
  final int doubts;

  /// Chapter names studied that day.
  final List<String> chapters;
  final List<ReportResult> results;

  /// Average of the day's results; null without results.
  int? get averagePercent => results.isEmpty
      ? null
      : (results.fold<int>(0, (s, r) => s + r.percent) / results.length)
            .round();

  @override
  List<Object?> get props => [
    childName,
    grade,
    date,
    minutes,
    goalMinutes,
    goalMet,
    lessons,
    doubts,
    chapters,
    results,
  ];
}

/// A report the server generated and stored (`GET /parents/me/reports/:id`). Exactly one of
/// [daily] / [weekly] is set, matching [type].
class StoredReport extends Equatable {
  const StoredReport({
    required this.id,
    required this.studentId,
    required this.type,
    required this.period,
    required this.createdAt,
    required this.tip,
    required this.tipSource,
    required this.pdfAvailable,
    required this.homework,
    required this.weakTopics,
    this.daily,
    this.weekly,
  });

  final String id;
  final String studentId;
  final StoredReportType type;

  /// DAILY: the IST date; WEEKLY: the Monday (`yyyy-mm-dd`).
  final String period;
  final DateTime createdAt;
  final String tip;
  final ReportTipSource tipSource;

  /// False until the server has a PDF (weekly only; not generated yet in Step 6).
  final bool pdfAvailable;
  final HomeworkCounts homework;

  /// Topic names marked "needs support".
  final List<String> weakTopics;
  final DailyReportData? daily;
  final WeeklyReport? weekly;

  String get childName => daily?.childName ?? weekly?.childName ?? '';

  @override
  List<Object?> get props => [
    id,
    studentId,
    type,
    period,
    createdAt,
    tip,
    tipSource,
    pdfAvailable,
    homework,
    weakTopics,
    daily,
    weekly,
  ];
}

/// One page of `GET /parents/me/reports/history`, newest first.
class ReportHistoryPage extends Equatable {
  const ReportHistoryPage({required this.items, this.nextBefore});

  final List<StoredReport> items;

  /// Cursor for the next page; null at the end.
  final DateTime? nextBefore;

  @override
  List<Object?> get props => [items, nextBefore];
}

/// Short-lived download link of a report PDF (`GET /parents/me/reports/:id/pdf-url`).
class ReportPdfLink extends Equatable {
  const ReportPdfLink({required this.url, required this.expiresAt});

  final String url;
  final DateTime? expiresAt;

  @override
  List<Object?> get props => [url, expiresAt];
}
