import 'package:sahajpath_app/features/progress/domain/entities/progress_entities.dart';

/// English copy for progress screens, verbatim from the approved design.
abstract final class ProgressStrings {
  static const title = 'Progress';
  static String streak(int days) => '$days-day streak';
  static String goal(String month) => '$month goal';
  static String ofHours(int hours) => 'of $hours hrs';
  static String onTrack(String pace) => 'On track — about $pace a day';
  static String behind(String pace) => 'Behind — about $pace a day to catch up';
  static const thisWeek = 'This week';
  static const bySubject = 'By subject';
  static const all = 'All';
  static const less = 'Less';

  // Summary, concepts, tests and empty states.
  static const dayStreak = 'Day streak';
  static const totalTime = 'Total time';
  static const averageScore = 'Avg. score';
  static const noValue = '–';
  static String percentValue(int value) => '$value%';
  static String dailyAverage(String duration) =>
      'About $duration on days you studied';
  static const noStudyThisWeek = 'No study time yet this week.';
  static const concepts = 'Concepts';
  static String conceptMeta(String subject, int percent) =>
      '$subject · $percent%';
  static const strongConcepts = 'Strong concepts';
  static const weakConcepts = 'Needs more practice';
  static const noStrongConcepts =
      'Finish a few lessons and checks to see what you’re great at.';
  static const noWeakConcepts = 'Nothing to work on right now — great job!';
  static const recentTests = 'Recent tests';
  static const practise = 'Practise';
  static const noTests = 'No tests yet. Your marked tests will show up here.';
  static const noSubjects =
      'Subject progress appears after your first lesson or practice.';
  static const emptyTitle = 'Your progress starts here';
  static const emptyBody =
      'Watch a lesson or try a practice set, and your streak, study time and scores will appear here.';

  static String conceptsTitle(String subject) => '$subject concepts';
  static String conceptsSubtitle(int count, String classLabel) =>
      '$count concepts · $classLabel';
  static String filterAll(int n) => 'All $n';
  static String filterNeedsSupport(int n) => 'Needs support $n';
  static String filterToRevise(int n) => 'To revise $n';
  static const reviseWeak = 'Revise weak concepts';
  static const noConcepts = 'Nothing here — great work!';

  static const todayTitle = 'Today’s plan';
  static String doneOf(int done, int total) => '$done of $total done';
  static String minutesLeft(int minutes, int goalHours) =>
      '$minutes min left · on track for $goalHours hrs';
  static String studiedToday(String duration) => 'Studied $duration today';
  static const resume = 'Resume';

  // Full Step 2 (API-backed concepts and plan).
  static String classBoard(int grade, String board) => 'Class $grade · $board';
  static String minutesDoneOf(int done, int goal) => '$done of $goal min done';
  static String minutesLeftToday(int minutes) => '$minutes min left today';
  static String breakTip(int minutes) =>
      'Take a short break every $minutes minutes — stretch, drink some water and rest your eyes.';
  static const noPlanItems =
      'Nothing more planned for today — great work! You can still explore lessons or practice.';

  /// Note under a concept when the API gives no text: revision first, then the score.
  static String conceptNote(Concept c) {
    if (c.note.isNotEmpty) return c.note;
    if (c.revisionDue) return 'Time to revise';
    if (c.percent != null) return 'Recent average ${c.percent}%';
    return switch (c.level) {
      MasteryLevel.notStarted => 'Not started yet',
      MasteryLevel.learning => 'Started learning',
      _ => '',
    };
  }

  static const _weekdayNames = [
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
    'Saturday',
    'Sunday',
  ];
  static const _monthNames = [
    'January',
    'February',
    'March',
    'April',
    'May',
    'June',
    'July',
    'August',
    'September',
    'October',
    'November',
    'December',
  ];

  /// "Friday, 4 December" (calendar date as given; no time-zone shift).
  static String longDate(DateTime d) =>
      '${_weekdayNames[d.weekday - 1]}, ${d.day} ${_monthNames[d.month - 1]}';

  static String level(MasteryLevel level) => switch (level) {
    MasteryLevel.mastered => 'Mastered',
    MasteryLevel.improving => 'Improving',
    MasteryLevel.practising => 'Practising',
    MasteryLevel.learning => 'Learning',
    MasteryLevel.needsSupport => 'Needs Support',
    MasteryLevel.notStarted => 'Not Started',
  };

  static const _weekdays = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];

  /// One-letter weekday for a chart bar.
  static String dayLabel(DayStudy day) =>
      day.date == null ? day.label : _weekdays[day.date!.weekday - 1];

  static const _months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];

  /// "27 Nov" in local time.
  static String shortDate(DateTime date) {
    final d = date.toLocal();
    return '${d.day} ${_months[d.month - 1]}';
  }

  /// "2 h 40 m", "14 h 10 m", "45 m".
  static String hoursMinutes(Duration d) {
    final h = d.inHours;
    final m = d.inMinutes.remainder(60);
    if (h == 0) return '$m m';
    return m == 0 ? '$h h' : '$h h $m m';
  }
}
