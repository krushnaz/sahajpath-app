import 'package:flutter/material.dart';
import 'package:sahajpath_app/features/child_setup/domain/entities/learning_preferences.dart';

/// English copy for consent, child setup and PIN screens, verbatim from the approved design.
abstract final class ChildSetupStrings {
  static const pinLaterTitle = 'Set the PIN later?';
  static const pinLaterBody =
      'Your child can’t open their profile until a PIN is set. You can set it from Who’s learning or Settings.';
  static const pinLaterStay = 'Set PIN now';
  static const pinLaterLeave = 'Later';
  static String stepOf(int step) => 'Step $step of 6';
  static const continueLabel = 'Continue';
  static const linkNotReady = 'This document opens in the next build.';

  // Consent.
  static const consentTitleA = 'Your child’s data\nis ';
  static const consentTitleB = 'safe with us';
  static const storedTitle = 'Stored in India';
  static const storedBody = 'Encrypted, Mumbai servers';
  static const noAdsTitle = 'No ads, no tracking';
  static const noAdsBody = 'Never sold or shared';
  static const voiceTitle = 'Voice only for doubts';
  static const voiceBody = 'Deleted after 30 days';
  static const deleteTitle = 'Delete anytime';
  static const deleteBody = 'One tap, from Settings';
  static const agreePrefix = 'I’m the parent or guardian and I agree to the ';
  static const consentNotice = 'Consent Notice';
  static const and = ' and ';
  static const privacyPolicy = 'Privacy Policy';
  static const agreeContinue = 'Agree & continue';
  static const consentFooter =
      'Consent notice v1.0 · Withdraw anytime in Settings';

  // Step 1 — name.
  static String hiName(String name) => 'Hi, ${name.isEmpty ? 'there' : name}!';
  static const personalTutor = 'Personal tutor';
  static const nameTitleA = 'What’s your child’s\n';
  static const nameTitleB = 'name?';
  static const nameBody =
      'Your tutor will greet them by name — every single day.';
  static const nameLabel = 'Child’s first name';
  static const nameHint = 'First name';
  static const nameHelp = 'You can add more children later.';
  static const nameInvalid = 'Enter a name between 2 and 40 letters.';

  // Step 3 — class (filtered by the chosen board).
  static const schoolBooks = 'Your school books';
  static const gradeTitleA = 'Which ';
  static const gradeTitleB = 'class';
  static String gradeTitleC(String name) => ' is\n$name in?';
  static const gradeBody = 'We’ll load the right textbooks and chapters.';
  static String classLabel(int grade) => 'Class $grade';
  static const noClassesForBoard =
      'No classes are set up for this board yet. Go back and pick another board.';

  // Step 2 — board & medium.
  static const matchesTextbook = 'Matches the school textbook';
  static const boardTitleA = 'Board and ';
  static const boardTitleB = 'medium';
  static String boardBody(String name) =>
      'So every answer matches $name’s school book.';
  static const boardLabel = 'Board';
  static const mediumLabel = 'Medium of study';

  // Step 4 — interests.
  static const cricketStyle = 'Maths, cricket-style';
  static const interestsTitleA = 'What does\n';
  static const interestsTitleC = ' ';
  static const interestsTitleB = 'love?';
  static const interestsBody =
      'Pick 3 or more — the tutor uses them in examples.';
  static String picked(int count) => '$count picked — great start!';
  static String pickMore(int count) => 'Pick ${3 - count} more to continue';

  // Step 5 — subjects.
  static const toughTopics = 'Tough topics get extra practice';
  static const subjectsTitleB = 'subjects';
  static String subjectsTitleA(String name) => '$name’s ';
  static const subjectsBody = 'Tap ❤️ for favourites and 😓 for tough ones.';
  static const love = 'Love';
  static const tough = 'Tough';

  // Step 6 — daily goal.
  static const dailyGoal = 'Daily goal';
  static String hrsAMonth(int hours) => '$hours hrs a month';
  static const goalTitleA = 'Daily study ';
  static const goalTitleB = 'goal';
  static const goalBody =
      'Short, steady sessions work best. Change it anytime.';
  static const bestTime = 'Best time to study';
  static String remind(String name, String time) => 'Remind $name at $time';

  // PIN.
  static const onlyKnows = ' knows it';
  static String onlyName(String name) => 'Only $name';
  static String setPinTitleA(String name) => 'Set $name’s\nsecret ';
  static const setPinTitleB = 'PIN';
  static String setPinBody(String name) =>
      '4 digits $name will use to open their own profile.';
  static const avoidHint = 'Avoid 1234 or a birth year';
  static const confirmTitleA = 'Type it ';
  static const confirmTitleB = 'once more';
  static const confirmBody = 'Just to be sure it’s the same PIN.';
  static const pinsMatch = 'PINs match — saving…';
  static const pinsDiffer = 'Those PINs don’t match. Try again.';

  // All set.
  static const profileReady = 'Profile ready';
  static const day1 = 'Day 1';
  static String readyTitleA(String name) => '$name’s tutor is\n';
  static const readyTitleB = 'ready!';
  static const readyBody = 'Here’s what we know. Edit it anytime from Profile.';
  static const startWarmup = 'Start quick warm-up';

  // Gender (step 1).
  static const genderLabel = 'Your child is a';
  static const boy = 'Boy';
  static const girl = 'Girl';
  static const preferNotToSay = 'Prefer not to say';
  static const genderHelp =
      'Only used to pick a profile picture. You can change it later.';
  static const addAnother = 'Add another child';

  static String goalLabel(int minutes) => minutes < 60
      ? '$minutes min'
      : '${minutes ~/ 60} hour${minutes >= 120 ? 's' : ''}';

  static String timeLabel(StudyTime time) => switch (time) {
    StudyTime.morning => 'Morning',
    StudyTime.afternoon => 'Afternoon',
    StudyTime.evening => 'Evening',
  };

  static String timePlural(StudyTime time) => switch (time) {
    StudyTime.morning => 'Mornings',
    StudyTime.afternoon => 'Afternoons',
    StudyTime.evening => 'Evenings',
  };

  /// "6:00 PM" (long) or "6 PM" (short).
  static String reminderTime(StudyTime time, {bool short = false}) {
    final h = time.hour % 12 == 0 ? 12 : time.hour % 12;
    final suffix = time.hour < 12 ? 'AM' : 'PM';
    return short ? '$h $suffix' : '$h:00 $suffix';
  }

  static String summaryLine(int minutes, StudyTime time, bool reminder) => [
    '${goalLabel(minutes)} daily',
    timePlural(time),
    if (reminder) 'Reminder ${reminderTime(time, short: true)}',
  ].join(' · ');
}

/// A labelled choice with an optional subtitle and emoji.
class SetupChoice<T> {
  const SetupChoice(
    this.value,
    this.label, {
    this.subtitle,
    this.emoji,
    this.icon,
  });

  final T value;
  final String label;
  final String? subtitle;
  final String? emoji;
  final IconData? icon;
}

/// Setup choices that are NOT managed by Master Admin. Boards, classes, subjects, mediums and
/// interests come from `GET /setup-options` (SetupOptions). Daily goal and study time are
/// learning preferences that have no backend contract yet and stay on the device.
abstract final class SetupChoices {
  static const goals = [
    SetupChoice(30, '30 min', subtitle: 'Light start'),
    SetupChoice(60, '1 hour', subtitle: 'Steady'),
    SetupChoice(120, '2 hours', subtitle: 'Focused'),
    SetupChoice(180, '3 hours', subtitle: '= 90 hrs a month'),
  ];

  static const times = [
    SetupChoice(StudyTime.morning, 'Morning', emoji: '🌅'),
    SetupChoice(StudyTime.afternoon, 'Afternoon', emoji: '☀️'),
    SetupChoice(StudyTime.evening, 'Evening', emoji: '🌙'),
  ];
}
