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
  });

  final String id;
  final int weekNumber;
  final DateTime start;
  final DateTime end;
  final int studyMinutes;
  final int avgScorePercent;

  @override
  List<Object?> get props => [
    id,
    weekNumber,
    start,
    end,
    studyMinutes,
    avgScorePercent,
  ];
}

/// Reports tab read model.
class ReportsOverview extends Equatable {
  const ReportsOverview({
    required this.childName,
    required this.grade,
    required this.latestWeek,
    required this.days,
  });

  final String childName;
  final int grade;

  /// Null until the first weekly report is generated.
  final WeeklyReportSummary? latestWeek;

  /// Most recent first.
  final List<DailyReportSummary> days;

  @override
  List<Object?> get props => [childName, grade, latestWeek, days];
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
  final int avgScorePercent;

  /// Change against the previous week, in percentage points.
  final int scoreChangePercent;
  final List<TestScore> scores;
  final List<ConceptToRevise> concepts;
  final int pdfPageCount;
  final int pdfSizeKb;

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
