import 'package:equatable/equatable.dart';

enum PlanItemKind { video, practice, homework }

enum PlanItemStatus { done, now, due, upcoming }

/// One row of "Today's plan" ("Video · Laws of reflection — Now").
class PlanItem extends Equatable {
  const PlanItem({
    required this.kind,
    required this.title,
    required this.status,
    this.dueLabel,
  });

  final PlanItemKind kind;
  final String title;
  final PlanItemStatus status;

  /// "7 PM" for homework due today.
  final String? dueLabel;

  @override
  List<Object?> get props => [kind, title, status, dueLabel];
}

class TodayPlan extends Equatable {
  const TodayPlan({
    required this.items,
    required this.minutesLeft,
    required this.goalHours,
  });

  final List<PlanItem> items;
  final int minutesLeft;

  /// Monthly study goal the plan is tracking ("on track for 90 hrs").
  final int goalHours;

  int get done => items.where((i) => i.status == PlanItemStatus.done).length;
  double get progress => items.isEmpty ? 0 : done / items.length;

  @override
  List<Object?> get props => [items, minutesLeft, goalHours];
}

/// The lesson to resume ("Laws of reflection · Science · Resume at 4:12").
class ContinueLesson extends Equatable {
  const ContinueLesson({
    required this.title,
    required this.subject,
    this.lessonId,
    this.subjectId,
    this.chapterId,
    this.duration,
    this.resumeAt,
    this.thumbnail,
    this.detail,
  });

  /// Video library lesson to open; null when only the chapter is known (API).
  final String? lessonId;
  final String title;
  final String subject;
  final String? subjectId;
  final String? chapterId;

  /// "11:30"; null when unknown.
  final String? duration;

  /// "4:12"; null when unknown.
  final String? resumeAt;

  /// Bundled image asset for the card; null shows a subject-coloured placeholder.
  final String? thumbnail;

  /// Secondary line when there is no resume point (e.g. the chapter name).
  final String? detail;

  @override
  List<Object?> get props => [
    lessonId,
    title,
    subject,
    subjectId,
    chapterId,
    duration,
    resumeAt,
    thumbnail,
    detail,
  ];
}

enum SubjectTone { blue, yellow, green, orange }

class SubjectProgress extends Equatable {
  const SubjectProgress({
    required this.id,
    required this.name,
    required this.progress,
    required this.tone,
    this.chaptersDone,
    this.chaptersTotal,
  });

  final String id;
  final String name;

  /// 0..1
  final double progress;
  final SubjectTone tone;

  /// Chapter counts when the backend provides them (null = unknown, not shown).
  final int? chaptersDone;
  final int? chaptersTotal;

  @override
  List<Object?> get props => [
    id,
    name,
    progress,
    tone,
    chaptersDone,
    chaptersTotal,
  ];
}

/// A practice set the tutor suggests next ("Decimals · 5 questions · 5 min").
class SuggestedPractice extends Equatable {
  const SuggestedPractice({
    required this.testId,
    required this.title,
    required this.subject,
    this.questionCount = 0,
    this.minutes = 0,
    this.reason,
  });

  /// Opens the test intro for this id.
  final String testId;
  final String title;
  final String subject;

  /// 0 = unknown (not shown).
  final int questionCount;
  final int minutes;

  /// Why it is suggested ("Weak spot", "Due today"); optional.
  final String? reason;

  @override
  List<Object?> get props => [
    testId,
    title,
    subject,
    questionCount,
    minutes,
    reason,
  ];
}

/// Everything the child Home tab shows.
///
/// [todayMinutes], [dailyGoalMinutes] and [suggestedPractice] are optional with safe
/// defaults, so older or partial responses still render.
class HomeOverview extends Equatable {
  const HomeOverview({
    required this.streakDays,
    required this.unreadNotifications,
    required this.plan,
    required this.subjects,
    this.continueLesson,
    this.todayMinutes = 0,
    this.dailyGoalMinutes,
    this.suggestedPractice = const [],
  });

  final int streakDays;
  final int unreadNotifications;
  final TodayPlan plan;
  final ContinueLesson? continueLesson;
  final List<SubjectProgress> subjects;

  /// Minutes studied today.
  final int todayMinutes;

  /// Daily goal in minutes; null when no goal is set (the ring then tracks today's plan).
  final int? dailyGoalMinutes;
  final List<SuggestedPractice> suggestedPractice;

  /// 0..1 progress of the daily goal, or of today's plan when no goal is known.
  double get goalProgress {
    final goal = dailyGoalMinutes;
    if (goal == null || goal <= 0) return plan.progress;
    return (todayMinutes / goal).clamp(0, 1).toDouble();
  }

  @override
  List<Object?> get props => [
    streakDays,
    unreadNotifications,
    plan,
    continueLesson,
    subjects,
    todayMinutes,
    dailyGoalMinutes,
    suggestedPractice,
  ];
}
