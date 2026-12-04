import 'package:equatable/equatable.dart';

/// A subject or concept the tutor flagged for the parent ("Hindi needs support").
class SupportAlert extends Equatable {
  const SupportAlert({required this.title, required this.body});

  final String title;
  final String body;

  @override
  List<Object?> get props => [title, body];
}

/// Study minutes on one IST day (weekly chart).
class DayMinutes extends Equatable {
  const DayMinutes({required this.date, required this.minutes});

  final DateTime date;
  final int minutes;

  @override
  List<Object?> get props => [date, minutes];
}

/// One subject on the parent dashboard.
class ChildSubjectProgress extends Equatable {
  const ChildSubjectProgress({
    required this.id,
    required this.name,
    this.minutes = 0,
    this.masteryPercent,
    this.attemptsCount = 0,
    this.completedChapters = 0,
    this.totalChapters = 0,
  });

  final String id;
  final String name;
  final int minutes;

  /// Average test percent in the subject; null before any attempt.
  final int? masteryPercent;
  final int attemptsCount;
  final int completedChapters;
  final int totalChapters;

  @override
  List<Object?> get props => [
    id,
    name,
    minutes,
    masteryPercent,
    attemptsCount,
    completedChapters,
    totalChapters,
  ];
}

enum ChildActivityType { lessonVideo, practice, tutor }

/// A recent learning event ("Practice · Fractions — Practice · 75%").
class ChildActivity extends Equatable {
  const ChildActivity({
    required this.type,
    required this.at,
    this.title,
    this.subject,
    this.chapter,
    this.topic,
    this.minutes = 0,
    this.percent,
    this.attemptId,
  });

  final ChildActivityType type;
  final DateTime at;
  final String? title;
  final String? subject;
  final String? chapter;
  final String? topic;
  final int minutes;
  final int? percent;
  final String? attemptId;

  @override
  List<Object?> get props => [
    type,
    at,
    title,
    subject,
    chapter,
    topic,
    minutes,
    percent,
    attemptId,
  ];
}

/// A marked practice/test attempt.
class ChildAttempt extends Equatable {
  const ChildAttempt({
    required this.id,
    required this.setId,
    required this.title,
    required this.percent,
    this.subject,
    this.submittedAt,
  });

  final String id;
  final String setId;
  final String title;
  final String? subject;
  final int percent;
  final DateTime? submittedAt;

  @override
  List<Object?> get props => [id, setId, title, subject, percent, submittedAt];
}

/// A topic the child is strong or weak in.
class ConceptArea extends Equatable {
  const ConceptArea({
    required this.topic,
    required this.percent,
    this.subject,
    this.chapter,
  });

  final String topic;
  final String? subject;
  final String? chapter;
  final int percent;

  @override
  List<Object?> get props => [topic, subject, chapter, percent];
}

enum ChildAlertCode { noActivityYet, inactive, lowScore, other }

/// Dashboard alert. The app words it by [code] (server messages are not shown).
class ChildAlert extends Equatable {
  const ChildAlert({required this.code, this.warning = false, this.value});

  final ChildAlertCode code;
  final bool warning;

  /// Idle days (inactive) or count (low score).
  final int? value;

  @override
  List<Object?> get props => [code, warning, value];
}

/// "AARAV TODAY" card on the parent home, plus the richer dashboard sections. The fields after
/// [alert] are optional with safe defaults so older/partial data still renders.
class ChildTodaySummary extends Equatable {
  const ChildTodaySummary({
    required this.studiedMinutes,
    required this.goalMinutes,
    required this.studyingNow,
    required this.lessons,
    required this.quizScorePercent,
    required this.homeworkDone,
    required this.homeworkTotal,
    required this.strongIn,
    required this.workingOn,
    this.alert,
    this.weekMinutes = 0,
    this.totalMinutes = 0,
    this.weekly = const [],
    this.streakDays = 0,
    this.lastActiveAt,
    this.averageScore,
    this.attemptsCount = 0,
    this.subjects = const [],
    this.recentActivity = const [],
    this.recentAttempts = const [],
    this.strongAreas = const [],
    this.weakAreas = const [],
    this.alerts = const [],
    this.showHomework = true,
  });

  final int weekMinutes;
  final int totalMinutes;
  final List<DayMinutes> weekly;
  final int streakDays;
  final DateTime? lastActiveAt;

  /// Average test percent; null before any attempt.
  final int? averageScore;
  final int attemptsCount;
  final List<ChildSubjectProgress> subjects;
  final List<ChildActivity> recentActivity;
  final List<ChildAttempt> recentAttempts;
  final List<ConceptArea> strongAreas;
  final List<ConceptArea> weakAreas;
  final List<ChildAlert> alerts;

  /// False when homework data is not available (the backend has no homework yet).
  final bool showHomework;

  final int studiedMinutes;
  final int goalMinutes;
  final bool studyingNow;
  final int lessons;

  /// Null when no quiz was taken today.
  final int? quizScorePercent;
  final int homeworkDone;
  final int homeworkTotal;
  final SupportAlert? alert;
  final List<String> strongIn;
  final List<String> workingOn;

  double get goalProgress =>
      goalMinutes == 0 ? 0 : (studiedMinutes / goalMinutes).clamp(0, 1);

  @override
  List<Object?> get props => [
    studiedMinutes,
    goalMinutes,
    studyingNow,
    lessons,
    quizScorePercent,
    homeworkDone,
    homeworkTotal,
    alert,
    strongIn,
    workingOn,
    weekMinutes,
    totalMinutes,
    weekly,
    streakDays,
    lastActiveAt,
    averageScore,
    attemptsCount,
    subjects,
    recentActivity,
    recentAttempts,
    strongAreas,
    weakAreas,
    alerts,
    showHomework,
  ];
}

class LearntItem extends Equatable {
  const LearntItem({required this.title, required this.detail});

  final String title;

  /// "Video · asked 1 doubt".
  final String detail;

  @override
  List<Object?> get props => [title, detail];
}

/// The 8 PM daily report for one child.
class DailyReport extends Equatable {
  const DailyReport({
    required this.studentId,
    required this.childName,
    required this.date,
    required this.sentAtLabel,
    required this.studiedMinutes,
    required this.goalMinutes,
    required this.quizScorePercent,
    required this.doubts,
    required this.learnt,
    this.tip,
  });

  final String studentId;
  final String childName;
  final DateTime date;
  final String sentAtLabel;
  final int studiedMinutes;
  final int goalMinutes;
  final int? quizScorePercent;

  /// Null when the source has no doubt count (shown as "—").
  final int? doubts;
  final List<LearntItem> learnt;

  /// "Tonight's tip" — written by the tutor from today's learning.
  final String? tip;

  @override
  List<Object?> get props => [
    studentId,
    childName,
    date,
    sentAtLabel,
    studiedMinutes,
    goalMinutes,
    quizScorePercent,
    doubts,
    learnt,
    tip,
  ];
}

enum AlertCategory { study, scores }

/// [homework] and [other] come only from the Full Step 5 inbox (`GET /me/notifications`).
enum AlertKind {
  lowScore,
  missedDay,
  upcomingTest,
  weeklyReport,
  homework,
  other,
}

class ParentAlert extends Equatable {
  const ParentAlert({
    required this.id,
    required this.kind,
    required this.category,
    required this.studentId,
    required this.title,
    required this.body,
    required this.timeLabel,
    required this.actionLabel,
    this.targetId,
    this.read = false,
    this.route,
  });

  final String id;
  final AlertKind kind;
  final AlertCategory category;
  final String studentId;
  final String title;
  final String body;
  final String timeLabel;
  final String actionLabel;

  /// Test id or report week id the action opens.
  final String? targetId;
  final bool read;

  /// Server route of an inbox notification (Full Step 5); null for demo alerts. When set, the
  /// action marks the item read and opens `notificationTarget(route)`.
  final String? route;

  ParentAlert markRead() => ParentAlert(
    id: id,
    kind: kind,
    category: category,
    studentId: studentId,
    title: title,
    body: body,
    timeLabel: timeLabel,
    actionLabel: actionLabel,
    targetId: targetId,
    read: true,
    route: route,
  );

  @override
  List<Object?> get props => [
    id,
    kind,
    category,
    studentId,
    title,
    body,
    timeLabel,
    actionLabel,
    targetId,
    read,
    route,
  ];
}

/// Content of the evening push notification (previewed in-app).
class EveningSummary extends Equatable {
  const EveningSummary({
    required this.sentAt,
    required this.studentId,
    required this.headline,
    required this.body,
    required this.secondaryTitle,
    required this.secondaryTime,
    this.reportId,
  });

  final DateTime sentAt;
  final String studentId;
  final String headline;
  final String body;
  final String secondaryTitle;
  final String secondaryTime;

  /// Stored DAILY report (Full Step 6) "View report" opens; null = the computed daily view.
  final String? reportId;

  @override
  List<Object?> get props => [
    sentAt,
    studentId,
    headline,
    body,
    secondaryTitle,
    secondaryTime,
    reportId,
  ];
}
