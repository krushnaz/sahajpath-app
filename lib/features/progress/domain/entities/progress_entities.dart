import 'package:equatable/equatable.dart';

/// Concept mastery ladder used by progress, practice results and reports. The backend computes
/// it from lessons, checks and tests; the app only displays it.
enum MasteryLevel {
  mastered,
  improving,
  practising,
  learning,
  needsSupport,
  notStarted,
}

/// Progress tab read model.
///
/// [totalMinutes], [averageScore], [strongConcepts], [weakConcepts] and [recentTests] are
/// optional with safe defaults so a partial backend response still renders.
class ProgressOverview extends Equatable {
  const ProgressOverview({
    required this.streakDays,
    required this.goalMonth,
    required this.goalHours,
    required this.doneHours,
    required this.dailyPaceMinutes,
    required this.onTrack,
    required this.week,
    required this.weekTotal,
    required this.subjects,
    this.totalMinutes = 0,
    this.averageScore,
    this.strongConcepts = const [],
    this.weakConcepts = const [],
    this.recentTests = const [],
  });

  /// All-time study minutes.
  final int totalMinutes;

  /// Average test score 0..100; null when the child has no marked tests yet.
  final int? averageScore;
  final List<ConceptHighlight> strongConcepts;
  final List<ConceptHighlight> weakConcepts;
  final List<RecentTest> recentTests;

  /// Nothing studied yet: no minutes this week or overall, and no subject progress.
  bool get isEmpty =>
      totalMinutes == 0 &&
      weekTotal == Duration.zero &&
      subjects.isEmpty &&
      recentTests.isEmpty;

  final int streakDays;

  /// e.g. "November".
  final String goalMonth;
  final int goalHours;
  final int doneHours;

  /// Study needed per day to reach the goal.
  final int dailyPaceMinutes;
  final bool onTrack;

  /// Monday → Sunday.
  final List<DayStudy> week;
  final Duration weekTotal;
  final List<SubjectProgress> subjects;

  double get goalFraction => goalHours == 0 ? 0 : doneHours / goalHours;

  @override
  List<Object?> get props => [
    streakDays,
    goalMonth,
    goalHours,
    doneHours,
    dailyPaceMinutes,
    onTrack,
    week,
    weekTotal,
    subjects,
    totalMinutes,
    averageScore,
    strongConcepts,
    weakConcepts,
    recentTests,
  ];
}

/// A concept the child is strong or weak in ("Fractions · Maths").
class ConceptHighlight extends Equatable {
  const ConceptHighlight({
    required this.name,
    required this.subject,
    this.level,
    this.percent,
  });

  final String name;
  final String subject;

  /// Mastery level when known (demo data); null from the API, which only reports a percent.
  final MasteryLevel? level;

  /// Share of this concept's questions answered correctly (0..100), when known.
  final int? percent;

  @override
  List<Object?> get props => [name, subject, level, percent];
}

/// A marked test attempt ("Reflection quiz · Science · 80% · Today").
class RecentTest extends Equatable {
  const RecentTest({
    required this.testId,
    required this.title,
    required this.subject,
    required this.scorePercent,
    this.dateLabel,
    this.attemptId,
    this.submittedAt,
  });

  /// When the attempt was submitted (API); formatted on screen when [dateLabel] is null.
  final DateTime? submittedAt;

  /// The attempt to review (API); null in demo data.
  final String? attemptId;

  /// Opens the result for this id.
  final String testId;
  final String title;
  final String subject;

  /// 0..100.
  final int scorePercent;

  /// Server-formatted date ("Today", "21 Nov"); optional.
  final String? dateLabel;

  @override
  List<Object?> get props => [
    testId,
    title,
    subject,
    scorePercent,
    dateLabel,
    attemptId,
    submittedAt,
  ];
}

class DayStudy extends Equatable {
  const DayStudy({
    required this.label,
    required this.minutes,
    this.isToday = false,
    this.date,
  });

  /// Single-letter weekday label ("M"); empty when [date] is given (labelled on screen).
  final String label;

  /// Calendar day (API).
  final DateTime? date;
  final int minutes;
  final bool isToday;

  @override
  List<Object?> get props => [label, minutes, isToday, date];
}

class SubjectProgress extends Equatable {
  const SubjectProgress({
    required this.id,
    required this.name,
    required this.percent,
    this.level,
    this.chaptersDone,
    this.chaptersTotal,
    this.minutes,
  });

  final String id;
  final String name;

  /// 0..100 mastery (API: average test percent; 0 before any attempt).
  final int percent;

  /// Mastery level when known; null when the backend does not grade levels (PRG-02 open).
  final MasteryLevel? level;
  final int? chaptersDone;
  final int? chaptersTotal;

  /// Study minutes in this subject, when known.
  final int? minutes;

  @override
  List<Object?> get props => [
    id,
    name,
    percent,
    level,
    chaptersDone,
    chaptersTotal,
    minutes,
  ];
}

/// "Science concepts" read model.
class SubjectConcepts extends Equatable {
  const SubjectConcepts({
    required this.subjectId,
    required this.subjectName,
    required this.classLabel,
    required this.counts,
    required this.chapters,
  });

  final String subjectId;
  final String subjectName;

  /// e.g. "Class 6 · CBSE".
  final String classLabel;

  /// Number of concepts at each level, across the whole subject.
  final Map<MasteryLevel, int> counts;
  final List<ChapterConcepts> chapters;

  int get total => counts.values.fold(0, (a, b) => a + b);

  @override
  List<Object?> get props => [
    subjectId,
    subjectName,
    classLabel,
    counts,
    chapters,
  ];
}

class ChapterConcepts extends Equatable {
  const ChapterConcepts({required this.title, required this.concepts});

  /// e.g. "Ch 4 · Light, shadows & reflection".
  final String title;
  final List<Concept> concepts;

  @override
  List<Object?> get props => [title, concepts];
}

class Concept extends Equatable {
  const Concept({
    required this.name,
    required this.note,
    required this.level,
    this.percent,
    this.revisionDue = false,
  });

  final String name;

  /// Last activity ("Practised today", "Missed in today's quiz"). Empty from the API: the
  /// screen then builds the note from [level], [revisionDue] and [percent].
  final String note;
  final MasteryLevel level;

  /// Average of the last 3 graded results (0..100), when graded (API `score`).
  final int? percent;

  /// A spaced-revision review is due (API `revisionDue`).
  final bool revisionDue;

  @override
  List<Object?> get props => [name, note, level, percent, revisionDue];
}

/// "Today's plan" read model.
class TodayPlan extends Equatable {
  const TodayPlan({
    required this.dateLabel,
    required this.completed,
    required this.total,
    required this.percent,
    required this.items,
    required this.minutesLeft,
    required this.goalHours,
    required this.studiedToday,
    this.breakTip,
    this.date,
    this.goalMinutes,
    this.breakAfterMinutes,
  });

  /// Today's date (API); the screen formats it when [dateLabel] is empty.
  final DateTime? date;

  /// Daily goal in minutes (API). When set, the header shows minutes done of the goal
  /// instead of tasks done (the API lists only the tasks still to do).
  final int? goalMinutes;

  /// Break reminder interval (API `breakAfterMinutes`); the tip uses it when [breakTip] is null.
  final int? breakAfterMinutes;

  /// e.g. "Monday, 23 November".
  final String dateLabel;

  /// Plan tasks finished / planned today (server-counted; may include tasks not listed).
  final int completed;
  final int total;

  /// Share of today's study time done, 0..100.
  final int percent;

  /// Tasks shown on the plan screen, in order.
  final List<PlanItem> items;
  final int minutesLeft;
  final int goalHours;
  final Duration studiedToday;

  /// Wellbeing nudge shown under the plan (screen-time limits are set by the parent).
  final String? breakTip;

  @override
  List<Object?> get props => [
    dateLabel,
    completed,
    total,
    percent,
    items,
    minutesLeft,
    goalHours,
    studiedToday,
    breakTip,
    date,
    goalMinutes,
    breakAfterMinutes,
  ];
}

enum PlanItemKind { video, practice, homework, revision }

enum PlanItemState { done, current, upcoming }

class PlanItem extends Equatable {
  const PlanItem({
    required this.id,
    required this.title,
    required this.kind,
    required this.detail,
    required this.state,
    this.durationLabel,
    this.targetId,
    this.lessonId,
    this.practiceSetId,
  });

  /// Explicit targets (API): a practice set wins over a lesson. When both are null the
  /// screen falls back to [targetId] interpreted by [kind].
  final String? lessonId;
  final String? practiceSetId;

  final String id;
  final String title;
  final PlanItemKind kind;

  /// e.g. "Video · 7 min · done".
  final String detail;
  final PlanItemState state;

  /// Right-aligned estimate ("10 min") for upcoming items.
  final String? durationLabel;

  /// Lesson id (video/revision) or test id (practice/homework) to open.
  final String? targetId;

  @override
  List<Object?> get props => [
    id,
    title,
    kind,
    detail,
    state,
    durationLabel,
    targetId,
    lessonId,
    practiceSetId,
  ];
}
