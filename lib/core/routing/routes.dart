/// Every route in the app. Screens navigate with these constants/helpers only, never with raw
/// strings, so the flow map lives in one place (see docs/FLUTTER_ARCHITECTURE.md).
abstract final class Routes {
  // ── Launch & sign-in ─────────────────────────────────────────────────────────
  static const splash = '/splash';
  static const welcome = '/welcome'; // 3-slide intro carousel
  static const login = '/login'; // parent phone number
  static const verifyOtp = '/login/verify';

  // ── Parent setup of a child (consent → 6 steps → PIN → ready) ────────────────
  static const consent = '/setup/consent';
  static const childSetup = '/setup/child'; // steps 1-6 in one flow
  static const setPin = '/setup/pin'; // set + confirm
  static const setupDone = '/setup/done';

  // ── Profile chooser ──────────────────────────────────────────────────────────
  static const profiles = '/profiles'; // "Who's learning today?"
  static const enterPinPattern = '/profiles/:studentId/pin';
  static String enterPin(String studentId) => '/profiles/$studentId/pin';

  // ── Meet the tutor (first session) ───────────────────────────────────────────
  static const tutorHello = '/meet-tutor';
  static const warmupIntro = '/meet-tutor/warmup';
  static const warmupQuiz = '/meet-tutor/quiz';
  static const startingPoint = '/meet-tutor/result';

  // ── Child app: tab roots (bottom navigation) ─────────────────────────────────
  static const home = '/home';
  static const learn = '/learn';
  static const practice = '/practice';
  static const progress = '/progress';

  // Learn.
  static const learnSearch = '/learn/search';
  static const subjectPattern = '/learn/subject/:subjectId';
  static String subject(String subjectId) => '/learn/subject/$subjectId';
  static const chapterPattern = '/learn/subject/:subjectId/chapter/:chapterId';
  static String chapter(String subjectId, String chapterId) =>
      '/learn/subject/$subjectId/chapter/$chapterId';

  // Lesson player (full screen, no bottom nav).
  static const lessonPattern = '/lesson/:lessonId';
  static String lesson(String lessonId) => '/lesson/$lessonId';
  static const lessonCompletePattern = '/lesson/:lessonId/complete';
  static String lessonComplete(String lessonId) => '/lesson/$lessonId/complete';

  // Practice & tests.
  static const testIntroPattern = '/test/:testId';
  static String testIntro(String testId) => '/test/$testId';
  static const testAttemptPattern = '/test/:testId/attempt';
  static String testAttempt(String testId) => '/test/$testId/attempt';
  static const testCheckingPattern = '/test/:testId/checking';
  static String testChecking(String testId) => '/test/$testId/checking';
  static const testResultPattern = '/test/:testId/result';
  static String testResult(String testId) => '/test/$testId/result';

  /// A specific past attempt's result (the API keeps every attempt of a set).
  static String attemptResult(String testId, String attemptId) =>
      '/test/$testId/result?attempt=${Uri.encodeQueryComponent(attemptId)}';
  static const answerReviewPattern = '/test/:testId/review/:questionId';
  static String answerReview(String testId, String questionId) =>
      '/test/$testId/review/$questionId';

  // Homework (assignments), Full Step 3.
  static const homework = '/homework';

  // Progress.
  static const conceptsPattern = '/progress/concepts/:subjectId';
  static String concepts(String subjectId) => '/progress/concepts/$subjectId';
  static const todayPlan = '/today';

  // Tutor chat & doubts.
  static const tutorChat = '/tutor';
  static const myDoubts = '/doubts';

  // Child profile.
  static const myProfile = '/me';
  static const myInterests = '/me/interests';
  static const editMyProfile = '/me/edit';
  static const achievements = '/me/achievements';

  /// Saved tutor boards and their replay (Full Step 4).
  static const myBoards = '/me/boards';
  static const boardReplayPattern = '/me/boards/:sessionId';
  static String boardReplay(String sessionId) =>
      '/me/boards/${Uri.encodeComponent(sessionId)}';
  static const notifications = '/notifications';

  // ── Parent app ───────────────────────────────────────────────────────────────
  static const parentHome = '/parent';
  static const parentReports = '/parent/reports';
  static const parentAlerts = '/parent/alerts';
  static const parentSettings = '/parent/settings';
  static const eveningSummary = '/parent/summary'; // 8 PM notification preview
  static const dailyReportPattern = '/parent/report/day/:date';
  static String dailyReport(String date) => '/parent/report/day/$date';
  static const weeklyReportPattern = '/parent/report/week/:weekId';
  static String weeklyReport(String weekId) => '/parent/report/week/$weekId';
  static const weeklyPdfPattern = '/parent/report/week/:weekId/pdf';
  static String weeklyPdf(String weekId) => '/parent/report/week/$weekId/pdf';

  /// A stored report (Full Step 6); the server's inbox route is `/parent/reports/:id`.
  static const storedReportPattern = '/parent/report/saved/:reportId';
  static String storedReport(String reportId) =>
      '/parent/report/saved/${Uri.encodeComponent(reportId)}';
  static const childProfilePattern = '/parent/child/:studentId';
  static String childProfile(String studentId) => '/parent/child/$studentId';
  static const childProfileEditPattern = '/parent/child/:studentId/edit';
  static String childProfileEdit(String studentId) =>
      '/parent/child/$studentId/edit';

  /// A child's homework: give and remove (Full Step 3). [name] is only for the title.
  static const parentHomeworkPattern = '/parent/child/:studentId/homework';
  static String parentHomework(String studentId, {String name = ''}) =>
      '/parent/child/$studentId/homework'
      '${name.isEmpty ? '' : '?name=${Uri.encodeQueryComponent(name)}'}';

  /// A child's plan and upgrade/renew (Step 9 payments). [name] is only for the title.
  static const childPlanPattern = '/parent/child/:studentId/plan';
  static String childPlan(String studentId, {String name = ''}) =>
      '/parent/child/$studentId/plan'
      '${name.isEmpty ? '' : '?name=${Uri.encodeQueryComponent(name)}'}';
  static const paymentHistory = '/parent/payments';
  static const privacy = '/parent/privacy';
  static const deleteAccount = '/parent/privacy/delete';

  // ── Groups used by the redirect rule ─────────────────────────────────────────
  static const signedOutRoutes = {welcome, login, verifyOtp};

  /// Prefixes only a parent session may open.
  static const parentOnlyPrefixes = ['/parent', '/setup', '/profiles'];

  /// Prefixes that need a chosen child (the learning app).
  static const childAppPrefixes = [
    '/home',
    '/learn',
    '/practice',
    '/progress',
    '/lesson',
    '/test',
    '/today',
    '/homework',
    '/tutor',
    '/doubts',
    '/me',
    '/notifications',
    '/meet-tutor',
  ];

  static bool matchesPrefix(String location, List<String> prefixes) =>
      prefixes.any((p) => location == p || location.startsWith('$p/'));
}
