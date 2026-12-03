import 'package:equatable/equatable.dart';

/// Where the child is with a concept (mirrors the backend mastery states).
enum ConceptStage {
  notStarted,
  learning,
  practising,
  improving,
  needsSupport,
  mastered,
}

/// Published video of a lesson from the Master Admin Video library. The URL is short-lived
/// (signed); it is fetched again each time the lesson opens and is never stored.
class LessonVideoSource extends Equatable {
  const LessonVideoSource({
    required this.url,
    required this.contentType,
    required this.expiresAt,
    required this.language,
    required this.version,
  });

  final String url;
  final String contentType;
  final DateTime expiresAt;
  final String language;
  final int version;

  @override
  List<Object?> get props => [url, contentType, expiresAt, language, version];
}

/// One lesson in a chapter, as served by the content library.
///
/// Media: when [video] is set the player streams it (real playback); otherwise [posterImage]
/// is shown with simulated playback (demo data). [posterUrl] is the admin-uploaded thumbnail.
class Lesson extends Equatable {
  const Lesson({
    required this.id,
    required this.subjectName,
    required this.chapterNumber,
    required this.chapterTitle,
    required this.lessonNumber,
    required this.lessonCount,
    required this.title,
    required this.teacherName,
    required this.duration,
    required this.conceptStage,
    required this.posterImage,
    required this.transcript,
    required this.quickChecks,
    this.notes = const [],
    this.upNext = const [],
    this.commonDoubts = const [],
    this.video,
    this.posterUrl,
  });

  final String id;
  final String subjectName;
  final int chapterNumber;
  final String chapterTitle;
  final int lessonNumber;
  final int lessonCount;
  final String title;
  final String teacherName;
  final Duration duration;
  final ConceptStage conceptStage;

  /// Asset path or URL of the player frame.
  final String posterImage;
  final List<TranscriptLine> transcript;
  final List<QuickCheck> quickChecks;
  final List<String> notes;
  final List<UpNextLesson> upNext;

  /// Suggested doubts for this lesson ("What is the normal?").
  final List<String> commonDoubts;

  /// Real video to play; null for demo lessons.
  final LessonVideoSource? video;

  /// Network thumbnail shown before playback starts.
  final String? posterUrl;

  @override
  List<Object?> get props => [
    id,
    video,
    posterUrl,
    subjectName,
    chapterNumber,
    chapterTitle,
    lessonNumber,
    lessonCount,
    title,
    teacherName,
    duration,
    conceptStage,
    posterImage,
    transcript,
    quickChecks,
    notes,
    upNext,
    commonDoubts,
  ];
}

class TranscriptLine extends Equatable {
  const TranscriptLine({required this.at, required this.text});

  final Duration at;
  final String text;

  @override
  List<Object?> get props => [at, text];
}

/// A no-marks check that pauses the video at [at].
class QuickCheck extends Equatable {
  const QuickCheck({
    required this.id,
    required this.at,
    required this.question,
    required this.options,
    required this.correctIndex,
    required this.rewatchFrom,
  });

  final String id;
  final Duration at;
  final String question;
  final List<String> options;
  final int correctIndex;

  /// Where "Rewatch" jumps back to.
  final Duration rewatchFrom;

  @override
  List<Object?> get props => [
    id,
    at,
    question,
    options,
    correctIndex,
    rewatchFrom,
  ];
}

class UpNextLesson extends Equatable {
  const UpNextLesson({
    required this.id,
    required this.title,
    required this.duration,
    required this.posterImage,
    this.posterUrl,
  });

  final String id;
  final String title;
  final Duration duration;
  final String posterImage;

  /// Uploaded thumbnail (network), shown over [posterImage].
  final String? posterUrl;

  @override
  List<Object?> get props => [id, title, duration, posterImage, posterUrl];
}

/// Healthy-use limits for today (break reminders and live-voice allowance).
class StudyLimits extends Equatable {
  const StudyLimits({
    required this.studiedToday,
    required this.breakEvery,
    required this.breakLength,
    required this.snooze,
    required this.liveVoiceRemaining,
    required this.liveVoiceDaily,
    required this.liveVoiceResetsAt,
  });

  final Duration studiedToday;
  final Duration breakEvery;
  final Duration breakLength;
  final Duration snooze;
  final Duration liveVoiceRemaining;
  final Duration liveVoiceDaily;

  /// Display time the allowance resets ("6:00 AM"), from the server.
  final String liveVoiceResetsAt;

  @override
  List<Object?> get props => [
    studiedToday,
    breakEvery,
    breakLength,
    snooze,
    liveVoiceRemaining,
    liveVoiceDaily,
    liveVoiceResetsAt,
  ];
}

/// End-of-lesson summary ("Nice work, Aarav!").
class LessonSummary extends Equatable {
  const LessonSummary({
    required this.lessonId,
    required this.subjectName,
    required this.chapterNumber,
    required this.lessonTitle,
    required this.lessonNumber,
    required this.lessonCount,
    required this.minutesWatched,
    required this.doubtsAsked,
    required this.checksRight,
    required this.checksTotal,
    required this.conceptName,
    required this.conceptFrom,
    required this.conceptTo,
    required this.practiceTestId,
    required this.practiceQuestionCount,
    this.upNext,
  });

  final String lessonId;
  final String subjectName;
  final int chapterNumber;
  final String lessonTitle;
  final int lessonNumber;
  final int lessonCount;
  final int minutesWatched;
  final int doubtsAsked;
  final int checksRight;
  final int checksTotal;
  final String conceptName;
  final ConceptStage conceptFrom;
  final ConceptStage conceptTo;
  final String practiceTestId;
  final int practiceQuestionCount;
  final UpNextLesson? upNext;

  @override
  List<Object?> get props => [
    lessonId,
    subjectName,
    chapterNumber,
    lessonTitle,
    lessonNumber,
    lessonCount,
    minutesWatched,
    doubtsAsked,
    checksRight,
    checksTotal,
    conceptName,
    conceptFrom,
    conceptTo,
    practiceTestId,
    practiceQuestionCount,
    upNext,
  ];
}
