/// English copy for the child's profile area, verbatim from the approved design.
abstract final class StudentAccountStrings {
  static const edit = 'Edit';
  static const seeAll = 'See all';
  static const streak = 'streak';
  static const thisMonth = 'this month';
  static const mastered = 'mastered';
  static String days(int n) => '$n days';
  static String hours(int n) => '$n h';
  static const achievements = 'Achievements';
  static const myInterests = 'My interests';
  static const tutorLanguage = 'Tutor language';
  static const dailyGoal = 'Daily goal';
  static const tutorVoice = 'Tutor voice';
  static const tutorVoiceSub = 'Speak answers out loud';
  static const switchProfile = 'Switch profile';
  static String switchProfileSub(List<String> others) =>
      others.isEmpty ? 'Add a child' : '${others.join(', ')}, or add a child';
  static const parentArea = 'Parent area';
  static const parentAreaSub = 'For grown-ups — reports and settings';
  static const settingNotReady = 'You can change this in the next build.';

  /// "Class 6 · CBSE · English medium".
  static String classLine(int grade, String board, String medium) =>
      'Class $grade · $board · $medium medium';

  /// "1 hour", "3 hours", "45 min", "1 h 30 min".
  static String goalValue(int minutes) {
    final h = minutes ~/ 60;
    final m = minutes % 60;
    if (h == 0) return '$m min';
    if (m == 0) return h == 1 ? '1 hour' : '$h hours';
    return '$h h $m min';
  }

  static const interestsSub = 'Your tutor uses these in examples';
  static const subjects = 'Subjects';
  static const love = 'Love';
  static const tough = 'Tough';
  static const saveChanges = 'Save changes';
  static String pickedNote(int n) =>
      '$n picked · examples update from tomorrow';
  static const saved = 'Saved. Your tutor will use these from tomorrow.';

  static String badgesEarned(int earned, int total) =>
      '$earned of $total badges earned';
  static String nextUp(String title) => 'Next up: $title';

  static const notifications = 'Notifications';
  static String newCount(int n) => n == 0 ? 'All caught up' : '$n new';
  static const markAllRead = 'Mark all read';
  static const noNotifications = 'No notifications yet';
  static const noNotificationsBody =
      'Homework reminders, new badges and practice picks will show up here.';
}
