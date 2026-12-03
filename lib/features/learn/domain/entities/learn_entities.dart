import 'package:equatable/equatable.dart';

enum SubjectKind {
  maths,
  science,
  english,
  hindi,
  socialScience,
  computer,
  other,
}

enum ProgressStatus { done, inProgress, notStarted }

/// Subject card on the Learn tab ("Maths · Ch 5 of 14").
class LearnSubject extends Equatable {
  const LearnSubject({
    required this.id,
    required this.name,
    required this.kind,
    required this.currentChapter,
    required this.totalChapters,
  });

  final String id;
  final String name;
  final SubjectKind kind;
  final int currentChapter;
  final int totalChapters;

  double get progress =>
      totalChapters == 0 ? 0 : currentChapter / totalChapters;

  @override
  List<Object?> get props => [id, name, kind, currentChapter, totalChapters];
}

/// A lesson row (thumbnail, title, status line). Used across Learn, chapter, search, downloads.
class LessonSummary extends Equatable {
  const LessonSummary({
    required this.id,
    required this.title,
    required this.duration,
    required this.status,
    this.subjectName,
    this.chapterNumber,
    this.resumeAt,
    this.minutes,
    this.doubtsAsked = 0,
    this.watchedLabel,
    this.downloadSizeMb,
    this.watchedFraction = 0,
    this.thumbnailUrl,
  });

  final String id;
  final String title;

  /// "11:30"
  final String duration;
  final ProgressStatus status;
  final String? subjectName;
  final int? chapterNumber;

  /// "4:12" when partly watched.
  final String? resumeAt;
  final int? minutes;
  final int doubtsAsked;

  /// "Watched yesterday".
  final String? watchedLabel;
  final int? downloadSizeMb;

  /// 0..1, drawn under the thumbnail of an in-progress lesson.
  final double watchedFraction;

  /// Signed URL of the admin-uploaded thumbnail; null shows the default artwork.
  final String? thumbnailUrl;

  @override
  List<Object?> get props => [
    id,
    title,
    duration,
    status,
    subjectName,
    chapterNumber,
    resumeAt,
    minutes,
    doubtsAsked,
    watchedLabel,
    downloadSizeMb,
    watchedFraction,
    thumbnailUrl,
  ];
}

class LearnOverview extends Equatable {
  const LearnOverview({
    required this.grade,
    required this.board,
    required this.medium,
    required this.subjects,
    required this.recentlyWatched,
  });

  final int grade;
  final String board;
  final String medium;
  final List<LearnSubject> subjects;
  final List<LessonSummary> recentlyWatched;

  @override
  List<Object?> get props => [grade, board, medium, subjects, recentlyWatched];
}

class ChapterSummary extends Equatable {
  const ChapterSummary({
    required this.id,
    required this.number,
    required this.title,
    required this.lessonCount,
    required this.minutes,
    required this.status,
    this.progress = 0,
  });

  final String id;
  final int number;
  final String title;
  final int lessonCount;
  final int minutes;
  final ProgressStatus status;
  final double progress;

  @override
  List<Object?> get props => [
    id,
    number,
    title,
    lessonCount,
    minutes,
    status,
    progress,
  ];
}

class SubjectChapters extends Equatable {
  const SubjectChapters({
    required this.subject,
    required this.grade,
    required this.board,
    required this.chapters,
  });

  final LearnSubject subject;
  final int grade;
  final String board;
  final List<ChapterSummary> chapters;

  int count(ProgressStatus status) =>
      chapters.where((c) => c.status == status).length;

  @override
  List<Object?> get props => [subject, grade, board, chapters];
}

/// "Chapter practice · 10 questions · after lesson 4".
class ChapterPractice extends Equatable {
  const ChapterPractice({
    required this.testId,
    required this.questionCount,
    required this.unlocksAfterLesson,
    required this.locked,
  });

  final String testId;
  final int questionCount;
  final int unlocksAfterLesson;
  final bool locked;

  @override
  List<Object?> get props => [
    testId,
    questionCount,
    unlocksAfterLesson,
    locked,
  ];
}

class ChapterDetail extends Equatable {
  const ChapterDetail({
    required this.id,
    required this.subjectId,
    required this.subjectName,
    required this.number,
    required this.title,
    required this.minutes,
    required this.progress,
    required this.lessons,
    this.practice,
  });

  final String id;
  final String subjectId;
  final String subjectName;
  final int number;
  final String title;
  final int minutes;
  final double progress;
  final List<LessonSummary> lessons;
  final ChapterPractice? practice;

  /// First lesson that is not finished, to resume.
  int? get resumeIndex {
    final i = lessons.indexWhere((l) => l.status != ProgressStatus.done);
    return i < 0 ? null : i;
  }

  @override
  List<Object?> get props => [
    id,
    subjectId,
    subjectName,
    number,
    title,
    minutes,
    progress,
    lessons,
    practice,
  ];
}

enum ConceptLevel { mastered, improving, practising, needsSupport, notStarted }

class ConceptHit extends Equatable {
  const ConceptHit({
    required this.name,
    required this.subjectId,
    required this.level,
  });

  final String name;
  final String subjectId;
  final ConceptLevel level;

  @override
  List<Object?> get props => [name, subjectId, level];
}

class DoubtHit extends Equatable {
  const DoubtHit({required this.question, required this.meta});

  final String question;
  final String meta;

  @override
  List<Object?> get props => [question, meta];
}

class SearchResults extends Equatable {
  const SearchResults({
    this.lessons = const [],
    this.concepts = const [],
    this.doubts = const [],
  });

  final List<LessonSummary> lessons;
  final List<ConceptHit> concepts;
  final List<DoubtHit> doubts;

  bool get isEmpty => lessons.isEmpty && concepts.isEmpty && doubts.isEmpty;

  @override
  List<Object?> get props => [lessons, concepts, doubts];
}
