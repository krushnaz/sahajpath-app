import 'package:equatable/equatable.dart';
import 'package:sahajpath_app/features/progress/domain/entities/progress_entities.dart';

enum QuestionType {
  mcq,
  multiSelect,
  trueFalse,
  fillBlank,
  shortAnswer;

  /// Typed answers (fill in the blank, short answer); the others pick options.
  bool get isWritten => this == fillBlank || this == shortAnswer;
}

class TestQuestion extends Equatable {
  const TestQuestion({
    required this.id,
    required this.number,
    required this.type,
    required this.marks,
    required this.prompt,
    this.options = const [],
    this.optionIds = const [],
    this.targetWords,
  });

  final String id;
  final int number;
  final QuestionType type;
  final num marks;
  final String prompt;

  /// Options in display order (A, B, C, D). True/false questions have two.
  final List<String> options;

  /// Backend option ids, parallel to [options] (empty in demo data: the index is the id).
  final List<String> optionIds;

  /// Suggested length for written answers ("aim for 40–60").
  final ({int min, int max})? targetWords;

  @override
  List<Object?> get props => [
    id,
    number,
    type,
    marks,
    prompt,
    options,
    optionIds,
    targetWords,
  ];
}

/// A homework, quiz or test as served for one attempt. Questions come from the approved
/// question bank for the child's chapter; correct answers are never sent to the client.
class TestPaper extends Equatable {
  const TestPaper({
    required this.id,
    required this.title,
    required this.description,
    required this.timeLimit,
    required this.dueLabel,
    required this.questions,
    this.isPractice = false,
  });

  final String id;
  final String title;
  final String description;

  /// A PRACTICE set (the AI tutor may give hints while answering). Tests and quizzes: false.
  final bool isPractice;

  /// [Duration.zero] = untimed (the attempt counts time up instead of down).
  final Duration timeLimit;

  /// "Due today, 7:00 PM" ('' when there is no due date).
  final String dueLabel;
  final List<TestQuestion> questions;

  bool get timed => timeLimit > Duration.zero;

  int get writtenCount => questions.where((q) => q.type.isWritten).length;
  int get mcqCount => questions.length - writtenCount;

  @override
  List<Object?> get props => [
    id,
    title,
    description,
    timeLimit,
    dueLabel,
    questions,
    isPractice,
  ];
}

class TestSubmission extends Equatable {
  const TestSubmission({
    required this.testId,
    required this.answers,
    required this.flagged,
    required this.timeTaken,
    required this.timedOut,
  });

  final String testId;

  /// Question id → chosen option index (as text; comma-separated for multi-select) or the
  /// written answer.
  final Map<String, String> answers;
  final Set<String> flagged;
  final Duration timeTaken;
  final bool timedOut;

  @override
  List<Object?> get props => [testId, answers, flagged, timeTaken, timedOut];
}

/// Live status while the backend marks a submission.
class MarkingProgress extends Equatable {
  const MarkingProgress({
    required this.mcqMarked,
    required this.mcqTotal,
    required this.writtenRead,
    required this.writtenTotal,
    required this.textbookMatched,
    required this.chapterLabel,
    required this.done,
  });

  final int mcqMarked;
  final int mcqTotal;
  final int writtenRead;
  final int writtenTotal;
  final bool textbookMatched;

  /// "Ch 4".
  final String chapterLabel;
  final bool done;

  double get fraction {
    final steps = mcqTotal + writtenTotal + 1;
    return (mcqMarked + writtenRead + (textbookMatched ? 1 : 0)) / steps;
  }

  @override
  List<Object?> get props => [
    mcqMarked,
    mcqTotal,
    writtenRead,
    writtenTotal,
    textbookMatched,
    chapterLabel,
    done,
  ];
}

class TestResult extends Equatable {
  const TestResult({
    required this.testId,
    required this.title,
    required this.percent,
    required this.mcqScore,
    required this.mcqTotal,
    required this.writtenScore,
    required this.writtenTotal,
    required this.timeTaken,
    required this.workOn,
    required this.firstQuestionId,
    this.autoChecked = false,
    this.correctCount,
    this.questionCount,
    this.attemptId,
    this.isPractice = false,
    this.aiMarked = false,
  });

  final String testId;

  /// At least one written answer was marked by the AI tutor against a marking guide
  /// (`gradingMethod: AI_RUBRIC`); opening the answer shows the feedback.
  final bool aiMarked;

  /// The submitted attempt (the AI tutor reviews it). Null in demo data.
  final String? attemptId;

  /// A PRACTICE set (tutor review follows the plan's practice flag, else its test flag).
  final bool isPractice;
  final String title;
  final int percent;
  final num mcqScore;
  final num mcqTotal;
  final num writtenScore;
  final num writtenTotal;
  final Duration timeTaken;
  final List<WorkOnItem> workOn;
  final String firstQuestionId;

  /// Some written answers were keyword-checked automatically (not by a teacher or the AI).
  final bool autoChecked;
  final int? correctCount;
  final int? questionCount;

  @override
  List<Object?> get props => [
    testId,
    title,
    percent,
    mcqScore,
    mcqTotal,
    writtenScore,
    writtenTotal,
    timeTaken,
    workOn,
    firstQuestionId,
    autoChecked,
    correctCount,
    questionCount,
    attemptId,
    isPractice,
    aiMarked,
  ];
}

class WorkOnItem extends Equatable {
  const WorkOnItem({
    required this.questionId,
    required this.questionNumber,
    required this.concept,
    required this.level,
  });

  final String questionId;
  final int questionNumber;
  final String concept;
  final MasteryLevel level;

  @override
  List<Object?> get props => [questionId, questionNumber, concept, level];
}

enum MarkOutcome { awarded, partial, missed }

class MarkingPoint extends Equatable {
  const MarkingPoint({
    required this.text,
    required this.outcome,
    required this.marks,
  });

  final String text;
  final MarkOutcome outcome;
  final num marks;

  @override
  List<Object?> get props => [text, outcome, marks];
}

/// One marked answer with the rubric points the marker used.
class AnswerReview extends Equatable {
  const AnswerReview({
    required this.testId,
    required this.questionId,
    required this.number,
    required this.totalQuestions,
    required this.type,
    required this.prompt,
    required this.answer,
    required this.score,
    required this.maxScore,
    required this.points,
    required this.modelAnswer,
    this.creditedPhrase,
    this.citation,
    this.isCorrect,
    this.correctAnswer,
    this.explanation,
    this.autoChecked = false,
    this.nextQuestionId,
    this.attemptId,
    this.isPractice = false,
    this.aiMarking,
  });

  final String testId;
  final String questionId;

  /// Feedback from AI marking of a written answer (`gradingMethod: AI_RUBRIC`). Null when the
  /// answer was keyword-checked or is a choice question.
  final AiMarking? aiMarking;

  /// The submitted attempt this answer belongs to (AI tutor review). Null in demo data.
  final String? attemptId;
  final bool isPractice;
  final int number;
  final int totalQuestions;
  final QuestionType type;
  final String prompt;

  /// The child's answer as display text ('' when skipped).
  final String answer;
  final num score;
  final num maxScore;
  final List<MarkingPoint> points;

  /// '' when the question has no model answer.
  final String modelAnswer;

  /// Part of [answer] that earned credit (highlighted green).
  final String? creditedPhrase;

  /// Textbook source returned by the backend ("Ch 4, page 61"). Never built on the client.
  final String? citation;

  /// Null in demo data (the rubric points tell the story).
  final bool? isCorrect;

  /// The correct option(s) or accepted answer, as display text.
  final String? correctAnswer;
  final String? explanation;

  /// Keyword-checked automatically; the page says "auto-checked".
  final bool autoChecked;

  /// For "Next question" while reviewing all answers.
  final String? nextQuestionId;

  @override
  List<Object?> get props => [
    testId,
    questionId,
    number,
    totalQuestions,
    type,
    prompt,
    answer,
    score,
    maxScore,
    points,
    modelAnswer,
    creditedPhrase,
    citation,
    isCorrect,
    correctAnswer,
    explanation,
    autoChecked,
    nextQuestionId,
    attemptId,
    isPractice,
    aiMarking,
  ];
}

/// One marking-guide point judged by the AI marker.
class AiCriterion extends Equatable {
  const AiCriterion({
    required this.criterion,
    required this.met,
    this.comment = '',
  });

  final String criterion;
  final bool met;

  /// '' when the marker gave no comment.
  final String comment;

  @override
  List<Object?> get props => [criterion, met, comment];
}

/// The AI marker's feedback on one written answer, as the server returns it (in the child's
/// medium, already checked by the server's child-safety rules). Never generated on the device.
class AiMarking extends Equatable {
  const AiMarking({
    required this.feedback,
    this.criteria = const [],
    this.mistakes = const [],
  });

  final String feedback;
  final List<AiCriterion> criteria;
  final List<String> mistakes;

  @override
  List<Object?> get props => [feedback, criteria, mistakes];
}

/// Server countdown of a timed test (`POST .../attempts/start`). Times are server times;
/// [clockOffset] (server minus device) corrects a wrong device clock.
class TestTimer extends Equatable {
  const TestTimer({
    required this.startId,
    required this.duration,
    required this.startedAt,
    required this.endsAt,
    required this.deadlineAt,
    this.clockOffset = Duration.zero,
  });

  final String startId;
  final Duration duration;
  final DateTime startedAt;
  final DateTime endsAt;

  /// Last moment the server accepts the submission (`endsAt` + grace).
  final DateTime deadlineAt;
  final Duration clockOffset;

  DateTime serverTime(DateTime deviceNow) => deviceNow.add(clockOffset);

  /// Time left at [deviceNow] by the server clock, never negative.
  Duration remainingAt(DateTime deviceNow) {
    final left = endsAt.difference(serverTime(deviceNow));
    return left.isNegative ? Duration.zero : left;
  }

  /// Time used since the start at [deviceNow], between zero and [duration].
  Duration elapsedAt(DateTime deviceNow) {
    final used = serverTime(deviceNow).difference(startedAt);
    if (used.isNegative) return Duration.zero;
    return used > duration ? duration : used;
  }

  @override
  List<Object?> get props => [
    startId,
    duration,
    startedAt,
    endsAt,
    deadlineAt,
    clockOffset,
  ];
}
