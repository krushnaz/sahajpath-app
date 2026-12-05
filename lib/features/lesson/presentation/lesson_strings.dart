import 'package:sahajpath_app/features/lesson/domain/entities/lesson.dart';

/// English copy for the lesson player, verbatim from the approved design.
/// Kept per feature until the full ARB migration.
abstract final class LessonStrings {
  static String chapterTag(int chapter, String title) => 'Ch $chapter · $title';
  static String overline(String subject, int chapter, int lesson) =>
      '$subject · Ch $chapter · Lesson $lesson';
  static String teacherLine(String teacher, Duration duration) =>
      '$teacher · ${clock(duration)}';
  static String pausedAt(Duration at) => 'Paused at ${clock(at)}';
  static String timeOf(Duration position, Duration duration) =>
      '${clock(position)} / ${clock(duration)}';
  static String quickCheckComing(Duration at) =>
      'Quick check coming up at ${clock(at)}';

  static const transcript = 'Transcript';
  static const notes = 'Notes';
  static const upNext = 'Up next';
  static const askADoubt = 'Ask AI Tutor';
  static const play = 'Play';
  static const pause = 'Pause';
  static const mute = 'Turn sound off';
  static const unmute = 'Turn sound on';
  static const fullscreen = 'Full screen';
  static const exitFullscreen = 'Exit full screen';
  static const noNotes = 'Notes for this lesson appear here.';
  static const noUpNext = 'This is the last lesson in the chapter.';

  // Ask sheet.
  static String about(String title, Duration at) =>
      'About: $title · ${clock(at)}';
  static const whatsYourDoubt = 'What’s your doubt?';
  static const doubtHint = 'Type or say your doubt…';
  static const listening = 'Listening…';
  static const tapToSpeak = 'Tap to speak';
  static const orTapCommon = 'Or tap a common doubt';
  static const typeInstead = 'Type instead';
  static const cancel = 'Cancel';
  static const send = 'Send';

  // Answer sheet.
  static const yourTutor = 'Your tutor';
  static const explaining = 'Explaining…';
  static const thinking = 'Thinking…';
  static const gotItResume = 'Got it! Resume video';
  static const explainDifferently = 'Explain it differently';
  static const normal = 'normal';

  // Quick check.
  static String quickCheckOf(int n, int total) => 'Quick check · $n of $total';
  static const noMarks = 'No marks';
  static const rewatch = 'Rewatch';
  static const check = 'Check';
  static const continueLabel = 'Continue';
  static const correct = 'Correct — Shabash! 🎉';
  static const notQuite = 'Not quite. Watch that part again?';

  // Break reminder.
  static const breakTitle = 'Time for a quick break';
  static String breakBody(int minutes) =>
      'You’ve studied for $minutes minutes. Rest your eyes, stretch, or drink some water.';
  static String startBreak(int minutes) => 'Start $minutes-min break';
  static String keepGoing(int minutes) => 'Keep going for $minutes more min';
  static const onBreakTitle = 'Enjoy your break';
  static const onBreakBody =
      'Look far away, stretch and have some water. We’ll be right here.';
  static const endBreak = 'I’m back';

  // Daily limit.
  static const limitTitle = 'Live tutor time is up for today';
  static String limitBody(int minutes) =>
      'You’ve used today’s $minutes minutes of live voice. You can still type your doubts — answers come from your textbook and saved explanations.';
  static const typedStillWork = 'Typed doubts still work';
  static const videosStillWork = 'Videos, practice and saved answers work';
  static String voiceBack(String at) => 'Live voice is back tomorrow at $at';
  static const typeMyDoubt = 'Type my doubt';
  static const askParent = 'Ask a parent for more time';
  static const askParentSent =
      'Ask your parent — they can change live time in their Settings.';

  // Lesson complete.
  static const lessonComplete = 'Lesson complete';
  static String completeSubtitle(String subject, int chapter, String title) =>
      '$subject · Ch $chapter · $title';
  static String lessonDone(int n, int total) => 'Lesson $n of $total done';
  static const niceWork = 'Nice work';
  static String niceWorkName(String? name) =>
      name == null || name.isEmpty ? '! 🎉' : ', $name! 🎉';
  static String summaryBody(int doubts, int right, int total) {
    final doubtText = doubts == 1 ? '1 doubt' : '$doubts doubts';
    final checks = right == total
        ? (total == 2 ? 'got both checks right' : 'got all $total checks right')
        : 'got $right of $total checks right';
    return 'You asked $doubtText and $checks.';
  }

  static String minutes(int m) => '$m min';
  static const watched = 'watched';
  static String doubts(int n) => n == 1 ? '1 doubt' : '$n doubts';
  static const asked = 'asked';
  static String checks(int right, int total) => '$right / $total';
  static const checksRight = 'checks right';
  static String concept(String name) => 'Concept · $name';
  static String upNextTitle(String title) => 'Up next: $title';
  static String autoPlays(Duration d, int seconds) =>
      '${d.inMinutes} min · auto-plays in ${seconds}s';
  static String upNextMeta(Duration d) => '${d.inMinutes} min';
  static const backToLessons = 'Back to lessons';
  static const videoFailed =
      'This video could not be played. Check your internet and open the lesson again.';
  static String practiseQuestions(int n) => 'Practice $n questions';

  static String stage(ConceptStage stage) => switch (stage) {
    ConceptStage.notStarted => 'Not started',
    ConceptStage.learning => 'Learning',
    ConceptStage.practising => 'Practising',
    ConceptStage.improving => 'Improving',
    ConceptStage.needsSupport => 'Needs support',
    ConceptStage.mastered => 'Mastered',
  };

  /// "04:12" (always two-digit minutes, as in the design).
  static String clock(Duration d) {
    final m = d.inMinutes.toString().padLeft(2, '0');
    final s = (d.inSeconds % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  /// "5:00" for countdowns.
  static String countdown(Duration d) =>
      '${d.inMinutes}:${(d.inSeconds % 60).toString().padLeft(2, '0')}';
}
