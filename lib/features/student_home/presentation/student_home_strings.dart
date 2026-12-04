import 'package:sahajpath_app/features/student_home/presentation/bloc/home_cubit.dart';

/// English copy for the child Home tab, verbatim from the approved design.
abstract final class StudentHomeStrings {
  static String greeting(GreetingPeriod period) => switch (period) {
    GreetingPeriod.morning => 'Good morning 👋',
    GreetingPeriod.afternoon => 'Good afternoon 👋',
    GreetingPeriod.evening => 'Good evening 👋',
  };
  static String streak(int days) => '🔥 $days';
  static String streakLabel(int days) => '$days-day streak';
  static const notifications = 'Notifications';
  static const myProfile = 'My profile';
  static const switchProfileHint = 'Back to Who’s learning';
  static const parentDashboardHint = 'For grown-ups — reports and settings';
  static String classLine(int grade) => 'Class $grade';

  static const todaysPlan = 'Today’s plan';
  static String doneOf(int done, int total) => '$done of $total done';
  static String planMeta(int minutes, int hours) =>
      '$minutes min left · on track for $hours hrs';
  static const video = 'Video';
  static const practice = 'Practice';
  static const homework = 'Homework';
  static const done = 'Done';
  static const now = 'Now';
  static String due(String label) => 'Due $label';

  static const continueLearning = 'Continue learning';
  static const seeAll = 'See all';
  static String resume(String subject, String at) => '$subject · Resume at $at';

  static const stuckTitle = 'Stuck on homework?';
  static const stuckBody = 'Ask your tutor — by voice or text';

  static const yourSubjects = 'Your subjects';
  static const all = 'All';

  // Header and daily goal.
  static String classBoardLine(int grade, String board) =>
      'Class $grade · $board';
  static const dayStreak = 'day streak';
  static const minToday = 'min today';
  static const dailyGoal = 'Daily goal';
  static String goalLine(int done, int goal) => '$done of $goal min';
  static const goalReached = 'Goal reached — shabash! 🎉';
  static String goalLeft(int minutes) => '$minutes min to go — you can do it!';
  static const planOnlyBody = 'Finish today’s plan to keep your streak going.';

  // Continue learning.
  static const resumeAction = 'Resume';
  static String pickUp(String subject, String? detail) =>
      detail == null || detail.isEmpty ? subject : '$subject · $detail';
  static const startTitle = 'Ready to learn something new?';
  static const startBody = 'Pick a subject and your tutor will guide you.';

  // Subjects and practice.
  static String percent(double value) => '${(value * 100).round()}%';
  static String chaptersLine(int done, int total) => '$done of $total chapters';
  static const keepGoing = 'Keep going!';
  static const noSubjects =
      'Your subjects will appear here once lessons are published for your class.';
  static const suggestedPractice = 'Suggested practice';
  static String practiceMeta(String subject, int questions, int minutes) => [
    subject,
    if (questions > 0) '$questions questions',
    if (minutes > 0) '$minutes min',
  ].join(' · ');
  static const start = 'Start';

  // Full Step 2: plan and up next from the tutor (reasons are the server's English text).
  static const upNext = 'Up next';
  static String minutesDoneOf(int done, int goal) => '$done of $goal min done';
  static String minutesLeftToday(int minutes) => '$minutes min left today';
  static String minutes(int minutes) => '$minutes min';
  static String upNextMeta(String subject, int minutes) => [
    if (subject.isNotEmpty) subject,
    if (minutes > 0) '$minutes min',
  ].join(' · ');
}
