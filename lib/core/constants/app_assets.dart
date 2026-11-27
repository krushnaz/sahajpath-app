/// Asset paths. Every image used by a screen is listed here so missing files fail in one place
/// (see test/core/assets_test.dart).
abstract final class AppAssets {
  static const _brand = 'assets/images/brand';
  static const _ill = 'assets/images/illustrations';
  static const _avatars = 'assets/images/avatars';
  static const _content = 'assets/images/content';

  // Brand.
  static const logoFull = '$_brand/logo_full.png';
  static const logoMark = '$_brand/logo_mark.png';

  // Onboarding.
  static const onboardingTextbook = '$_ill/onboarding_textbook.webp';
  static const onboardingAsk = '$_ill/onboarding_ask.webp';
  static const onboardingGrow = '$_ill/onboarding_grow.webp';

  // Sign-in, consent, profiles.
  static const parentChildWave = '$_ill/parent_child_wave.webp';
  static const smsPhone = '$_ill/sms_phone.webp';
  static const shieldSafe = '$_ill/shield_safe.webp';
  static const pinLock = '$_ill/pin_lock.webp';

  // Child setup.
  static const boyWave = '$_ill/boy_wave.webp';
  static const classBooks = '$_ill/class_books.webp';
  static const boardBackpack = '$_ill/board_backpack.webp';
  static const interests = '$_ill/interests.webp';
  static const subjects = '$_ill/subjects.webp';
  static const goalClock = '$_ill/goal_clock.webp';
  static const profileReady = '$_ill/profile_ready.webp';

  // Tutor, lessons, practice, reports.
  static const tutorHello = '$_ill/tutor_hello.webp';
  static const warmupRocket = '$_ill/warmup_rocket.webp';
  static const lessonComplete = '$_ill/lesson_complete.webp';
  static const testIntro = '$_ill/test_intro.webp';
  static const checkingAnswers = '$_ill/checking_answers.webp';
  static const trophy = '$_ill/trophy.webp';
  static const dailyReport = '$_ill/daily_report.webp';

  // Avatars (demo children).
  static const avatarAarav = '$_avatars/aarav.webp';
  static const avatarAnya = '$_avatars/anya.webp';

  // Demo lesson content (placeholder until the content library serves media).
  static const lessonReflection = '$_content/lesson_reflection.webp';

  static const all = [
    logoFull,
    logoMark,
    onboardingTextbook,
    onboardingAsk,
    onboardingGrow,
    parentChildWave,
    smsPhone,
    shieldSafe,
    pinLock,
    boyWave,
    classBooks,
    boardBackpack,
    interests,
    subjects,
    goalClock,
    profileReady,
    tutorHello,
    warmupRocket,
    lessonComplete,
    testIntro,
    checkingAnswers,
    trophy,
    dailyReport,
    avatarAarav,
    avatarAnya,
    lessonReflection,
  ];
}
