import 'package:intl/intl.dart';
import 'package:sahajpath_app/features/parent_dashboard/domain/entities/parent_dashboard_entities.dart';

/// English copy for the parent home, daily report, alerts and evening summary (verbatim from
/// the approved design).
abstract final class ParentDashboardStrings {
  static const switchToChild = 'Who’s learning — switch to a child';
  static String namaste(String name) => 'Namaste, $name 👋';
  static String childToday(String name) => '$name today';
  static String ofGoal(int goalMinutes, {required bool studyingNow}) =>
      'of ${duration(goalMinutes)} daily goal${studyingNow ? ' · studying now' : ''}';
  static const lessons = 'lessons';
  static const quizScore = 'quiz score';
  static const homework = 'homework';
  static const strongIn = 'Strong in';
  static const workingOn = 'Working on';
  static const noChildren = 'Add your first child';
  static const noChildrenBody =
      'Create a profile so the tutor can teach in the right board, class and language.';
  static const addChild = 'Add child';
  static const alertsTooltip = 'Alerts';
  static const nothingYet = 'Nothing yet today';
  static const chapter = 'Chapter';

  static String dayTitle(String name) => '$name’s ';
  static const day = 'day';
  static String dayLine(DateTime date, int studied, int goal) =>
      '${DateFormat('EEEE, d MMM').format(date)} · ${duration(studied)} of ${duration(goal)} goal';
  static String sentAt(String time) => 'Sent at $time';
  static const studied = 'studied';
  static const quiz = 'quiz';
  static const doubts = 'doubts';
  static String whatLearnt(String name) => 'What $name learnt';
  static const nothingLearnt = 'No lessons today yet.';
  static const tonightsTip = 'Tonight’s tip';
  static const downloadTooltip = 'Download report';
  static const downloadNotReady = 'PDF download comes with the weekly report.';

  static const alerts = 'Alerts';
  static const markAllRead = 'Mark all read';
  static String all(int n) => 'All $n';
  static const study = 'Study';
  static const scores = 'Scores';
  static const noAlerts = 'No alerts';
  static const noAlertsBody =
      'We’ll tell you when something needs your attention.';
  static const reminderSent =
      'Reminder sent. It shows up when they next open the app.';
  static const reminderSet = 'We’ll remind you before the test opens.';

  static const appName = 'SahajPath';
  static const now = 'now';
  static const viewReport = 'View report';
  static const later = 'Later';
  static const previewNote =
      'Preview of the 8 PM notification parents receive on their phone.';

  // Dashboard sections.
  static const streak = 'streak';
  static String days(int n) => n == 1 ? '1 day' : '$n days';
  static const thisWeek = 'This week';
  static const totalTime = 'total time';
  static const avgScore = 'avg score';
  static const lastActive = 'last active';
  static const never = 'Not yet';
  static const noScore = '—';
  static String lastActiveLabel(DateTime? at, DateTime now) {
    if (at == null) return never;
    final d = DateTime(at.year, at.month, at.day);
    final today = DateTime(now.year, now.month, now.day);
    final diff = today.difference(d).inDays;
    if (diff <= 0) return 'Today ${DateFormat('h:mm a').format(at)}';
    if (diff == 1) return 'Yesterday';
    return '$diff days ago';
  }

  static const weeklyStudy = 'Study time this week';
  static String weekTotal(int minutes) => duration(minutes);
  static const noStudyThisWeek =
      'No study time this week yet. Lessons and practice will show up here.';
  static String weekdayLetter(DateTime d) => DateFormat('EEEEE').format(d);
  static const subjects = 'Subjects';
  static const noSubjects =
      'Subjects appear once the class is set up and learning starts.';
  static String chapters(int done, int total) => '$done of $total chapters';
  static String subjectMinutes(int minutes) => duration(minutes);
  static const notTestedYet = 'No tests yet';
  static const recentActivity = 'Recent activity';
  static const noActivity =
      'No learning activity yet. It appears here after a lesson or practice.';
  static const recentTests = 'Recent tests';
  static const noTests = 'No tests taken yet.';
  static const strongAreas = 'Strong areas';
  static const weakAreas = 'Needs practice';
  static const noAreas =
      'Strengths and weak spots appear after a few practice questions.';
  static const alertsSection = 'Needs your attention';
  static String percentValue(int p) => '$p%';

  static String activityTitle(ChildActivity a) =>
      a.title ??
      a.topic ??
      a.chapter ??
      a.subject ??
      switch (a.type) {
        ChildActivityType.lessonVideo => 'Lesson video',
        ChildActivityType.practice => 'Practice',
        ChildActivityType.tutor => 'Tutor session',
      };

  static String activityDetail(ChildActivity a) => [
    switch (a.type) {
      ChildActivityType.lessonVideo => 'Video',
      ChildActivityType.practice => 'Practice',
      ChildActivityType.tutor => 'Tutor',
    },
    ?a.subject,
    if (a.minutes > 0) duration(a.minutes),
    if (a.percent != null) '${a.percent}%',
  ].join(' · ');

  static String activityWhen(DateTime at) =>
      DateFormat('d MMM, h:mm a').format(at);

  static String alertTitle(ChildAlert a, String name) => switch (a.code) {
    ChildAlertCode.noActivityYet => '$name hasn’t started yet',
    ChildAlertCode.inactive => '$name hasn’t studied lately',
    ChildAlertCode.lowScore => 'Low practice score',
    ChildAlertCode.other => 'Check $name’s progress',
  };

  static String alertBody(ChildAlert a, String name) => switch (a.code) {
    ChildAlertCode.noActivityYet =>
      'No lessons or practice yet. Encourage $name to try the first lesson.',
    ChildAlertCode.inactive =>
      'No learning activity for ${days(a.value ?? 2)}. A short session keeps the habit going.',
    ChildAlertCode.lowScore =>
      '${a.value ?? 1} practice ${(a.value ?? 1) == 1 ? 'result' : 'results'} below 40% this week.',
    ChildAlertCode.other => 'Open the report to see the details.',
  };

  static String remind(String name) => 'Remind $name';
  static String dayReady(String name) => '$name’s day is ready';
  static String eveningBody(int minutes, int? avgScore) => [
    '${duration(minutes)} studied',
    if (avgScore != null) 'average score $avgScore%',
  ].join(' · ');

  static String dateLong(DateTime d) => DateFormat('EEEE, d MMMM').format(d);
  static String clock(DateTime d) => DateFormat('h:mm').format(d);

  /// 112 → "1 h 52 m"; 180 → "3 h"; 40 → "40 m".
  static String duration(int minutes) {
    final h = minutes ~/ 60;
    final m = minutes % 60;
    if (h == 0) return '$m m';
    if (m == 0) return '$h h';
    return '$h h $m m';
  }
}
