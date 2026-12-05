/// English copy for practice and test screens, verbatim from the approved design.
abstract final class PracticeStrings {
  // Practice tab.
  static const title = 'Practice';
  static const subtitle = 'Homework, tests and weak-spot practice';
  static String dueToday(int n) => '$n due today';
  static String due(int n) => '$n due';
  static String upcoming(int n) => '$n upcoming';
  static String doneThisWeek(int n) => '$n done this week';
  static const dueTodayHeader = 'Due today';
  static const upcomingHeader = 'Upcoming';
  static const seeAll = 'See all';
  static const showLess = 'Show less';
  static const start = 'Start';
  static const open = 'Open';
  static const review = 'Review';
  static const go = 'Go';
  static const weakSpot = 'Weak-spot practice';
  static const filter = 'Filter';
  static const filterAll = 'All';
  static const filterHomework = 'Homework';
  static const filterTests = 'Tests & quizzes';
  static const filterTitle = 'Filter practice';
  static const filterBody = 'Choose what to see in your practice list.';
  static const filterAllBody = 'Homework, tests and quizzes';
  static const filterHomeworkBody = 'Work set from your chapters';
  static const filterTestsBody = 'Chapter tests and quick quizzes';
  static const filterReset = 'Reset';
  static const filterApply = 'Apply';
  static const nothingForFilter = 'Nothing here for this filter.';

  // Practice library (backend practice sets).
  static const libraryTitle = 'Practice sets, quizzes and tests';
  static const todoHeader = 'To do';
  static const doneHeader = 'Done';
  static String toDo(int n) => '$n to do';
  static String done(int n) => '$n done';
  static String thisWeek(int n) => '$n this week';
  static const emptyTitle = 'No practice yet';
  static const emptyBody =
      'Practice for your class will appear here once your teacher adds it.';
  static String questionCount(int n) => n == 1 ? '1 question' : '$n questions';
  static const notStarted = 'Not started';
  static String bestOf(int percent, int attempts) =>
      'Best $percent% · ${attempts == 1 ? '1 try' : '$attempts tries'}';
  static String difficultyLabel(String code) => switch (code) {
    'EASY' => 'Easy',
    'MEDIUM' => 'Medium',
    'HARD' => 'Hard',
    _ => code,
  };
  static const kindPractice = 'Practice';
  static const kindQuiz = 'Quiz';
  static const kindTest = 'Test';
  static const kindHomework = 'Homework';
  static const filterSubject = 'Subject';
  static const filterType = 'Type';
  static const filterDifficulty = 'Difficulty';
  static const anyOption = 'All';
  static const retry = 'Try again';
  static const nothingToFilter =
      'Everything here is the same kind of practice.';

  // All caught up.
  static const caughtUpTitle = 'All caught up! 🎉';
  static const caughtUpBody =
      'No homework is due. Want to get ahead or fix a weak spot?';
  static const tryWeakSpot = 'Try weak-spot practice';
  static const reviseChapter = 'Revise a chapter';

  // Test intro.
  static String timed(int minutes) => 'Timed · $minutes min';
  static const questions = 'questions';
  static String minutes(int m) => '$m min';
  static const timeLimit = 'time limit';
  static const written = 'written';
  static const ruleSkip = 'Skip a question and come back anytime';
  static const ruleFlag = 'Flag a question to review before submitting';
  static const ruleFeedback = 'Get marks and feedback right after you submit';
  static const startTest = 'Start test';
  static const untimed = 'No time limit';
  static const noLimit = 'None';

  // Attempt.
  static String questionOf(int n, int total) => 'Question $n of $total';
  static String mcqMarks(num marks) => 'MCQ · ${_marks(marks)}';
  static String shortMarks(num marks) => 'Short answer · ${_marks(marks)}';
  static String multiMarks(num marks) =>
      'Choose all that apply · ${_marks(marks)}';
  static String trueFalseMarks(num marks) => 'True or false · ${_marks(marks)}';
  static String fillMarks(num marks) => 'Fill in the blank · ${_marks(marks)}';
  static const blankHint = 'Type the missing word';
  static String elapsed(String clock) => 'Time taken $clock';
  static String words(int n, int min, int max) =>
      '$n words · aim for $min–$max';
  static const answerHint = 'Type your answer here';
  static const lastMinute =
      'Less than a minute left — your answer saves automatically.';
  static const flag = 'Flag';
  static const flagged = 'Flagged';
  static const next = 'Next';
  static const submit = 'Submit';
  static const previous = 'Previous question';
  static const close = 'Close test';
  static const voiceSoon = 'Speaking your answer comes in the next build.';
  static const leaveTitle = 'Leave the test?';
  static const leaveBody =
      'Your answers so far are kept. The timer keeps running until you submit.';
  static const stay = 'Keep going';
  static const leave = 'Leave';
  static const submitTitle = 'Submit your answers?';
  static String submitBody(int unanswered, int flagged) => [
    if (unanswered > 0) '$unanswered not answered yet.',
    if (flagged > 0) '$flagged flagged to review.',
    'You can’t change answers after submitting.',
  ].join(' ');
  static const submitConfirm = 'Submit';
  static const timeUp = 'Time’s up — submitting your answers.';

  // Timed test refused by the server (Full Step 3).
  static const timeUpTitle = 'Time’s up for this test';
  static const notStartedTitle = 'This test needs a fresh start';
  static const startAgainBody =
      'Your answers could not be sent in time. Start the test again to try once more — '
      'you will get the full time.';
  static const startAgain = 'Start again';
  static const backToPractice = 'Back';

  // Checking.
  static const checkingA = 'Checking your\n';
  static const checkingB = 'answers';
  static const checkingC = '…';
  static const checkingBody =
      'Your tutor reads every answer against your textbook.';
  static const mcqsMarked = 'MCQs marked';
  static const readingWritten = 'Reading written answers';
  static String matching(String chapter) => 'Matching with textbook · $chapter';
  static String ofCount(int n, int total) => '$n of $total';
  static const stepNext = 'Next';
  static const usually = 'Usually takes about 10 seconds';

  // Result.
  static const resultTitle = 'Test result';
  static String finishedIn(String title, String time) =>
      '$title · finished in $time';
  static const checkedByTutor = 'Checked by your tutor';
  static const markedAutomatically = 'Marked automatically';
  static const autoCheckedNote =
      'Written answers were auto-checked by looking for key words. '
      'If you think one was marked wrongly, ask your tutor.';
  static const keepGoing = ' — keep practising!';
  static const correctLabel = 'Correct';
  static String shabash(String name) =>
      name.isEmpty ? ' — Shabash!' : ' — Shabash, $name!';
  static const mcq = 'MCQ';
  static const writtenLabel = 'Written';
  static const time = 'Time';
  static String thingsToWorkOn(int n) =>
      n == 1 ? '1 thing to work on' : '$n things to work on';
  static const discuss = 'Discuss mistakes with tutor';
  static String resultGood(String name) =>
      name.isEmpty ? 'Shabash!' : 'Shabash, $name!';
  static const resultKeepGoing = 'Keep practising!';
  static const noMistakes = 'No mistakes — well done!';
  static const resultDone = 'Done';
  static const reviewAll = 'Review all answers';

  // Answer review.
  static const reviewTitle = 'Answer review';
  static String reviewSubtitle(int n, int total, bool written) =>
      'Question $n of $total · ${written ? 'Short answer' : 'MCQ'}';
  static const yourAnswer = 'Your answer';
  static const howMarked = 'How it was marked';
  static String fromTextbook(String citation) =>
      'From your textbook · $citation';
  static const modelAnswer = 'Model answer';
  static const askWhy = 'Ask tutor why';
  static const correctAnswer = 'Correct answer';
  static const explanation = 'Explanation';
  static const autoChecked = 'Auto-checked';
  static const autoCheckedReview =
      'Auto-checked: marks were given for the key words found in your answer.';
  static const skipped = 'Not answered';
  static const nextQuestion = 'Next question';
  static String keywordPoint(String keyword) => 'Mentions “$keyword”';
  static const notAnswered = 'Not answered';
  static const correct = 'Correct';
  static const partlyCorrect = 'Partly correct';
  static const notCorrect = 'Not correct';

  // AI marking of written answers (Full Step 3).
  static const checkedByAiTutor = 'Checked by your AI tutor';
  static const aiMarkedNote =
      'Your AI tutor checked your written answers. Open an answer to see what it said.';
  static const tutorSays = 'What your tutor says';
  static const tutorChecked = 'What your tutor checked';
  static const thingsToFix = 'Things to fix';
  static const aiMarkedReview =
      'Marked by your AI tutor. If something looks wrong, ask your tutor why.';
  static String criterionLabel(String criterion, bool met) =>
      '${met ? 'Done' : 'Missing'}: $criterion';

  static String score(num value) =>
      value == value.roundToDouble() ? '${value.toInt()}' : '$value';
  static String _marks(num m) => m == 1 ? '1 mark' : '${score(m)} marks';

  /// "12:48".
  static String clock(Duration d) {
    final m = d.inMinutes.toString().padLeft(2, '0');
    final s = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$m:$s';
  }
}
