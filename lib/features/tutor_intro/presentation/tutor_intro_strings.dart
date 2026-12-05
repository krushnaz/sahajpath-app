/// English copy for "Meet your tutor", verbatim from the approved design.
abstract final class TutorIntroStrings {
  // Hello.
  static const speaking = 'Speaking';
  static const listening = 'Listening…';
  static const tutorName = 'Your SahajPath tutor';
  static String speakingTo(String name) => 'Speaking to $name…';
  static String namaste(String name) => 'Namaste $name! 👋 I’m your tutor.';
  static String loveTwo(String a, String b) =>
      'I hear you love $a and $b. Which one should we start with?';
  static String loveOne(String a) =>
      'I hear you love $a. Shall we start with that?';
  static const pickTopic = 'What would you like to start with?';
  static const surpriseMe = 'Surprise me';
  static const type = 'Type';
  static const skip = 'Skip';
  static const skipForNow = 'Skip for now';
  static const micHint = 'Tap the mic and talk — in English or हिन्दी';
  static const micTooltip = 'Talk to your tutor';
  static const typeHint = 'Type your answer…';
  static const send = 'Send';

  // Warm-up intro.
  static const noPressure = 'No marks, no pressure';
  static const warmupTitleA = 'A quick warm-up,\n';
  static const warmupTitleB = 'not a test';
  static const warmupBody = 'So your tutor knows exactly where to begin.';
  static String questionsMeta(int count, int minutes) =>
      '$count questions · ~$minutes min';
  static const upNext = 'Up next';
  static String qs(int count) => '$count Qs';
  static const startWarmup = 'Start warm-up';
  static String aboutMinutes(int minutes) =>
      'About $minutes minutes · Skip any question you like';

  // Question / feedback.
  static String becauseYouLove(String interest) => 'Because you love $interest';
  static const notSure = 'I’m not sure';
  static const check = 'Check';
  static const why = 'Why?';
  static const nextQuestion = 'Next question';
  static const seeResult = 'See my starting point';
  static const correct = 'Correct — Shabash! 🎉';
  static String notQuite(String letter) => 'Not quite — the answer is $letter';
  static String revealed(String letter) => 'No problem — the answer is $letter';
  static const readAloud = 'Read aloud';
  static const close = 'Close';
  static const whyBody =
      'Your tutor will explain this step by step in your first lesson.';

  // Starting point.
  static const warmupDone = 'Warm-up done!';
  static String startingTitleA(String name) => '$name’s ';
  static const startingTitleB = 'starting point';
  static const startingBody = 'Your tutor will begin right here.';
  static const practising = 'Practising';
  static const needsSupport = 'Needs Support';
  static const improving = 'Improving';
  static String workOn(String topic) => 'Work on: $topic';
  static String strongIn(String topic) => 'Strong: $topic';
  static const planReady = 'Today’s plan is ready';
  static String planMeta(int lessons, int practice, int minutes) =>
      '$lessons lessons · $practice practice · $minutes min';
  static const startPlan = 'Start today’s plan';

  static const letters = ['A', 'B', 'C', 'D', 'E', 'F'];

  /// Emoji shown beside an interest in tutor chips and tags.
  static String emojiFor(String interest) => switch (interest.toLowerCase()) {
    'cricket' => '🏏',
    'space' => '🚀',
    'coding' => '💻',
    'drawing' => '🎨',
    'music' => '🎵',
    'animals' => '🐶',
    'football' => '⚽',
    'stories' => '📚',
    'dance' => '💃',
    'games' => '🎮',
    'cooking' => '🍳',
    _ => '⭐',
  };
}
