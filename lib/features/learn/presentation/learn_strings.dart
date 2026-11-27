/// English copy for Learn, chapters, search and offline, verbatim from the approved design.
abstract final class LearnStrings {
  static const learn = 'Learn';
  static const search = 'Search';
  static String classLine(int grade, String board, String medium) =>
      'Class $grade · $board · $medium medium';
  static String chapterOf(int current, int total) => 'Ch $current of $total';
  static const recentlyWatched = 'Recently watched';

  // Subject.
  static String subjectMeta(int grade, String board, int chapters) =>
      'Class $grade · $board · $chapters chapters';
  static String doneCount(int n) => '$n done';
  static String inProgressCount(int n) => '$n in progress';
  static String toGoCount(int n) => '$n to go';
  static const chapters = 'Chapters';
  static const noChaptersTitle = 'No lessons here yet';
  static String noChaptersBody(String subject) =>
      'Lessons and videos for $subject haven’t been published for your class yet. '
      'Check back soon!';

  /// Minutes are left out when unknown (0), e.g. lessons that have no video yet.
  static String lessonsMinutes(int lessons, int minutes) => minutes > 0
      ? '$lessons lessons · $minutes min'
      : (lessons == 1 ? '1 lesson' : '$lessons lessons');
  static String percent(double value) => '${(value * 100).round()}%';

  // Chapter.
  static String chapterOverline(String subject, int number) =>
      '$subject · Chapter $number';
  static const bookmark = 'Save chapter';
  static const bookmarkSoon = 'Saved chapters arrive in the next build.';
  static const watched = 'Watched';
  static String watchedDoubts(int n) =>
      n == 1 ? 'Watched · 1 doubt asked' : 'Watched · $n doubts asked';
  static String resumeAt(String at) => 'Resume at $at';
  static String minutes(int n) => '$n min';
  static const chapterPractice = 'Chapter practice';
  static String practiceMeta(int questions, int afterLesson) =>
      '$questions questions · after lesson $afterLesson';
  static String practiceLocked(int afterLesson) =>
      'Chapter practice opens after lesson $afterLesson.';
  static String resumeLesson(int number) => 'Resume lesson $number';
  static const chapterDone = 'Practise this chapter';
  static const noLessonVideos =
      'No lesson videos for this chapter yet. You can still read the textbook and practise.';

  // Search.
  static const searchHint = 'Search lessons, concepts, doubts';
  static const clear = 'Clear';
  static const all = 'All';
  static String lessonsCount(int n) => 'Lessons $n';
  static String conceptsCount(int n) => 'Concepts $n';
  static String doubtsCount(int n) => 'Doubts $n';
  static const lessons = 'Lessons';
  static const concepts = 'Concepts';
  static const doubts = 'Doubts';
  static String searchLessonMeta(String subject, int chapter, String detail) =>
      '$subject · Ch $chapter · $detail';
  static String resumeAtLower(String at) => 'resume at $at';
  static const searchEmptyTitle = 'Find anything you’ve learnt';
  static const searchEmptyBody =
      'Search your lessons, concepts and the doubts you asked.';
  static const noResultsTitle = 'Nothing found';
  static const noResultsBody = 'Try a different word from your textbook.';
  static const mastered = 'Mastered';
  static const improving = 'Improving';
  static const practising = 'Practising';
  static const needsSupport = 'Needs Support';
  static const notStarted = 'Not started';

  // Offline.
  static const offlineBanner = 'You’re offline · showing downloads';
  static const retry = 'Retry';
  static const noInternet = 'No internet right now';
  static const noInternetBody =
      'You can still watch downloaded lessons. Doubts and new lessons need internet.';
  static const tryAgain = 'Try again';
  static String downloadedCount(int n) => 'Downloaded · $n';
  static String downloadedSize(int mb) => 'Downloaded · $mb MB';
  static const noDownloads =
      'No downloaded lessons yet. Download lessons when you’re online to watch them here.';

  // Empty and error states.
  static const emptyTitle = 'No lessons yet';
  static String emptyBody(int grade) =>
      'No lessons or videos have been published for Class $grade yet. '
      'They’ll appear here as soon as they’re published — pull down or tap Refresh to check again.';
  static const refresh = 'Refresh';
  static const loadErrorTitle = 'Couldn’t load your lessons';
}
